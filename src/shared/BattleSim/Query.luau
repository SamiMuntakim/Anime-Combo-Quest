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

-- Lowest HP % of these units (ties: the first).
function Query.lowestHp(units: { Unit }): Unit?
	local best: Unit? = nil
	for _, unit in units do
		if not best or unit.hp / unit.maxHp < best.hp / best.maxHp then
			best = unit
		end
	end
	return best
end

-- Loses its turns, and can't chase or strike back until then. (Charm only costs the action.)
function Query.isHelpless(unit: Unit): boolean
	local statuses = unit.statuses
	return statuses.STUN ~= nil or statuses.FREEZE ~= nil or statuses.SLEEP ~= nil
end

-- The ally that keeps this unit from harm (`immuneWhile`), if one stands.
function Query.protector(state: BattleState, unit: Unit): Unit?
	local rule = if unit.passive then unit.passive.immuneWhile else nil
	if not rule then
		return nil
	end
	for _, ally in Query.allies(state, unit) do
		if ally ~= unit and (rule.ally == nil or ally.defId == rule.ally) then
			return ally
		end
	end
	return nil
end

-- A caster that isn't one of the fighters (a pet, the battlefield), so the usual effects
-- work. It is never in `state.units`: its id only shows up as the source of what it did.
function Query.standIn(id: string, side: Side, name: string, element: Types.Element, atk: number): Unit
	return {
		id = id,
		side = side,
		slot = 0,
		defId = id,
		name = name,
		element = element,
		stats = { hp = 1, atk = atk, def = 0, critRate = 0, critDmg = 1 },
		maxHp = 1,
		hp = 1,
		alive = true,
		kit = {},
		ownKit = {},
		cooldowns = {},
		statuses = {},
		chased = false,
		chases = 0,
		bar = 0,
		phase = 0,
		turnsActed = 0,
	}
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

local MODIFIERS: { [Types.StatusId]: number } = {
	ATTACK_UP = Config.ATTACK_MOD,
	ATTACK_DOWN = Config.ATTACK_MOD,
	DEFENSE_UP = Config.DEFENSE_MOD,
	DEFENSE_DOWN = Config.DEFENSE_MOD,
	MARK = Config.MARK_BONUS,
	FREEZE = Config.SHATTER_BONUS,
	SPEED_UP = Config.SPEED_MOD,
	SPEED_DOWN = Config.SPEED_MOD,
}

-- Strength of an Attack / Defense Up or Down, Speed Up, Mark or Freeze with this `value`; nil for other statuses.
function Query.modifier(id: Types.StatusId, value: number): number?
	local usual = MODIFIERS[id]
	return if usual and value > 0 then value else usual
end

function Query.modifierOn(unit: Unit, id: Types.StatusId): number
	local status = unit.statuses[id]
	return if status then Query.modifier(id, status.value) or 0 else 0
end

function Query.effectiveAtk(unit: Unit): number
	return unit.stats.atk * (1 + Query.modifierOn(unit, "ATTACK_UP") - Query.modifierOn(unit, "ATTACK_DOWN"))
end

function Query.effectiveDef(unit: Unit): number
	return unit.stats.def * (1 + Query.modifierOn(unit, "DEFENSE_UP") - Query.modifierOn(unit, "DEFENSE_DOWN"))
end

function Query.effectiveSpd(unit: Unit): number
	return (unit.stats.spd or Config.BASE_SPEED)
		* (1 + Query.modifierOn(unit, "SPEED_UP") - Query.modifierOn(unit, "SPEED_DOWN"))
end

function Query.isBackRow(unit: Unit): boolean
	return unit.slot % 2 == 0
end

function Query.isImmuneToCombo(state: BattleState, unit: Unit, comboState: Types.ComboState): boolean
	if Query.protector(state, unit) then
		return true
	end
	local passive = unit.passive
	if passive and passive.immuneComboStates then
		return table.find(passive.immuneComboStates, comboState) ~= nil
	end
	return false
end

return Query
