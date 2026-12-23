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
	}
end

-- Stands in as the caster, so the usual effects work. It is never in
-- `state.units`: "petA" only shows up as the source of what it did.
local function asCaster(state: BattleState, side: Side, pet: PetSnapshot): Unit
	local team = Query.living(state, side)
	local atk = 0
	for _, unit in team do
		atk += unit.stats.atk / #team
	end
	return {
		id = "pet" .. side,
		side = side,
		slot = 0,
		defId = pet.id,
		name = pet.name,
		element = pet.element,
		stats = { hp = 1, atk = atk, def = 0, critRate = 0, critDmg = 1 },
		maxHp = 1,
		hp = 1,
		alive = true,
		kit = {},
		ownKit = {},
		cooldowns = {},
		statuses = {},
		chasedThisRound = false,
	}
end

function Pets.act(state: BattleState, side: Side, pet: PetSnapshot)
	local start = pet.start
	Log.emit(state, "PET_TRIGGERED", { side = side, petId = pet.id, name = start.name })
	local caster = asCaster(state, side, pet)
	local ctx = Effects.newContext()
	ctx.hitBy = nil
	ctx.isPassive = true
	ctx.skipCombo = true
	for _, target in Query.living(state, if start.on == "ALLIES" then side else Query.other(side)) do
		if start.on ~= "FRONT_ENEMIES" or not Query.isBackRow(target) then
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
end

return Pets
