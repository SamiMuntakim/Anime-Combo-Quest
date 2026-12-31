--!strict
-- Chase chain resolution (GAME_DESIGN.md §5.6):
--   1. An action applies combo state S to the primary target.
--   2. The lowest-slot living, non-stunned unit on the acting side whose chase
--      triggers on S and who hasn't chased in this chain yet, chases.
--   3. Its chase applies a new state (or none, ending the chain). Repeat.
-- Each unit chases at most once per chain, the chain starter included. With enough heroes
-- in it the whole team strikes every enemy once more (`finish`). A passive
-- (`chaseVsStatus`) can add chases beyond that when nobody else can take the link.
-- The battlefield can allow more chases each, or cut chains short. Boons bend nearly
-- all of this (Boons, Triggers).

local Boons = require("./Boons")
local Config = require("./Config")
local Effects = require("./Effects")
local Items = require("./Items")
local Log = require("./Log")
local Query = require("./Query")
local Triggers = require("./Triggers")
local Types = require("./Types")

type BattleState = Types.BattleState
type Unit = Types.Unit

local Chains = {}

-- `states`: the launch, and whatever else it counts as.
local function answers(triggers: { Types.ComboState }, states: { Types.ComboState }): boolean
	for _, comboState in states do
		if table.find(triggers, comboState) then
			return true
		end
	end
	return false
end

local function canChase(
	unit: Unit,
	states: { Types.ComboState }?, -- nil: any launch will do
	chased: { [string]: boolean },
	awake: boolean
): boolean
	if not unit.alive or (Query.isHelpless(unit) and not awake) or chased[unit.id] then
		return false
	end
	local chase: Types.MoveDef? = unit.kit.CHASE -- mobs have none
	local triggers = if chase then chase.triggers else nil
	return triggers ~= nil and (states == nil or answers(triggers, states))
end

-- A passive can give a unit extra chases on targets with a certain status.
-- These ignore the once-per-chain limit. Chains still end, because everyone
-- else's chases run out and the unit's own result isn't one of its triggers.
-- (Boons can turn it into one; then Boons.MOST ends the chain.)
local function canChaseByPassive(
	unit: Unit,
	states: { Types.ComboState },
	marks: { [Types.StatusId]: any },
	awake: boolean
): boolean
	local extra = if unit.passive then unit.passive.chaseVsStatus else nil
	return extra ~= nil
		and (awake or not Query.isHelpless(unit))
		and marks[extra.status] ~= nil
		and answers(extra.triggers, states)
end

local function findChaser(
	state: BattleState,
	side: Types.Side,
	marks: { [Types.StatusId]: any }, -- statuses on the target
	comboState: Types.ComboState,
	chased: { [string]: boolean },
	loose: boolean -- a boon lets anybody take the link if nobody can
): (Unit?, boolean)
	local boons = Boons.of(state, side)
	local states, awake = Boons.states(boons, comboState), Boons.awake(boons)
	local living = Query.living(state, side)
	if Boons.reverse(boons) then
		local turned = {}
		for i = #living, 1, -1 do
			table.insert(turned, living[i])
		end
		living = turned
	end
	for _, unit in living do
		if canChase(unit, states, chased, awake) then
			return unit, false
		end
	end
	-- Passive chases only fill a gap, so they never cut a longer chain short.
	for _, unit in living do
		if canChaseByPassive(unit, states, marks, awake) then
			return unit, false
		end
	end
	for _, unit in if loose then living else {} do
		if canChase(unit, nil, chased, awake) then
			return unit, true
		end
	end
	return nil, false
end

local function chasedSet(state: BattleState, side: Types.Side): { [string]: boolean }
	local set = {}
	for _, id in state.sides[side] do
		if state.units[id].chased then
			set[id] = true
		end
	end
	return set
end

-- Chases a unit has in a chain, and the most one chain can have.
local function limits(state: BattleState): (number, number)
	local field = state.options.field
	return if field then field.chases or 1 else 1, if field then field.chainLimit or math.huge else math.huge
end

