--!strict
-- Builds BattleSim UnitSnapshots from content data. The server uses this with a
-- player's profile (level now; gear/awakening later); tests and tools use it
-- directly. BattleSim itself never reads Data/.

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
	local def = Units.byId[unitId]
	assert(def, `unknown unit {unitId}`)
	local v = StatGrades.VALUES
	local rarity = StatGrades.RARITY_MULT[def.rarity]
	local growth = 1 + StatGrades.GROWTH_PER_LEVEL * ((level or 1) - 1)
	return {
		hp = math.floor(v[def.grades.hp].hp * rarity * growth),
		atk = math.floor(v[def.grades.atk].atk * rarity * growth),
		def = math.floor(v[def.grades.def].def * rarity * growth),
		critRate = v[def.grades.crit].crit,
		critDmg = StatGrades.CRIT_DMG,
	}
end

function Snapshot.unit(unitId: string, opts: UnitOptions?): Types.UnitSnapshot
	local def = Units.byId[unitId]
	assert(def, `unknown unit {unitId}`)
	local function move(id: string): Types.MoveDef
		local m = Moves[id]
		assert(m, `unit {unitId} references unknown move {id}`)
		return m
	end
	return {
		defId = def.id,
		name = def.name,
		element = def.element,
		stats = Snapshot.stats(unitId, if opts then opts.level else nil),
		kit = {
			ATTACK = move(def.kit.ATTACK),
			SKILL = move(def.kit.SKILL),
			ULT = move(def.kit.ULT),
			CHASE = move(def.kit.CHASE),
		},
		passive = Passives[def.passive],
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
