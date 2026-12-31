--!strict
-- Applying, ticking, expiring and cleansing statuses (GAME_DESIGN.md §5.7).

local Config = require("./Config")
local Log = require("./Log")
local Query = require("./Query")
local Types = require("./Types")

type BattleState = Types.BattleState
type Unit = Types.Unit
type StatusId = Types.StatusId

local Statuses = {}

-- Fixed order so ticking/expiring/cleansing is deterministic.
local ALL: { StatusId } = {
	"BURN",
	"POISON",
	"REGEN",
	"STUN",
	"CHARM",
	"FREEZE",
	"SLEEP",
	"STUN_IMMUNE",
	"SILENCE",
	"PROVOKE",
	"MARK",
	"ATTACK_DOWN",
	"DEFENSE_DOWN",
	"ATTACK_UP",
	"DEFENSE_UP",
	"SPEED_UP",
	"SPEED_DOWN",
	"SHIELD",
	"COUNTERATTACK",
	"TAUNT",
	"GUARD",
	"DODGE",
	"BRACE",
	"TIDE",
	"LIFELINE",
}

-- Cleanse removes the most disruptive debuff first: control, then damage over time.
local CLEANSE_ORDER: { StatusId } = {
	"STUN",
	"FREEZE",
	"SLEEP",
	"CHARM",
	"SILENCE",
	"PROVOKE",
	"POISON",
	"BURN",
	"MARK",
	"DEFENSE_DOWN",
	"ATTACK_DOWN",
	"SPEED_DOWN",
}

-- Dispel strips the most protective buff first.
local DISPEL_ORDER: { StatusId } =
	{ "SHIELD", "DODGE", "BRACE", "GUARD", "TAUNT", "COUNTERATTACK", "ATTACK_UP", "DEFENSE_UP", "SPEED_UP", "REGEN" }

local DEBUFFS: { [StatusId]: boolean } = {
	BURN = true,
	POISON = true,
	STUN = true,
	CHARM = true,
	FREEZE = true,
	SLEEP = true,
	SILENCE = true,
	PROVOKE = true,
	MARK = true,
	ATTACK_DOWN = true,
	DEFENSE_DOWN = true,
	SPEED_DOWN = true,
}

-- These last until the turns or action they cost are skipped. Being immune to one means
-- being immune to all of them.
local SKIPS_TURN: { [StatusId]: boolean } = { STUN = true, CHARM = true, FREEZE = true, SLEEP = true }

Statuses.ORDER = ALL
Statuses.CLEANSE_ORDER = CLEANSE_ORDER

function Statuses.isDebuff(id: StatusId): boolean
	return DEBUFFS[id] == true
end

export type ApplyOptions = {
	duration: number?,
	value: number?,
	sourceId: string?,
	allyId: string?,
	maxStacks: number?,
	stacks: number?,
	adds: boolean?,
	extends: boolean?,
	mend: Types.Mend?,
}

-- Applies (or refreshes) a status. Returns false if it didn't land.
function Statuses.apply(state: BattleState, target: Unit, id: StatusId, opts: ApplyOptions): boolean
	if not target.alive then
		return false
	end
	if SKIPS_TURN[id] and target.statuses.STUN_IMMUNE then
		Log.emit(state, "STATUS_BLOCKED", { target = target.id, status = id, reason = "STUN_IMMUNE" })
		return false
	end

	local immune = if target.passive then target.passive.immuneStatuses else nil
	if immune and table.find(immune, id) then
		Log.emit(state, "STATUS_BLOCKED", { target = target.id, status = id, reason = "PASSIVE" })
		return false
	end

	local duration = opts.duration
		or (
			if id == "SLEEP" then Config.SLEEP_DURATION elseif SKIPS_TURN[id] then 1 else Config.DEFAULT_STATUS_DURATION
		)
	local value = opts.value or 0
	local existing = target.statuses[id]
	if existing and (id == "CHARM" or id == "FREEZE" or id == "SLEEP") then
		return false -- can't be stacked or extended
	end

	if existing and opts.extends then
		duration = existing.duration + 1
		value = math.max(value, existing.value)
	end
	if id == "SHIELD" and existing and opts.adds then
		value += existing.value
	end
	if id == "SHIELD" and existing and existing.value >= value then
		-- Shields don't stack: the bigger one is kept.
		return false
	end
	-- Refreshing an Up or Down never makes it weaker.
	local strength = Query.modifier(id, value)
	if existing and strength and strength < (Query.modifier(id, existing.value) or 0) then
		value = existing.value
	end

	-- More Shield on top of one that mends goes on mending.
	local mend, size, sourceId = opts.mend, nil :: number?, opts.sourceId
	if id == "SHIELD" and existing and opts.adds and existing.mend then
		mend = existing.mend
		size = (existing.size or existing.value) + value - existing.value
		sourceId = existing.sourceId
	elseif mend then
		size = value
	end

	local stacks = opts.stacks or 1
	if id == "POISON" then
		local maxStacks = opts.maxStacks or Config.POISON_MAX_STACKS
		stacks = math.min((if existing then existing.stacks else 0) + 1, maxStacks)
	end

	target.statuses[id] = {
		id = id,
		duration = duration,
		stacks = stacks,
		value = value,
		sourceId = sourceId,
		allyId = opts.allyId,
		mend = mend,
		size = size,
	}
	Log.emit(state, if existing then "STATUS_REFRESHED" else "STATUS_APPLIED", {
		target = target.id,
		status = id,
		duration = duration,
		stacks = stacks,
		value = value,
		source = opts.sourceId,
		ally = opts.allyId,
	})
	return true