-- Puts a launch on someone from outside a move (Boons). Nil if it doesn't take.
local function put(state: BattleState, by: Unit, target: Unit, comboState: Types.ComboState): Types.ComboState?
	if Query.isImmuneToCombo(state, target, comboState) then
		Log.emit(state, "COMBO_STATE_BLOCKED", { target = target.id, state = comboState })
		return nil
	end
	target.comboState = comboState
	Log.emit(state, "COMBO_STATE_APPLIED", { target = target.id, state = comboState, by = by.id })
	return comboState
end

-- A boon can start a chain where a move alone doesn't: it launches with a move that has
-- no launch, or goes on with the next enemy after a hit that defeated the first.
function Chains.open(
	state: BattleState,
	caster: Unit,
	move: Types.MoveDef,
	target: Unit,
	ctx: Effects.Context
): (Types.ComboState?, Unit)
	local boons = Boons.of(state, caster.side)
	if #boons == 0 or ctx.missed or not caster.alive then
		return nil, target
	end
	local wanted: Types.ComboState? = ctx.wanted
	if not wanted then
		local own, boon = Boons.launch(boons, caster, move, target)
		if not own then
			return nil, target
		elseif target.alive then
			Triggers.announce(state, boon :: Types.Boon, caster)
			return put(state, caster, target, own), target
		end
		wanted = own
	end
	local other, boon = Boons.leap(state, boons, target)
	if not other then
		return nil, target
	end
	Triggers.announce(state, boon :: Types.Boon, caster)
	ctx.leapt = true
	return put(state, caster, other, wanted :: Types.ComboState), other
end

-- Runs the chain. Returns the number of chases that happened, who made the last one, and
-- everyone it was on: `target`, and those it went on to because of a boon.
function Chains.resolve(
	state: BattleState,
	side: Types.Side,
	target: Unit,
	startState: Types.ComboState,
	ctx: Effects.Context,
	isBattleOver: () -> boolean
): (number, Unit?, { Unit })
	local current: Types.ComboState? = startState
	local chases = 0
	local last: Unit? = nil
	local on = { target }
	local boons = Boons.of(state, side)
	local each, most = limits(state)
	most = math.min(most, Boons.most(boons))
	local loose = Boons.looseLinks(boons)

	-- One chase, with everything it sets off. Returns what it launched the target into.
	local function link(chaser: Unit, trigger: Types.ComboState, mult: number): Types.ComboState?
		chases += 1
		last, ctx.chase = chaser, chases
		local move = chaser.kit.CHASE
		ctx.combo += move.hits
		Log.emit(state, "CHASE_TRIGGERED", {
			chaser = chaser.id,
			target = target.id,
			trigger = trigger,
			moveId = move.id,
			chaseIndex = chases,
			comboCount = ctx.combo,
		})
		local had = Triggers.before(state, side, target)
		ctx.multScale = mult
		local landed = Effects.executeMove(state, chaser, move, target, ctx)
		ctx.multScale = 1
		local elements = ctx.elements
		if elements then
			elements[chaser.element] = true
		end
		local passive = chaser.passive
		if passive and passive.onChase and chaser.alive and not isBattleOver() then
			Effects.runPassive(state, chaser, passive.onChase, chaser)
		end
		if chaser.alive and not isBattleOver() then
			Items.chased(state, chaser, target)
		end
		if not isBattleOver() then
			Effects.allyChased(state, side)
		end
		local long = if target.passive then target.passive.onLongChain else nil
		if long and chases == long.chases and target.alive then
			Effects.runPassive(state, target, long.effects, target)
		end
		if next(had) ~= nil then
			Triggers.spread(state, chaser, target, had)
		end
		Triggers.run(state, side, "LINK", chaser, target, { n = chases, state = trigger })
		return landed
	end

	-- The same chase once more, for each boon that says so.
	local function repeats(chaser: Unit, trigger: Types.ComboState, atEnd: boolean)
		for _, rule in Boons.again(boons, chases, atEnd) do
			if chaser.alive and target.alive and chases < most and not isBattleOver() then
				Triggers.announce(state, rule.boon, chaser)
				current = link(chaser, trigger, rule.mult)
			end
		end
	end

	local lastTrigger = startState
	while current and target.alive and chases < most and not isBattleOver() do
		local chaser, filled = findChaser(state, side, target.statuses, current, chasedSet(state, side), loose > 0)
		if not chaser then
			break
		end
		if filled then
			loose -= 1
			for _, boon in boons do
				if boon.looseLinks then
					Triggers.announce(state, boon, chaser)
					break
				end
			end
		end
		chaser.chases += 1
		chaser.chased = chaser.chases >= each + Boons.moreChases(boons, chaser)
		lastTrigger = current
		current = link(chaser, lastTrigger, 1)
		repeats(chaser, lastTrigger, false)
		if not target.alive and ctx.wanted and not isBattleOver() then
			local other, boon = Boons.leap(state, boons, target)
			if other then
				Triggers.announce(state, boon :: Types.Boon, chaser)
				current = put(state, chaser, other, ctx.wanted)
				target, ctx.leapt = other, true
				table.insert(on, other)
			end
		end
	end
	if last then
		repeats(last, lastTrigger, true)
	end
	return chases, last, on
