--!strict
-- Gear items and their numbers. Every item has a slot, a quality, one main stat
-- and one secondary stat. Nothing about an item is random: the same item always
-- has the same numbers, and upgrades always work.

local Types = require("../Meta/Types")

type StatId = Types.StatId
type GearQuality = Types.GearQuality

export type GearDef = {
	id: string, -- never reuse or rename; saved in profiles
	name: string,
	slot: Types.GearSlot,
	quality: GearQuality,
	main: StatId,
}

export type QualityDef = {
	name: string,
	main: number, -- share added to the main stat at +0
	secondary: { [StatId]: number }, -- HP / ATK / DEF: a share. Crit: added as is.
	upgrade: number?, -- upgrades cost this many times as much
}

local QUALITY: { [GearQuality]: QualityDef } = {
	COMMON = {
		name = "Common",
		main = 0.05,
		secondary = { HP = 0.025, ATK = 0.025, DEF = 0.025, CRIT_RATE = 0.02, CRIT_DMG = 0.06 },
	},
	REFINED = {
		name = "Refined",
		main = 0.08,
		secondary = { HP = 0.04, ATK = 0.04, DEF = 0.04, CRIT_RATE = 0.03, CRIT_DMG = 0.09 },
	},
	MASTERWORK = {
		name = "Masterwork",
		main = 0.12,
		secondary = { HP = 0.06, ATK = 0.06, DEF = 0.06, CRIT_RATE = 0.045, CRIT_DMG = 0.135 },
	},
	ASTRAL = { -- chapter 5 and up
		name = "Astral",
		main = 0.17,
		secondary = { HP = 0.085, ATK = 0.085, DEF = 0.085, CRIT_RATE = 0.06, CRIT_DMG = 0.18 },
		upgrade = 2,
	},
}

local list: { GearDef } = {
	{ id = "weapon_common", name = "Training Blade", slot = "WEAPON", quality = "COMMON", main = "ATK" },
	{ id = "weapon_refined", name = "Storm Edge", slot = "WEAPON", quality = "REFINED", main = "ATK" },
	{ id = "weapon_masterwork", name = "Dawnbreaker", slot = "WEAPON", quality = "MASTERWORK", main = "ATK" },
	{ id = "weapon_astral", name = "Comet Fang", slot = "WEAPON", quality = "ASTRAL", main = "ATK" },
	{ id = "charm_hp_common", name = "Wooden Bead", slot = "CHARM", quality = "COMMON", main = "HP" },
	{ id = "charm_hp_refined", name = "Heart Locket", slot = "CHARM", quality = "REFINED", main = "HP" },
	{ id = "charm_hp_masterwork", name = "Phoenix Pearl", slot = "CHARM", quality = "MASTERWORK", main = "HP" },
	{ id = "charm_hp_astral", name = "Everbloom Star", slot = "CHARM", quality = "ASTRAL", main = "HP" },
	{ id = "charm_def_common", name = "River Stone", slot = "CHARM", quality = "COMMON", main = "DEF" },
	{ id = "charm_def_refined", name = "Iron Crest", slot = "CHARM", quality = "REFINED", main = "DEF" },
	{ id = "charm_def_masterwork", name = "Mountain Seal", slot = "CHARM", quality = "MASTERWORK", main = "DEF" },
	{ id = "charm_def_astral", name = "Moonstone Ward", slot = "CHARM", quality = "ASTRAL", main = "DEF" },
}

-- Worst first. Lists, filters and marks count from here.
local QUALITIES: { GearQuality } = { "COMMON", "REFINED", "MASTERWORK", "ASTRAL" }

local STATS: { StatId } = { "HP", "ATK", "DEF", "CRIT_RATE", "CRIT_DMG" }

local byId: { [string]: GearDef } = {}
local order: { string } = {}
for _, def in list do
	assert(byId[def.id] == nil, `duplicate gear id {def.id}`)
	byId[def.id] = def
	table.insert(order, def.id)
end

local Gear = {
	byId = table.freeze(byId),
	order = table.freeze(order),
	QUALITY = table.freeze(QUALITY),
	QUALITIES = table.freeze(QUALITIES),
	STATS = table.freeze(STATS),
	UPGRADE_GROWTH = 0.1, -- each + adds this share of the +0 numbers, so +10 doubles them
}

-- Stats an item may have as its secondary: anything but its main stat.
function Gear.legalSecondaries(defId: string): { StatId }
	local out = {}
	for _, stat in STATS do
		if stat ~= byId[defId].main then
			table.insert(out, stat)
		end
	end
	return out
end

-- What an item gives: shares for HP / ATK / DEF, flat amounts for crit.
function Gear.bonuses(defId: string, level: number, secondary: StatId): { [StatId]: number }
	local def = byId[defId]
	assert(def, `unknown gear {defId}`)
	local quality = QUALITY[def.quality]
	local growth = 1 + Gear.UPGRADE_GROWTH * level
	local out: { [StatId]: number } = { [def.main] = quality.main * growth }
	out[secondary] = (out[secondary] or 0) + quality.secondary[secondary] * growth
	return out
end

return table.freeze(Gear)
