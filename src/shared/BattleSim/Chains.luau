--!strict
-- Chase chain resolution (GAME_DESIGN.md §5.6):
--   1. An action applies combo state S to the primary target.
--   2. The lowest-slot living, non-stunned unit on the acting side whose chase
--      triggers on S and who hasn't chased this round, chases.
--   3. Its chase applies a new state (or none, ending the chain). Repeat.
-- Each unit chases at most once per round, the chain starter included. A passive
-- (`chaseVsStatus`) can add chases beyond that when nobody else can take the link.
-- The battlefield can allow more chases a round, or cut chains short.

local Effects = require("./Effects")
local Log = require("./Log")
local Query = require("./Query")
local Types = require("./Types")

type BattleState = Types.BattleState
type Unit = Types.Unit

local Chains = {}

local function canChase(unit: Unit, comboState: Types.ComboState, chased: { [string]: boolean }): boolean
	if not unit.alive or Query.isHelpless(unit) or chased[unit.id] then
		return false
	end
	local chase: Types.MoveDef? = unit.kit.CHASE -- mobs have none
	local triggers = if chase then chase.triggers else nil
	return triggers ~= nil and table.find(triggers, comboState) ~= nil
end

-- A passive can give a unit extra chases on targets with a certain status.
-- These ignore the once-per-round limit. Chains still end, because everyone
-- else's chases run out and the unit's own result isn't one of its triggers.
local function canChaseByPassive(unit: Unit, comboState: Types.ComboState, marks: { [Types.StatusId]: any }): boolean
	local extra = if unit.passive then unit.passive.chaseVsStatus else nil
	return extra ~= nil
		and not Query.isHelpless(unit)
		and marks[extra.status] ~= nil
		and table.find(extra.triggers, comboState) ~= nil
end

local function findChaser(
	state: BattleState,
	side: Types.Side,
	marks: { [Types.StatusId]: any }, -- statuses on the target
	comboState: Types.ComboState,
	chased: { [string]: boolean }
): Unit?
	for _, unit in Query.living(state, side) do
		if canChase(unit, comboState, chased) then
			return unit
		end
	end
	-- Passive chases only fill a gap, so they never cut a longer chain short.
	for _, unit in Query.living(state, side) do
		if canChaseByPassive(unit, comboState, marks) then
			return unit
		end
	end
	return nil
end

local function chasedSet(state: BattleState, side: Types.Side): { [string]: boolean }
	local set = {}
	for _, id in state.sides[side] do
		if state.units[id].chasedThisRound then
			set[id] = true
		end
	end
	return set
end

-- Chases a unit has in a round, and the most one chain can have.
local function limits(state: BattleState): (number, number)
	local field = state.options.field
	return if field then field.chases or 1 else 1, if field then field.chainLimit or math.huge else math.huge
end

-- Runs the chain. Returns the number of chases that happened, and who made the last one.
function Chains.resolve(
	state: BattleState,
	side: Types.Side,
	target: Unit,
	startState: Types.ComboState,
	ctx: Effects.Context,
	isBattleOver: () -> boolean
): (number, Unit?)
	local current: Types.ComboState? = startState
	local chases = 0
	local last: Unit? = nil
	local each, most = limits(state)
	while current and target.alive and chases < most and not isBattleOver() do
		local chaser = findChaser(state, side, target.statuses, current, chasedSet(state, side))
		if not chaser then
			break
		end
		chaser.chases += 1
		chaser.chasedThisRound = chaser.chases >= each
		chases += 1
		last, ctx.chase = chaser, chases
		local move = chaser.kit.CHASE
		ctx.combo += move.hits
		Log.emit(state, "CHASE_TRIGGERED", {
			chaser = chaser.id,
			target = target.id,
			trigger = current,
			moveId = move.id,
			chaseIndex = chases,
			comboCount = ctx.combo,
		})
		current = Effects.executeMove(state, chaser, move, target, ctx)
		local passive = chaser.passive
		if passive and passive.onChase and chaser.alive and not isBattleOver() then
			Effects.runPassive(state, chaser, passive.onChase, chaser)
		end
		local long = if target.passive then target.passive.onLongChain else nil
		if long and chases == long.chases and target.alive then
			Effects.runPassive(state, target, long.effects, target)
		end
	end
	return chases, last
end

-- Deterministic "what would happen" for the UI and AI: no damage, no RNG.
function Chains.preview(state: BattleState, caster: Unit, slot: Types.ActionSlot, target: Unit): Types.ChainPreview
	local move = caster.kit[slot]
	local result: Types.ChainPreview = { chasers = {}, totalHits = move.hits }
	if target.side ~= caster.side and target.statuses.DODGE then
		result.totalHits = 0
		return result
	end

	-- Statuses the target will have by then: each move's sure ones land before the next chase.
	local marks: { [Types.StatusId]: any } = table.clone(target.statuses)
	local function addMarks(from: Types.MoveDef)
		for _, effect in from.effects do
			if
				effect.op == "STATUS"
				and (effect.scope == nil or effect.scope == "PRIMARY")
				and (effect.chance or 1) >= 1
			then
				marks[effect.status :: Types.StatusId] = true
			end
		end
	end
	addMarks(move)

	local current: Types.ComboState? = nil
	for _, effect in move.effects do
		if effect.op == "COMBO" then
			current = effect.state
		end
	end
	if current == nil or Query.isImmuneToCombo(state, target, current) then
		return result
	end

	local chased = chasedSet(state, caster.side)
	local each, most = limits(state)
	local more: { [string]: number } = {}
	while current and #result.chasers < most do
		local chaser = findChaser(state, caster.side, marks, current, chased)
		if not chaser then
			break
		end
		more[chaser.id] = (more[chaser.id] or 0) + 1
		chased[chaser.id] = chaser.chases + more[chaser.id] >= each
		table.insert(result.chasers, chaser.id)
		result.totalHits += chaser.kit.CHASE.hits
		addMarks(chaser.kit.CHASE)

		local nextState: Types.ComboState? = nil
		for _, effect in chaser.kit.CHASE.effects do
			if effect.op == "COMBO" then
				nextState = effect.state
			end
		end
		if nextState and Query.isImmuneToCombo(state, target, nextState) then
			nextState = nil
		end
		current = nextState
	end
	return result
end

return Chains
