--!strict
-- Battle setup and the one-turn state machine (implementation-plan.md §3.2).
--
-- TURN_START(unit)
--   1. Burn / Poison / Regen ticks           (may kill)
--   2. cooldowns −1
--   3. status durations −1, expire at 0      (STUN, CHARM, FREEZE and SLEEP excluded)
--   4. one of those four → use it up, gain 1-turn immunity to all of them, skip turn
--      (SLEEP takes several turns)
--      otherwise → passives that run at the start of a turn
--   5. manual side → wait for TurnInput (phase AWAIT_ACTION); else AI picks
-- ACTION
--   6. ACTION_CAST, run effects
--   7. a combo state landed on the primary target → chase chain
--   8. the combo is over → the primary target's combo state clears (back to neutral)
--      a passive with `echo` adds a free Attack after every Nth action
--   9. Counterattacks (once per defender per enemy turn, never combo states)
-- After 1, 4, 8 and 9: reactions to what happened, boss phases among them (Reactions)
-- A round begins with the battlefield's pulses (Field).
-- TURN_END → a unit in another form counts that turn off, and changes back after the last → win check

local AI = require("./AI")
local Boons = require("./Boons")
local Chains = require("./Chains")
local Config = require("./Config")
local Effects = require("./Effects")
local Field = require("./Field")
local Items = require("./Items")
local Log = require("./Log")
local Pets = require("./Pets")
local Query = require("./Query")
local Reactions = require("./Reactions")
local Rng = require("./Rng")
local Statuses = require("./Statuses")
local Targeting = require("./Targeting")
local Triggers = require("./Triggers")
local Types = require("./Types")

type BattleState = Types.BattleState
type Unit = Types.Unit
type Side = Types.Side

local Turn = {}

---------------------------------------------------------------------------
-- Setup
---------------------------------------------------------------------------

local function makeUnit(
	snapshot: Types.UnitSnapshot,
	side: Side,
	slot: number,
	pet: Types.PetSnapshot?,
	field: Types.FieldDef?,
	boons: { Types.Boon }
): Unit
	local stats = if pet then Pets.boost(snapshot.stats, pet) else table.clone(snapshot.stats)
	local passive = snapshot.passive
	if passive and passive.maxHpPct then
		stats.hp = math.floor(stats.hp * (1 + passive.maxHpPct))
	end
	if field then
		stats = Field.stats(field, stats, side, snapshot.element)
	end
	local skill, ult = snapshot.kit.SKILL, snapshot.kit.ULT -- mobs may have neither
	local hp = snapshot.startHp or stats.hp
	if snapshot.startShare then
		hp = math.max(1, math.ceil(stats.hp * snapshot.startShare))
	end
	local healing = if pet then pet.team.healing else nil
	local function ready(turns: number, slot: "SKILL" | "ULT"): number
		return math.max(0, turns - Boons.sooner(boons, slot))
	end
	if #boons > 0 then
		healing = (healing or 0) + Boons.healing(boons)
	end
	return {
		id = side .. tostring(slot),
		side = side,
		slot = slot,
		defId = snapshot.defId,
		name = snapshot.name,
		element = snapshot.element,
		stats = stats,
		maxHp = stats.hp,
		hp = math.min(hp, stats.hp),
		alive = true,
		kit = snapshot.kit,
		passive = passive,
		form = snapshot.form,
		ownKit = snapshot.kit,
		cooldowns = {
			ATTACK = 0,
			SKILL = if skill then ready(skill.initialCooldown or 0, "SKILL") else 0,
			ULT = if ult then ready(ult.initialCooldown or Config.ULT_INITIAL_COOLDOWN, "ULT") else 0,
		},
		statuses = {},
		healing = healing,
		items = snapshot.items,
		poisonHp = snapshot.poisonHp,
		comboState = nil,
		chasedThisRound = false,
		chases = 0,
		phase = 0,
		turnsActed = 0,
	}
end

-- Marks the battle over. BATTLE_END itself is logged by `logEnd` once the
-- current turn has finished, so it is always the last event of the battle.
local function endBattle(state: BattleState, winner: Side?, reason: string)
	state.phase = "ENDED"
	state.winner = winner
	state.endReason = reason
end

local function logEnd(state: BattleState)
	if state.phase ~= "ENDED" or state.endLogged then
		return
	end
	state.endLogged = true
	state.activeId = nil
	local hp = {}
	for _, side in { "A", "B" } :: { Side } do
		for _, id in state.sides[side] do
			hp[id] = state.units[id].hp
		end
	end
	Log.emit(state, "BATTLE_END", { winner = state.winner, reason = state.endReason, round = state.round, hp = hp })
end

