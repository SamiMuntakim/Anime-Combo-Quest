--!strict
-- Gear items and their numbers. Every item has a slot, a quality, one main stat
-- and one secondary stat. The same item always has the same numbers, and upgrades
-- always work; only which unique item drops, and how good, is luck (Data/Drops).
--
-- Plain gear is only numbers, and stops at Legendary. A unique item has a home (one story
-- boss or raid boss), four qualities, and one small effect in battle that is the same in
-- all of them: a better one only has better numbers. Units decide fights, not items, so
-- no effect may be worth more than about 3% power, launch anyone, or keep anyone alive for
-- free. One of each works per team. Measure them with `lune run tools/item_matrix`.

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
	item: string?, -- the unique item it is
}

export type ItemDef = {
	id: string, -- never reuse or rename; part of gear ids
	name: string,
	slot: Types.GearSlot,
	main: StatId,
	secondary: StatId,
	text: string, -- what the player reads; the numbers are the ones in `effect`
	effect: BattleTypes.ItemEffect,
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
	RARE = {
		name = "Rare",
		main = 0.08,
		secondary = { HP = 0.04, ATK = 0.04, DEF = 0.04, CRIT_RATE = 0.03, CRIT_DMG = 0.09 },
	},
	EPIC = {
		name = "Epic",
		main = 0.12,
		secondary = { HP = 0.06, ATK = 0.06, DEF = 0.06, CRIT_RATE = 0.045, CRIT_DMG = 0.135 },
	},
	LEGENDARY = { -- plain ones from chapter 5 up
		name = "Legendary",
		main = 0.17,
		secondary = { HP = 0.085, ATK = 0.085, DEF = 0.085, CRIT_RATE = 0.06, CRIT_DMG = 0.18 },
		upgrade = 2,
	},
	MYTHIC = { -- only a lucky drop: nice to have, and no fight counts on it
		name = "Mythic",
		main = 0.2,
		secondary = { HP = 0.1, ATK = 0.1, DEF = 0.1, CRIT_RATE = 0.07, CRIT_DMG = 0.21 },
		upgrade = 2,
	},
}

-- Plain gear. Its ids have older words in them than its qualities.
local list: { GearDef } = {
	{ id = "weapon_common", name = "Training Blade", slot = "WEAPON", quality = "COMMON", main = "ATK" },
	{ id = "weapon_refined", name = "Storm Edge", slot = "WEAPON", quality = "RARE", main = "ATK" },
	{ id = "weapon_masterwork", name = "Dawnbreaker", slot = "WEAPON", quality = "EPIC", main = "ATK" },
	{ id = "weapon_astral", name = "Comet Fang", slot = "WEAPON", quality = "LEGENDARY", main = "ATK" },
	{ id = "charm_hp_common", name = "Wooden Bead", slot = "CHARM", quality = "COMMON", main = "HP" },
	{ id = "charm_hp_refined", name = "Heart Locket", slot = "CHARM", quality = "RARE", main = "HP" },
	{ id = "charm_hp_masterwork", name = "Phoenix Pearl", slot = "CHARM", quality = "EPIC", main = "HP" },
	{ id = "charm_hp_astral", name = "Everbloom Star", slot = "CHARM", quality = "LEGENDARY", main = "HP" },
	{ id = "charm_def_common", name = "River Stone", slot = "CHARM", quality = "COMMON", main = "DEF" },
	{ id = "charm_def_refined", name = "Iron Crest", slot = "CHARM", quality = "RARE", main = "DEF" },
	{ id = "charm_def_masterwork", name = "Mountain Seal", slot = "CHARM", quality = "EPIC", main = "DEF" },
	{ id = "charm_def_astral", name = "Moonstone Ward", slot = "CHARM", quality = "LEGENDARY", main = "DEF" },
}

