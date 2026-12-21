--!strict
-- Read-only helpers over BattleState: sides, living units, element relations,
-- effective stats. Iteration is always over slot-ordered arrays, never `pairs`
-- over a dictionary, so results are deterministic.

local Config = require("./Config")
local Types = require("./Types")

type BattleState = Types.BattleState
type Unit = Types.Unit
type Side = Types.Side

local Query = {}

function Query.other(side: Side): Side
	return if side == "A" then "B" else "A"
end

-- Living units of a side, in slot order.
function Query.living(state: BattleState, side: Side): { Unit }
	local out: { Unit } = {}
	for _, id in state.sides[side] do
		local unit = state.units[id]
		if unit.alive then
			table.insert(out, unit)
		end
	end
	return out
end

function Query.allies(state: BattleState, unit: Unit): { Unit }
	return Query.living(state, unit.side)
end

function Query.enemies(state: BattleState, unit: Unit): { Unit }
	return Query.living(state, Query.other(unit.side))
end

-- Lowest HP % living ally (ties: lowest slot). `excludeId` skips one unit.
function Query.lowestHpAlly(state: BattleState, unit: Unit, excludeId: string?): Unit?
	local best: Unit? = nil
	local bestFrac = math.huge
	for _, ally in Query.allies(state, unit) do
		if ally.id ~= excludeId then
			local frac = ally.hp / ally.maxHp
			if frac < bestFrac then
				best, bestFrac = ally, frac
			end
		end
	end
	return best
end

-- Enemies that must be targeted because they Taunt; empty if none.
function Query.taunters(state: BattleState, side: Side): { Unit }
	local out: { Unit } = {}
	for _, unit in Query.living(state, side) do
		if unit.statuses.TAUNT then
			table.insert(out, unit)
		end
	end
	return out
end

local BEATS: { [Types.Element]: Types.Element } = {
	FIRE = "WIND",
	WIND = "WATER",
	WATER = "FIRE",
	LIGHT = "DARK",
	DARK = "LIGHT",
}

-- 1 = attacker has advantage, -1 = disadvantage (glancing), 0 = neutral.
-- Light and Dark beat each other, so neither is ever at a disadvantage.
function Query.elementRelation(attacker: Types.Element, defender: Types.Element): number
	if BEATS[attacker] == defender then
		return 1
	elseif BEATS[defender] == attacker and attacker ~= "LIGHT" and attacker ~= "DARK" then
		return -1
	end
	return 0
end

function Query.effectiveAtk(unit: Unit): number
	local mod = 1
	if unit.statuses.ATTACK_UP then
		mod += Config.ATTACK_MOD
	end
	if unit.statuses.ATTACK_DOWN then
		mod -= Config.ATTACK_MOD
	end
	return unit.stats.atk * mod
end

function Query.effectiveDef(unit: Unit): number
	local mod = 1
	if unit.statuses.DEFENSE_UP then
		mod += Config.DEFENSE_MOD
	end
	if unit.statuses.DEFENSE_DOWN then
		mod -= Config.DEFENSE_MOD
	end
	return unit.stats.def * mod
end

function Query.isImmuneToCombo(unit: Unit, comboState: Types.ComboState): boolean
	local passive = unit.passive
	if passive and passive.immuneComboStates then
		return table.find(passive.immuneComboStates, comboState) ~= nil
	end
	return false
end

return Query