-- Ends the battle if a side is wiped. Returns true if the battle is over.
local function checkEnd(state: BattleState): boolean
	if state.phase == "ENDED" then
		return true
	end
	local aAlive = #Query.living(state, "A") > 0
	local bAlive = #Query.living(state, "B") > 0
	if not aAlive or not bAlive then
		local winner: Side? = if aAlive then "A" elseif bAlive then "B" else nil
		endBattle(state, winner, "DEFEAT")
		return true
	end
	return false
end

function Turn.new(
	teamA: Types.TeamSnapshot,
	teamB: Types.TeamSnapshot,
	seed: number,
	options: Types.BattleOptions?
): BattleState
	local opts: Types.BattleOptions = options or {}
	local state: BattleState = {
		units = {},
		sides = { A = {}, B = {} },
		opener = opts.opener or "A",
		options = opts,
		round = 0,
		turnCount = 0,
		turnOrder = {},
		cursor = 0,
		activeId = nil,
		phase = "TURN_START",
		rng = Rng.new(seed),
		winner = nil,
		endReason = nil,
		endLogged = false,
		events = {},
	}
	local pets: { [Side]: Types.PetSnapshot } = opts.pets or {}
	local field = opts.field
	for side, team in { A = teamA, B = teamB } :: { [Side]: Types.TeamSnapshot } do
		for slot, snapshot in team do
			local unit = makeUnit(snapshot, side, slot, pets[side], field, Boons.of(state, side))
			state.units[unit.id] = unit
			state.sides[side][slot] = unit.id
		end
	end

	local roster = {}
	for _, side in { "A", "B" } :: { Side } do
		for _, id in state.sides[side] do
			local u = state.units[id]
			table.insert(roster, {
				id = id,
				side = u.side,
				slot = u.slot,
				defId = u.defId,
				name = u.name,
				element = u.element,
				hp = u.hp,
				maxHp = u.maxHp,
			})
		end
	end
	Log.emit(state, "BATTLE_START", {
		seed = seed,
		opener = state.opener,
		units = roster,
		pets = if next(pets) then pets else nil,
		field = if field then { id = field.id, name = field.name, text = field.text } else nil,
	})

	-- Battle-start passives, opener side first, slot order.
	for _, side in { state.opener, Query.other(state.opener) } do
		for _, id in state.sides[side] do
			local unit = state.units[id]
			local passive = unit.passive
			if passive and passive.onBattleStart then
				Effects.runPassive(state, unit, passive.onBattleStart, unit)
			end
		end
	end
	local shield = opts.secondSideShield or 0
	if shield > 0 then
		for _, id in state.sides[Query.other(state.opener)] do
			local unit = state.units[id]
			Statuses.apply(state, unit, "SHIELD", { value = math.floor(unit.maxHp * shield) })
		end
	end
	for _, side in { state.opener, Query.other(state.opener) } do
		for _, id in state.sides[side] do
			Items.battleStart(state, state.units[id])
		end
	end
	for _, side in { state.opener, Query.other(state.opener) } do
		local pet = pets[side]
		if pet and not pet.start.round then
			Pets.act(state, side, pet)
		end
	end
	for _, side in { state.opener, Query.other(state.opener) } do
		Triggers.run(state, side, "START", nil, nil, {})
	end
	Reactions.settle(state)
	checkEnd(state)
	return state
end

---------------------------------------------------------------------------
-- Turn order
---------------------------------------------------------------------------

-- Opener slot 1 → other slot 1 → opener slot 2 → ... → slot 4.
local function buildOrder(state: BattleState): { string }
	local order = {}
	local first, second = state.opener, Query.other(state.opener)
	for slot = 1, 4 do
		for _, side in { first, second } do
			local id = state.sides[side][slot]
			if id then
				table.insert(order, id)
			end
		end
	end
	return order
end

local function nextActor(state: BattleState): Unit?
	local maxRounds = state.options.maxRounds or Config.MAX_ROUNDS
	while true do
		state.cursor += 1
		if state.cursor > #state.turnOrder then
			if state.round >= maxRounds then
				endBattle(state, nil, "ROUND_LIMIT")
				return nil
			end
			state.round += 1
			state.turnOrder = buildOrder(state)
			state.cursor = 1
			for _, unit in state.units do
				unit.chasedThisRound, unit.chases = false, 0
			end
			Log.emit(state, "ROUND_START", { round = state.round, order = table.clone(state.turnOrder) })
			Statuses.startRound(state)
			Field.startRound(state)
			for _, side in { state.opener, Query.other(state.opener) } do
				local pet = (state.options.pets or {} :: any)[side]
				if pet and pet.start.round == state.round and #Query.living(state, side) > 0 then
					Pets.act(state, side, pet)
				end
			end
			for _, side in { state.opener, Query.other(state.opener) } do
				Triggers.run(state, side, "ROUND", nil, nil, { n = state.round })
			end
			Reactions.settle(state)
			if checkEnd(state) then
				return nil
			end
		end
		local unit = state.units[state.turnOrder[state.cursor]]
		if unit.alive then
			return unit
		end
	end
