--!strict
-- Chase chain resolution (GAME_DESIGN.md §5.6):
--   1. An action applies combo state S to the primary target.
--   2. The lowest-slot living, non-stunned unit on the acting side whose chase
--      triggers on S and who hasn't chased this round, chases.
--   3. Its chase applies a new state (or none, ending the chain). Repeat.
-- Each unit chases at most once per round, the chain starter included.

local Effects = require("./Effects")
local Log = require("./Log")
local Query = require("./Query")
local Types = require("./Types")

type BattleState = Types.BattleState
type Unit = Types.Unit

local Chains = {}

local function canChase(unit: Unit, comboState: Types.ComboState, chased: { [string]: boolean }): boolean
	if not unit.alive or unit.statuses.STUN or chased[unit.id] then
		return false
	end
	local triggers = unit.kit.CHASE.triggers
	return triggers ~= nil and table.find(triggers, comboState) ~= nil
end

local function findChaser(
	state: BattleState,
	side: Types.Side,
	comboState: Types.ComboState,
	chased: { [string]: boolean }
): Unit?
	for _, unit in Query.living(state, side) do
		if canChase(unit, comboState, chased) then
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

-- Runs the chain. Returns the number of chases that happened.
function Chains.resolve(
	state: BattleState,
	side: Types.Side,
	target: Unit,
	startState: Types.ComboState,
	ctx: Effects.Context,
	isBattleOver: () -> boolean
): number
	local current: Types.ComboState? = startState
	local chases = 0
	while current and target.alive and not isBattleOver() do
		local chaser = findChaser(state, side, current, chasedSet(state, side))
		if not chaser then
			break
		end
		chaser.chasedThisRound = true
		chases += 1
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
	end
	return chases
end

-- Deterministic "what would happen" for the UI and AI: no damage, no RNG.
function Chains.preview(state: BattleState, caster: Unit, slot: Types.ActionSlot, target: Unit): Types.ChainPreview
	local move = caster.kit[slot]
	local result: Types.ChainPreview = { chasers = {}, totalHits = move.hits }
	if target.side ~= caster.side and target.statuses.DODGE then
		result.totalHits = 0
		return result
	end

	local current: Types.ComboState? = nil
	for _, effect in move.effects do
		if effect.op == "COMBO" then
			current = effect.state
		end
	end
	if current == nil or Query.isImmuneToCombo(target, current) then
		return result
	end

	local chased = chasedSet(state, caster.side)
	while current do
		local chaser = findChaser(state, caster.side, current, chased)
		if not chaser then
			break
		end
		chased[chaser.id] = true
		table.insert(result.chasers, chaser.id)
		result.totalHits += chaser.kit.CHASE.hits

		local nextState: Types.ComboState? = nil
		for _, effect in chaser.kit.CHASE.effects do
			if effect.op == "COMBO" then
				nextState = effect.state
			end
		end
		if nextState and Query.isImmuneToCombo(target, nextState) then
			nextState = nil
		end
		current = nextState
	end
	return result
end

return Chains