end

-- After the last chase, if enough heroes took part: one more hit on every enemy, which counts
-- as the last chaser's. If the chain knocked its target out, the first enemy still standing
-- takes the big hit instead.
-- Then everybody may chase again.
function Chains.finish(state: BattleState, caster: Unit, target: Unit, last: Unit?, ctx: Effects.Context)
	local heroes = 1
	for _, id in state.sides[caster.side] do
		local unit = state.units[id]
		heroes += if unit ~= caster and unit.chases > 0 then 1 else 0
		unit.chased, unit.chases = false, 0
	end
	local mult = Config.TEAM_FINISH[heroes]
	local enemies = Query.living(state, target.side)
	if not mult or not last or not last.alive or #enemies == 0 then
		return
	end
	if not target.alive then
		target = enemies[1]
	end
	ctx.combo += 1
	local targets = { target.id }
	for _, enemy in enemies do
		if enemy ~= target then
			table.insert(targets, enemy.id)
		end
	end
	Log.emit(state, "TEAM_FINISH", {
		unit = last.id,
		target = target.id,
		targets = targets,
		heroes = heroes,
		moveId = last.kit.CHASE.id,
		comboCount = ctx.combo,
	})
	local blow = Effects.newContext()
	blow.hitBy = nil -- a Counterattack would punish one hero for what all four did
	blow.skipCombo = true
	blow.sure = true
	blow.gentle = true -- nobody asleep or frozen is woken by it
	Effects.executeMove(state, last, {
		id = "team_finish",
		name = "Team Combo",
		slot = "CHASE",
		target = "AOE_ENEMY",
		hits = 1,
		effects = {
			{ op = "DAMAGE", mult = mult, scope = "PRIMARY" },
			{ op = "DAMAGE", mult = Config.TEAM_FINISH_OTHERS, scope = "OTHERS" },
		},
	}, target, blow)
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
	local boons = Boons.of(state, caster.side)
	if current == nil then
		current = Boons.launch(boons, caster, move, target)
	end
	if current == nil or Query.isImmuneToCombo(state, target, current) then
		return result
	end

	local chased = chasedSet(state, caster.side)
	local each, most = limits(state)
	most = math.min(most, Boons.most(boons))
	local loose = Boons.looseLinks(boons)
	local function add(chaser: Unit)
		table.insert(result.chasers, chaser.id)
		result.totalHits += chaser.kit.CHASE.hits
	end
	local function repeats(chaser: Unit, atEnd: boolean)
		for _ in Boons.again(boons, #result.chasers, atEnd) do
			if #result.chasers < most then
				add(chaser)
			end
		end
	end
	local last: Unit? = nil
	local more: { [string]: number } = {}
	while current and #result.chasers < most do
		local chaser, filled = findChaser(state, caster.side, marks, current, chased, loose > 0)
		if not chaser then
			break
		end
		loose -= if filled then 1 else 0
		more[chaser.id] = (more[chaser.id] or 0) + 1
		chased[chaser.id] = chaser.chases + more[chaser.id] >= each + Boons.moreChases(boons, chaser)
		last = chaser
		add(chaser)
		repeats(chaser, false)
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
	if last then
		repeats(last, true)
	end
	return result
end

return Chains