end

---------------------------------------------------------------------------
-- Turn phases
---------------------------------------------------------------------------

-- Steps 1–4. Returns true if the unit still gets to act.
local function startTurn(state: BattleState, unit: Unit): boolean
	state.activeId = unit.id
	state.turnCount += 1
	Log.emit(state, "TURN_START", { unit = unit.id, round = state.round })

	for _, tick in Statuses.startOfTurnTicks(unit) do
		if tick.isHeal then
			Effects.heal(state, unit, tick.amount, unit.id)
		else
			Effects.applyTickDamage(state, unit, tick.amount, tick.status)
		end
		if not unit.alive then
			Reactions.settle(state)
			return false
		end
	end
	Reactions.settle(state)
	if not unit.alive then
		return false
	end

	unit.cooldowns.SKILL = math.max(0, unit.cooldowns.SKILL - 1)
	unit.cooldowns.ULT = math.max(0, unit.cooldowns.ULT - 1)
	Statuses.decrementDurations(state, unit)

	-- Several at once still cost only one turn.
	local lost = false
	for _, id in { "STUN", "CHARM", "FREEZE", "SLEEP" } :: { Types.StatusId } do
		local status = unit.statuses[id]
		if status then
			lost = true
			status.duration = if id == "SLEEP" then status.duration - 1 else 0
			local asleep = status.duration > 0
			if not asleep then
				unit.statuses[id] = nil
			end
			Log.emit(state, id .. "_SKIPPED_TURN", {
				unit = unit.id,
				turns = if asleep then status.duration else nil, -- still to lose
			})
		end
	end
	if lost then
		if not unit.statuses.SLEEP then
			Statuses.apply(state, unit, "STUN_IMMUNE", { duration = 1 })
		end
		return false
	end
	Reactions.turnBegins(state, unit)
	Reactions.settle(state)
	return unit.alive
end

local function endTurn(state: BattleState, unit: Unit)
	if state.phase ~= "ENDED" then
		Effects.countDownForm(state, unit)
	end
	Log.emit(state, "TURN_END", { unit = unit.id })
	if state.phase ~= "ENDED" then
		state.phase = "TURN_START"
	end
	state.activeId = nil
end

local function runCounterattacks(state: BattleState, actingSide: Side, ctx: Effects.Context)
	local hitBy = ctx.hitBy
	if not hitBy then
		return
	end
	for _, defender in Query.living(state, Query.other(actingSide)) do
		if checkEnd(state) then
			return
		end
		local attackerId = hitBy[defender.id]
		if attackerId and defender.alive and defender.statuses.COUNTERATTACK and not Query.isHelpless(defender) then
			local attacker = state.units[attackerId]
			if attacker.alive then
				Log.emit(state, "COUNTERATTACK_TRIGGERED", {
					unit = defender.id,
					target = attacker.id,
					moveId = defender.kit.ATTACK.id,
				})
				local counterCtx = Effects.newContext()
				counterCtx.hitBy = nil -- a counter can't trigger another counter
				counterCtx.skipCombo = true
				counterCtx.multScale = Config.COUNTER_MULT
				Effects.executeMove(state, defender, defender.kit.ATTACK, attacker, counterCtx)
			end
		end
	end
end

-- A passive with `echo`: every so many actions, one more Attack for free.
local function echo(state: BattleState, unit: Unit, primary: Unit, ctx: Effects.Context)
	local every = if unit.passive then unit.passive.echo else nil
	if not every or not unit.alive then
		return
	end
	local count = (unit.echoes or 0) + 1
	unit.echoes = count % every
	if count < every then
		return
	end
	local target = if primary.side ~= unit.side and primary.alive
		then primary
		else Query.lowestHp(Query.enemies(state, unit))
	if not target then
		return
	end
	local passive = unit.passive :: Types.PassiveDef
	Log.emit(state, "ECHO_TRIGGERED", {
		unit = unit.id,
		target = target.id,
		moveId = unit.kit.ATTACK.id,
		name = passive.name,
	})
	local free = Effects.newContext()
	free.hitBy = ctx.hitBy -- one Counterattack answers the whole turn
	free.skipCombo = true
	Effects.executeMove(state, unit, unit.kit.ATTACK, target, free)
end