end

-- Uses up one stack; the last one takes the status with it.
function Statuses.spend(state: BattleState, unit: Unit, id: StatusId)
	local status = unit.statuses[id]
	if status then
		status.stacks -= 1
		if status.stacks <= 0 then
			unit.statuses[id] = nil
		end
		Log.emit(state, "STATUS_SPENT", { target = unit.id, status = id, stacks = status.stacks })
	end
end

function Statuses.remove(state: BattleState, unit: Unit, id: StatusId, eventType: string)
	if unit.statuses[id] then
		unit.statuses[id] = nil
		Log.emit(state, eventType, { target = unit.id, status = id })
	end
end

local function removeFirst(
	state: BattleState,
	unit: Unit,
	order: { StatusId },
	count: number,
	eventType: string
): number
	local removed = 0
	for _, id in order do
		if removed >= count then
			break
		end
		if unit.statuses[id] then
			Statuses.remove(state, unit, id, eventType)
			removed += 1
		end
	end
	return removed
end

-- Removes up to `count` debuffs. Returns how many were removed.
function Statuses.cleanse(state: BattleState, unit: Unit, count: number): number
	return removeFirst(state, unit, CLEANSE_ORDER, count, "STATUS_CLEANSED")
end

-- Removes up to `count` buffs. Returns how many were removed.
function Statuses.dispel(state: BattleState, unit: Unit, count: number): number
	return removeFirst(state, unit, DISPEL_ORDER, count, "STATUS_DISPELLED")
end

-- Burn / Poison / Regen at the start of the unit's turn. Returns the HP change
-- requests in order; the caller applies damage so shields/death stay in one place.
export type Tick = { status: string, amount: number, isHeal: boolean }

function Statuses.startOfTurnTicks(unit: Unit): { Tick }
	local ticks: { Tick } = {}
	local burn = unit.statuses.BURN
	if burn then
		table.insert(ticks, { status = "BURN", amount = math.max(1, math.floor(burn.value)), isHeal = false })
	end
	local poison = unit.statuses.POISON
	if poison then
		local amount = math.max(1, math.floor((unit.poisonHp or unit.maxHp) * Config.POISON_MAX_HP_PCT * poison.stacks))
		table.insert(ticks, { status = "POISON", amount = amount, isHeal = false })
	end
	local regen = unit.statuses.REGEN
	if regen then
		local share = if regen.value > 0 then regen.value else Config.REGEN_MAX_HP_PCT
		table.insert(ticks, { status = "REGEN", amount = math.floor(unit.maxHp * share), isHeal = true })
	end
	return ticks
end

-- Takes the Lifelines that `sourceId` gave off its side, except the one on `keep`.
function Statuses.cutLifelines(state: BattleState, side: Types.Side, sourceId: string, keep: Unit?)
	for _, unit in Query.living(state, side) do
		local line = unit.statuses.LIFELINE
		if line and line.sourceId == sourceId and unit ~= keep then
			Statuses.remove(state, unit, "LIFELINE", "STATUS_EXPIRED")
		end
	end
end

-- Lifelines count rounds: called as each one begins.
function Statuses.startRound(state: BattleState)
	for _, side in { "A", "B" } :: { Types.Side } do
		for _, unit in Query.living(state, side) do
			local line = unit.statuses.LIFELINE
			if line then
				line.duration -= 1
				if line.duration <= 0 then
					Statuses.remove(state, unit, "LIFELINE", "STATUS_EXPIRED")
				end
			end
		end
	end
end

-- Counts down every duration except those of statuses that are consumed when a turn is
-- skipped, and of Lifelines.
function Statuses.decrementDurations(state: BattleState, unit: Unit)
	for _, id in ALL do
		local status = unit.statuses[id]
		if status and not SKIPS_TURN[id] and id ~= "LIFELINE" then
			status.duration -= 1
			if status.duration <= 0 then
				local mend, size = status.mend, status.size
				if mend and size then
					local amount = size * mend.expired + (size - status.value) * mend.absorbed
					unit.mending = { amount = amount, sourceId = status.sourceId, how = "EXPIRED" }
				end
				Statuses.remove(state, unit, id, "STATUS_EXPIRED")
			end
		end
	end
end

return Statuses
