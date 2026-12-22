--!strict
-- Builds BattleSim UnitSnapshots from content data, for playable units and mobs. The server uses this with a
-- player's profile (level now; gear/awakening later); tests and tools use it
-- directly. BattleSim itself never reads Data/.

local Mobs = require("../Data/Mobs")
local Moves = require("../Data/Moves")
local Passives = require("../Data/Passives")
local StatGrades = require("../Data/StatGrades")
local Types = require("../BattleSim/Types")
local Units = require("../Data/Units")

local Snapshot = {}

export type UnitOptions = {
	level: number?,
}

function Snapshot.stats(unitId: string, level: number?): Types.Stats
	local growth = 1 + StatGrades.GROWTH_PER_LEVEL * ((level or 1) - 1)
	local mob = Mobs.byId[unitId]
	if mob then
		return {
			hp = math.floor(mob.stats.hp * growth),
			atk = math.floor(mob.stats.atk * growth),
			def = math.floor(mob.stats.def * growth),
			critRate = mob.stats.crit,
			critDmg = StatGrades.CRIT_DMG,
		}
	end
	local def = Units.byId[unitId]
	assert(def, `unknown unit {unitId}`)
	local v = StatGrades.VALUES
	local rarity = StatGrades.RARITY_MULT[def.rarity]
	return {
		hp = math.floor(v[def.grades.hp].hp * rarity * growth),
		atk = math.floor(v[def.grades.atk].atk * rarity * growth),
		def = math.floor(v[def.grades.def].def * rarity * growth),
		critRate = v[def.grades.crit].crit,
		critDmg = StatGrades.CRIT_DMG,
	}
end

local function getMove(unitId: string, id: string): Types.MoveDef
	local move = Moves[id]
	assert(move, `unit {unitId} references unknown move {id}`)
	return move
end

-- A playable unit or a mob.
function Snapshot.unit(unitId: string, opts: UnitOptions?): Types.UnitSnapshot
	local def: Units.UnitDef | Mobs.MobDef = Mobs.byId[unitId] or Units.byId[unitId]
	assert(def, `unknown unit {unitId}`)
	local kit: Types.Kit = {}
	for slot, id in def.kit :: { [Types.KitSlot]: string } do
		kit[slot] = getMove(unitId, id)
	end
	local playable = Units.byId[unitId]
	return {
		defId = def.id,
		name = def.name,
		element = def.element,
		stats = Snapshot.stats(unitId, if opts then opts.level else nil),
		kit = kit,
		passive = if playable then Passives[playable.passive] else nil,
	}
end

-- Team in formation order (index = slot = turn order).
function Snapshot.team(unitIds: { string }, opts: UnitOptions?): Types.TeamSnapshot
	local team = {}
	for i, id in unitIds do
		team[i] = Snapshot.unit(id, opts)
	end
	return team
end

return Snapshot