-- Returns an error string if the input is illegal.
local function validate(state: BattleState, unit: Unit, input: Types.TurnInput): string?
	for _, action in Targeting.legalActions(state, unit) do
		if action.slot == input.slot then
			if #action.targets == 0 or (input.targetId and table.find(action.targets, input.targetId)) then
				return nil
			end
			return "ILLEGAL_TARGET"
		end
	end
	return "ILLEGAL_ACTION"
end

local function performAction(state: BattleState, unit: Unit, input: Types.TurnInput)
	local move = unit.kit[input.slot]
	if input.slot == "SKILL" then
		unit.cooldowns.SKILL = move.cooldown or Config.SKILL_COOLDOWN
	elseif input.slot == "ULT" then
		unit.cooldowns.ULT = move.cooldown or Config.ULT_COOLDOWN
	end

	local primary: Unit = if input.targetId
		then state.units[input.targetId]
		else Targeting.autoPrimary(state, unit, move)
	local targets = Effects.resolveTargets(state, unit, move, primary)
	local targetIds = {}
	for _, t in targets do
		table.insert(targetIds, t.id)
	end
	Log.emit(state, "ACTION_CAST", {
		caster = unit.id,
		slot = input.slot,
		moveId = move.id,
		primary = primary.id,
		targets = targetIds,
	})

	local ctx = Effects.newContext()
	ctx.combo = move.hits
	if #Boons.of(state, unit.side) > 0 then
		ctx.elements = { [unit.element] = true }
	end
	local applied = Effects.executeMove(state, unit, move, primary, ctx)
	local target = primary -- of the chain
	if not applied and not checkEnd(state) then
		applied, target = Chains.open(state, unit, move, primary, ctx)
	end

	local chases, last = 0, nil :: Unit?
	local on = { target }
	if applied and not checkEnd(state) then
		Triggers.run(state, unit.side, "LAUNCH", unit, target, { state = applied, slot = input.slot })
		chases, last, on = Chains.resolve(state, unit.side, target, applied, ctx, function()
			return checkEnd(state)
		end)
		target = on[#on]
		if chases > 0 then
			Log.emit(state, "CHAIN_END", { target = target.id, chases = chases, comboCount = ctx.combo })
		end
	end

	-- The combo is over: the target gets back up instead of staying launched or down.
	for _, launched in on do
		if launched.alive and launched.comboState then
			Log.emit(state, "COMBO_STATE_CLEARED", { target = launched.id, state = launched.comboState })
			launched.comboState = nil
		end
	end

	if last then
		Reactions.chained(state, target, chases, last)
		Triggers.run(state, unit.side, "CHAIN", last, target, { n = chases })
	end
	Triggers.run(state, unit.side, "ACTION", unit, nil, { slot = input.slot })
	if not checkEnd(state) then
		echo(state, unit, primary, ctx)
	end
	Triggers.falls(state, unit)
	Reactions.settle(state)

	if not checkEnd(state) then
		runCounterattacks(state, unit.side, ctx)
		Reactions.settle(state)
	end
	checkEnd(state)
end

local function isManual(state: BattleState, side: Side): boolean
	local manual = state.options.manual
	return manual ~= nil and manual[side] == true
end

---------------------------------------------------------------------------
-- Public step
---------------------------------------------------------------------------

-- Advances exactly one turn (or resumes the one waiting for input).
-- Returns the events produced, the pending input request (manual turns), and
-- an error code if `input` was illegal.
function Turn.step(state: BattleState, input: Types.TurnInput?): ({ Types.Event }, Types.Awaiting?, string?)
	local function flush(): { Types.Event }
		logEnd(state)
		local events = state.events
		state.events = {}
		return events
	end

	if state.phase == "ENDED" then
		return flush(), nil, nil
	end

	if state.phase == "AWAIT_ACTION" then
		local unit = state.units[state.activeId :: string]
		local awaiting = { unitId = unit.id, actions = Targeting.legalActions(state, unit) }
		if not input then
			return flush(), awaiting, nil
		end
		local err = validate(state, unit, input)
		if err then
			return flush(), awaiting, err
		end
		performAction(state, unit, input)
		endTurn(state, unit)
		return flush(), nil, nil
	end

	local unit = nextActor(state)
	if not unit then
		return flush(), nil, nil -- round limit reached
	end
	local canAct = startTurn(state, unit)
	if checkEnd(state) or not canAct then
		endTurn(state, unit)
		return flush(), nil, nil
	end

	if isManual(state, unit.side) then
		state.phase = "AWAIT_ACTION"
		return flush(), { unitId = unit.id, actions = Targeting.legalActions(state, unit) }, nil
	end

	performAction(state, unit, AI.choose(state, unit))
	endTurn(state, unit)
	return flush(), nil, nil
end

return Turn
