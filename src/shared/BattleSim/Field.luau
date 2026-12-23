--!strict
-- The battlefield's own rule (Types.FieldDef). It is on nobody's side: stats are
-- changed as the battle starts, pulses run as a round starts, and the limits are
-- read where they matter (Chains, Effects, Targeting).

local Effects = require("./Effects")
local Log = require("./Log")
local Query = require("./Query")
local Rng = require("./Rng")
local Types = require("./Types")

type BattleState = Types.BattleState
type Unit = Types.Unit
type Side = Types.Side

local Field = {}

-- `stats` with the field's shares added for a unit of this side and element.
function Field.stats(field: Types.FieldDef, stats: Types.Stats, side: Side, element: Types.Element): Types.Stats
	local out = table.clone(stats)
	for _, rule in field.stats or {} do
		if (rule.side or side) == side and (rule.element or element) == element then
			out.hp = math.floor(out.hp * (1 + (rule.hp or 0)))
			out.atk = math.floor(out.atk * (1 + (rule.atk or 0)))
			out.def = math.floor(out.def * (1 + (rule.def or 0)))
			out.critRate += rule.critRate or 0
		end
	end
	return out
end

local function pick(state: BattleState, on: Types.PulseTarget): { Unit }
	local a, b = Query.living(state, "A"), Query.living(state, "B")
	if on == "A" then
		return a
	elseif on == "B" then
		return b
	end
	local all = table.clone(a)
	table.move(b, 1, #b, #all + 1, all)
	if on == "ALL" then
		return all
	elseif on == "FRONT" or on == "BACK" then
		local out = {}
		for _, unit in all do
			if Query.isBackRow(unit) == (on == "BACK") then
				table.insert(out, unit)
			end
		end
		return out
	end
	local out = {}
	for _, units in if on == "RANDOM" or on == "LOWEST" then { all } else { a, b } do
		local one = if on == "RANDOM" or on == "RANDOM_EACH"
			then units[Rng.int(state.rng, 1, #units)]
			else Query.lowestHp(units)
		if one then
			table.insert(out, one)
		end
	end
	return out
end

local function isDue(pulse: any, round: number): boolean
	local every = pulse.every or 1
	local from = pulse.from or every
	return round >= from and (round - from) % every == 0
end

-- Runs the pulses of the round that has just started.
function Field.startRound(state: BattleState)
	local field = state.options.field
	for _, pulse in if field then field.pulses or {} else {} do
		local over = #Query.living(state, "A") == 0 or #Query.living(state, "B") == 0
		if over or not isDue(pulse, state.round) then
			continue
		end
		local targets = pick(state, pulse.on)
		if #targets == 0 then
			continue
		end
		local name = pulse.name or (field :: Types.FieldDef).name
		local ids, atk = {}, 0
		for i, unit in targets do
			ids[i] = unit.id
		end
		local standing = pick(state, "ALL")
		for _, unit in standing do
			atk += unit.stats.atk / #standing
		end
		Log.emit(state, "FIELD_TRIGGERED", { field = (field :: Types.FieldDef).id, name = name, targets = ids })
		-- Everything lands on the targets, also what a unit would do to itself (ULT_CHARGE).
		local effects: { Types.Effect } = {}
		for i, effect in pulse.effects do
			effects[i] = table.clone(effect)
			effects[i].scope = "TARGETS"
		end
		for _, target in targets do
			-- An opponent to whoever it lands on, and of their own element, so nobody has an edge.
			local caster = Query.standIn("field", Query.other(target.side), name, target.element, atk)
			Effects.runEffects(state, caster, "field", name, effects, target)
		end
	end
end

return Field