local ITEMS: { ItemDef } = {
	-- Chapter 1, Redwake Harbor
	{
		id = "life_ring",
		name = "Life Ring",
		slot = "CHARM",
		main = "HP",
		secondary = "DEF",
		text = "The first time it drops below half HP, it gets a Shield worth 15% of its HP.",
		effect = {
			id = "life_ring",
			name = "Life Ring",
			onBelow = { share = 0.5, effects = { { op = "SHIELD", scale = "MAX_HP", mult = 0.15, scope = "SELF" } } },
		},
	},
	{
		id = "rusty_hook",
		name = "Rusty Hook",
		slot = "WEAPON",
		main = "ATK",
		secondary = "CRIT_RATE",
		text = "The first enemy it hits in a battle gets Defense Down.",
		effect = {
			id = "rusty_hook",
			name = "Rusty Hook",
			onFirstHit = { { op = "STATUS", status = "DEFENSE_DOWN", duration = 1 } },
		},
	},
	-- Chapter 2, Duskveil Village
	{
		id = "smoke_pellet",
		name = "Smoke Pellet",
		slot = "CHARM",
		main = "HP",
		secondary = "ATK",
		text = "Starts every battle with Dodge: the first enemy move misses it.",
		effect = {
			id = "smoke_pellet",
			name = "Smoke Pellet",
			onBattleStart = { { op = "STATUS", status = "DODGE", scope = "SELF" } },
		},
	},
	{
		id = "shadow_kunai",
		name = "Shadow Kunai",
		slot = "WEAPON",
		main = "ATK",
		secondary = "CRIT_RATE",
		text = "Its chases also Poison the target.",
		effect = {
			id = "shadow_kunai",
			name = "Shadow Kunai",
			onChase = { { op = "STATUS", status = "POISON" } },
		},
	},
	-- Chapter 3, Palebell Court
	{
		id = "last_bell",
		name = "Last Bell",
		slot = "CHARM",
		main = "HP",
		secondary = "DEF",
		text = "When a teammate falls, it gets Attack Up and a Shield worth 10% of its HP.",
		effect = {
			id = "last_bell",
			name = "Last Bell",
			onAllyDefeated = {
				{ op = "STATUS", status = "ATTACK_UP", scope = "SELF", duration = 2 },
				{ op = "SHIELD", scale = "MAX_HP", mult = 0.1, scope = "SELF" },
			},
		},
	},
	{
		id = "bell_blade",
		name = "Bell Blade",
		slot = "WEAPON",
		main = "ATK",
		secondary = "CRIT_DMG",
		text = "Hits 20% harder if the target is below half HP.",
		effect = { id = "bell_blade", name = "Bell Blade", lowHp = { below = 0.5, bonus = 0.2 } },
	},
	-- The raid bosses (Data/Raids)
	{
		id = "snail_shell",
		name = "Snail Shell",
		slot = "CHARM",
		main = "DEF",
		secondary = "HP",
		text = "Starts every battle with a Shield worth 10% of its HP.",
		effect = {
			id = "snail_shell",
			name = "Snail Shell",
			onBattleStart = { { op = "SHIELD", scale = "MAX_HP", mult = 0.1, scope = "SELF", adds = true } },
		},
	},
	{
		id = "tea_cup",
		name = "Bottomless Tea Cup",
		slot = "CHARM",
		main = "HP",
		secondary = "DEF",
		text = "Its heals are 20% bigger.",
		effect = { id = "tea_cup", name = "Bottomless Tea Cup", healing = 0.2 },
	},
	{
		id = "early_beak",
		name = "Early Beak",
		slot = "WEAPON",
		main = "ATK",
		secondary = "CRIT_DMG",
		text = "Hits 10% harder in the first 2 rounds.",
		effect = { id = "early_beak", name = "Early Beak", early = { rounds = 2, bonus = 0.1 } },
	},
}

-- Worst first. Lists, filters and marks count from here.
local QUALITIES: { GearQuality } = { "COMMON", "RARE", "EPIC", "LEGENDARY", "MYTHIC" }
local ITEM_QUALITIES: { GearQuality } = { "RARE", "EPIC", "LEGENDARY", "MYTHIC" }

local STATS: { StatId } = { "HP", "ATK", "DEF", "CRIT_RATE", "CRIT_DMG" }

local function itemId(item: string, quality: GearQuality): string
	return `{item}_{string.lower(quality)}`
end

local items: { [string]: ItemDef } = {}
local itemOrder: { string } = {}
for _, item in ITEMS do
	items[item.id] = item
	table.insert(itemOrder, item.id)
	for _, quality in ITEM_QUALITIES do
		table.insert(list, {
			id = itemId(item.id, quality),
			name = item.name,
			slot = item.slot,
			quality = quality,
			main = item.main,
			item = item.id,
		})
	end
end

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
	ITEM_QUALITIES = table.freeze(ITEM_QUALITIES),
	STATS = table.freeze(STATS),
	items = table.freeze(items),
	itemOrder = table.freeze(itemOrder),
	itemId = itemId, -- of a unique item in one quality: itemId("life_ring", "EPIC")
	UPGRADE_GROWTH = 0.1, -- each + adds this share of the +0 numbers, so +10 doubles them
}

-- What the item with this gear id does in battle; nil for plain gear.
function Gear.effect(defId: string): BattleTypes.ItemEffect?
	local item = byId[defId].item
	return if item then items[item].effect else nil
end

-- The second stat of an item whose reward doesn't name one.
function Gear.secondary(defId: string): StatId
	local item = byId[defId].item
	return if item then items[item].secondary else "CRIT_RATE"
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
