--!strict
-- What a pet does in battle: a bonus to its team's stats, and one act as the
-- battle starts, after the passives and the second side's shield.

local Effects = require("./Effects")
local Log = require("./Log")
local Query = require("./Query")
local Types = require("./Types")

type BattleState = Types.BattleState
type Unit = Types.Unit
type Side = Types.Side
type PetSnapshot = Types.PetSnapshot

local Pets = {}

function Pets.boost(stats: Types.Stats, pet: PetSnapshot): Types.Stats
	local team = pet.team
	return {
		hp = math.floor(stats.hp * (1 + (team.hp or 0))),
		atk = math.floor(stats.atk * (1 + (team.atk or 0))),
		def = math.floor(stats.def * (1 + (team.def or 0))),
		critRate = stats.critRate + (team.critRate or 0),
		critDmg = stats.critDmg,
		spd = stats.spd,
	}
end

-- "petA" or "petB", with the team's average ATK.
local function asCaster(state: BattleState, side: Side, pet: PetSnapshot): Unit
	local team = Query.living(state, side)
	local atk = 0
	for _, unit in team do
		atk += unit.stats.atk / #team
	end
	return Query.standIn("pet" .. side, side, pet.name, pet.element, atk)
end

local function targets(state: BattleState, side: Side, on: Types.PetTarget): { Unit }
	local ours = on == "ALLIES" or on == "FRONT_ALLIES"
	local units = Query.living(state, if ours then side else Query.other(side))
	if on == "ALLIES" or on == "ENEMIES" then
		return units
	end
	local front = {}
	for _, unit in units do
		if not Query.isBackRow(unit) then
			table.insert(front, unit)
		end
	end
	return if on == "FRONT_ENEMY" then { front[1] } else front
end

function Pets.act(state: BattleState, side: Side, pet: PetSnapshot)
	local start = pet.start
	Log.emit(state, "PET_TRIGGERED", { side = side, petId = pet.id, name = start.name })
	local caster = asCaster(state, side, pet)
	local ctx = Effects.newContext()
	ctx.hitBy = nil
	ctx.isPassive = true
	ctx.skipCombo = true
	-- Or a small pet would ruin a fight that begins with sleeping enemies.
	ctx.gentle = true
	for _, target in targets(state, side, start.on) do
		Effects.executeMove(state, caster, {
			id = pet.id,
			name = start.name,
			slot = "ATTACK",
			target = "SELF", -- hits only `target`
			hits = 1,
			effects = start.effects,
		}, target, ctx)
	end
end

return Pets
