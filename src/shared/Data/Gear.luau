--!strict
-- Gear items and their numbers. Every item has a slot, a quality, one main stat
-- and one secondary stat. Nothing about an item is random: the same item always
-- has the same numbers, and upgrades always work.
--
-- Set pieces have the numbers of any other item of their quality. Wearing the weapon and
-- the charm of one set gives a small bonus on top: another way to play, never needed.
-- Measure the bonuses with `lune run tools/set_matrix`.

local BattleTypes = require("../BattleSim/Types")
local Types = require("../Meta/Types")

type StatId = Types.StatId
type GearQuality = Types.GearQuality

export type GearDef = {
	id: string, -- never reuse or rename; saved in profiles
	name: string,
	slot: Types.GearSlot,
	quality: GearQuality,
	main: StatId,
	set: string?, -- the set it belongs to
}

export type SetDef = {
	id: string, -- never reuse or rename; part of gear ids
	name: string,
	text: string, -- what the player reads; the numbers are the ones in `bonus`
	bonus: BattleTypes.SetBonus,
	-- What the raid bosses' and the waves' pieces have as their second stat.
	secondary: { weapon: StatId, charm: StatId },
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

-- One set for each raid boss (Data/Raids), who carries it.
local SETS: { { def: SetDef, charm: StatId, names: { MASTERWORK: { string }, ASTRAL: { string } } } } = {
	{
		def = {
			id = "kite",
			name = "Kite String",
			text = "Chases hit 8% harder for each link of the chain.",
			bonus = { chase = 0.08 },
			secondary = { weapon = "CRIT_RATE", charm = "ATK" },
		},
		charm = "HP",
		names = { MASTERWORK = { "Kite Cutter", "Kite Spool" }, ASTRAL = { "Skykite Cutter", "Skykite Spool" } },
	},
	{
		def = {
			id = "snail",
			name = "Snail Shell",
			text = "Starts every battle with a Shield worth 10% of its HP.",
			bonus = { shield = 0.1 },
			secondary = { weapon = "HP", charm = "HP" },
		},
		charm = "DEF",
		names = { MASTERWORK = { "Snail Mallet", "Snail Shell" }, ASTRAL = { "Moonsnail Mallet", "Moonsnail Shell" } },
	},
	{
		def = {
			id = "tea",
			name = "Tea Time",
			text = "Its heals are 20% bigger.",
			bonus = { healing = 0.2 },
			secondary = { weapon = "HP", charm = "DEF" },
		},
		charm = "HP",
		names = { MASTERWORK = { "Tea Ladle", "Tea Cup" }, ASTRAL = { "Startea Ladle", "Startea Cup" } },
	},
	{
		def = {
			id = "bird",
			name = "Early Bird",
			text = "Hits 10% harder in the first 2 rounds.",
			bonus = { early = { rounds = 2, bonus = 0.1 } },
			secondary = { weapon = "CRIT_DMG", charm = "ATK" },
		},
		charm = "HP",
		names = { MASTERWORK = { "Early Beak", "Early Worm" }, ASTRAL = { "Dawn Beak", "Dawn Worm" } },
	},
	{
		def = {
			id = "snow",
			name = "Snow Day",
			text = "Hits 20% harder if the target is Marked, frozen, asleep or stunned.",
			bonus = { versus = { statuses = { "MARK", "FREEZE", "SLEEP", "STUN", "CHARM" }, bonus = 0.2 } },
			secondary = { weapon = "CRIT_RATE", charm = "DEF" },
		},
		charm = "HP",
		names = { MASTERWORK = { "Snow Shovel", "Snow Mitten" }, ASTRAL = { "Blizzard Shovel", "Blizzard Mitten" } },
	},
	{
		def = {
			id = "pepper",
			name = "Pepper Pot",
			text = "Hits 12% harder if the target has Burn or Poison.",
			bonus = { versus = { statuses = { "BURN", "POISON" }, bonus = 0.12 } },
			secondary = { weapon = "CRIT_DMG", charm = "HP" },
		},
		charm = "DEF",
		names = { MASTERWORK = { "Pepper Mill", "Pepper Pot" }, ASTRAL = { "Sunpepper Mill", "Sunpepper Pot" } },
	},
	{
		def = {
			id = "drum",
			name = "Drum Roll",
			text = "Its Ult hits, heals and shields 12% more.",
			bonus = { ult = 0.12 },
			secondary = { weapon = "CRIT_DMG", charm = "HP" },
		},
		charm = "DEF",
		names = { MASTERWORK = { "Drum Stick", "Pocket Drum" }, ASTRAL = { "Thunder Stick", "Thunder Drum" } },
	},
}

local sets: { [string]: SetDef } = {}
local setOrder: { string } = {}
for _, entry in SETS do
	local id = entry.def.id
	sets[id] = entry.def
	table.insert(setOrder, id)
	for _, quality in { "MASTERWORK", "ASTRAL" } do
		local names = (entry.names :: any)[quality]
		local suffix = string.lower(quality)
		table.insert(
			list,
			{ id = `weapon_{id}_{suffix}`, name = names[1], slot = "WEAPON", quality = quality, main = "ATK", set = id } :: any
		)
		table.insert(
			list,
			{
				id = `charm_{id}_{suffix}`,
				name = names[2],
				slot = "CHARM",
				quality = quality,
				main = entry.charm,
				set = id,
			} :: any
		)
	end
end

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
	sets = table.freeze(sets),
	setOrder = table.freeze(setOrder),
	UPGRADE_GROWTH = 0.1, -- each + adds this share of the +0 numbers, so +10 doubles them
}

-- The id of one piece: setPiece("kite", "weapon", "masterwork").
function Gear.setPiece(setId: string, slot: string, quality: string): string
	local id = `{slot}_{setId}_{quality}`
	assert(byId[id], `no gear {id}`)
	return id
end

-- The set that these two items make, or nil. Their qualities may differ.
function Gear.setOf(defId: string?, otherId: string?): SetDef?
	local a, b = byId[defId or ""], byId[otherId or ""]
	return if a and b and a.set and a.set == b.set and a.slot ~= b.slot then sets[a.set] else nil
end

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
