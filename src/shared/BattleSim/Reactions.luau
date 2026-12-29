--!strict
-- What happens once a move and its whole chain are over: allies react to a fall, units
-- react to a debuff, bosses enter their next phase. Waiting for the end keeps chains in
-- one piece, and damage past a phase's line counts in full (unless the phase `holds`).

local Boons = require("./Boons")
local Effects = require("./Effects")
local Items = require("./Items")
local Log = require("./Log")
local Query = require("./Query")
local Triggers = require("./Triggers")
local Types = require("./Types")

type BattleState = Types.BattleState
type Unit = Types.Unit

local Reactions = {}

local function beginPhase(state: BattleState, unit: Unit, phase: Types.PhaseDef)
	unit.phase += 1
	Log.emit(state, "PHASE_STARTED", { unit = unit.id, phase = unit.phase, name = phase.name })
	if phase.kit then
		local kit = table.clone(unit.ownKit)
		for slot, move in phase.kit do
			kit[slot] = move
			if slot == "SKILL" or slot == "ULT" then
				unit.cooldowns[slot :: Types.ActionSlot] = move.initialCooldown or 0
			end
		end
		unit.ownKit = kit
		if not unit.formId then
			unit.kit = kit
		end
	end
	Effects.runEffects(state, unit, "phase", phase.name, phase.effects or {}, unit)
end

local function nextPhase(unit: Unit): Types.PhaseDef?
	local phases = if unit.passive then unit.passive.phases else nil
	local phase = if phases then phases[unit.phase + 1] else nil
	return if phase and unit.alive and unit.hp <= unit.maxHp * phase.below then phase else nil
end

-- Runs everything that is waiting, and what that sets off in turn. It always ends: phases
-- come once, a unit reacts to debuffs once a round, and only so many can fall.
function Reactions.settle(state: BattleState)
	local again = true
	while again do
		again = false
		for _, side in { "A", "B" } :: { Types.Side } do
			for _, id in state.sides[side] do
				if #Query.living(state, "A") == 0 or #Query.living(state, "B") == 0 then
					return -- the battle is over
				end
				local unit = state.units[id]
				if unit.fell then
					unit.fell = nil
					for _, ally in Query.living(state, side) do
						local passive = ally.passive
						if ally.alive and passive and passive.onAllyDefeated then
							Effects.runPassive(state, ally, passive.onAllyDefeated, ally)
							again = true
						end
						if ally.alive and Items.allyFell(state, ally) then
							again = true
						end
					end
					if #Boons.of(state, side) > 0 then
						Triggers.run(state, side, "FALL", nil, nil, {})
						again = true
					end
				end
				local by = unit.afflictedBy
				if by then
					unit.afflictedBy, unit.afflictedRound = nil, state.round
					local hook = (unit.passive :: Types.PassiveDef).onStatusReceived
					if unit.alive and hook then
						Effects.runPassive(state, unit, hook.effects, state.units[by])
						again = true
					end
				end
				if unit.undone then
					unit.undone = nil
					local hook = (unit.passive :: Types.PassiveDef).onCleansed
					if unit.alive and hook then
						Effects.runPassive(state, unit, hook.effects, unit)
						again = true
					end
				end
				if Items.hurt(state, unit) then
					again = true
				end
				local phase = nextPhase(unit)
				while phase do
					beginPhase(state, unit, phase)
					again = true
					phase = nextPhase(unit)
				end
			end
		end
	end
end

-- A chain on `target` has ended.
function Reactions.chained(state: BattleState, target: Unit, chases: number, last: Unit)
	local hook = if target.passive then target.passive.onChained else nil
	if hook and target.alive and chases >= hook.chases then
		Effects.runPassive(state, target, hook.effects, last)
	end
end

-- The unit can use this turn: `reviveAlly` first, then `onTurns`. It is its turn from here
-- on: whatever freezes it as an answer to these takes the next one (CONTRACTS §1.2).
function Reactions.turnBegins(state: BattleState, unit: Unit)
	unit.turnsActed += 1
	local passive = unit.passive
	if not passive then
		return
	end
	local revive = passive.reviveAlly
	if revive and not unit.revived then
		for _, id in state.sides[unit.side] do
			local ally = state.units[id]
			if not ally.alive then
				unit.revived = true
				ally.alive, ally.fell = true, nil
				ally.bar = 0
				ally.hp = math.max(1, math.floor(ally.maxHp * revive.hp))
				Log.emit(state, "PASSIVE_TRIGGERED", { unit = unit.id, passiveId = passive.id, name = passive.name })
				Log.emit(state, "UNIT_REVIVED", { unit = ally.id, by = unit.id, hp = ally.hp })
				break
			end
		end
	end
	local onTurns = passive.onTurns
	if onTurns and unit.turnsActed % onTurns.every == 0 then
		Effects.runPassive(state, unit, onTurns.effects, unit)
	end
end

return Reactions
