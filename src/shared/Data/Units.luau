--!strict
-- Unit definitions. The four Rares are the free starter team (PRD D-03); Flame
-- Fist stays an engine-test unit. Yellow Flash, Lightning Avenger, Orange Fox
-- Ninja and the Cherry Blossom Medic chase in a full loop: HF → KD → KB → LF → HF.

local StatGrades = require("./StatGrades")
local Types = require("../BattleSim/Types")

export type Rarity = "RARE" | "EPIC" | "LEGENDARY" | "MYTHIC"
export type Role = "TANK" | "SUPPORT" | "HEALER" | "DPS"

-- Another shape the unit takes in battle, through a TRANSFORM effect. Moves it leaves
-- out stay the same. `id` is also its sprite folder.
export type FormDef = { id: string, name: string, kit: { [Types.KitSlot]: string } }

export type UnitDef = {
	id: string,
	name: string,
	rarity: Rarity,
	element: Types.Element,
	role: Role,
	grades: StatGrades.GradeProfile,
	budgetException: string?, -- reason, if grades are ±1 off the 12-point budget
	kit: { ATTACK: string, SKILL: string, ULT: string, CHASE: string },
	passive: string,
	form: FormDef?,
	isFixture: boolean?, -- test unit: only in Studio, never shown to players
	visualManifestId: string,
}

local function kit(prefix: string)
	return {
		ATTACK = prefix .. "_attack",
		SKILL = prefix .. "_skill",
		ULT = prefix .. "_ult",
		CHASE = prefix .. "_chase",
	}
end

local list: { UnitDef } = {
	{
		id = "gale_ronin",
		name = "Gale Ronin",
		rarity = "RARE",
		element = "WIND",
		role = "DPS",
		grades = { hp = "C", atk = "A", def = "C", crit = "A" },
		kit = kit("gale_ronin"),
		passive = "gale_ronin_passive",
		visualManifestId = "gale_ronin",
	},
	{
		id = "flame_fist",
		name = "Flame Fist",
		rarity = "EPIC",
		element = "FIRE",
		role = "DPS",
		grades = { hp = "B", atk = "A", def = "C", crit = "B" },
		kit = kit("flame_fist"),
		passive = "flame_fist_passive",
		isFixture = true,
		visualManifestId = "placeholder_agile",
	},
	{
		id = "iron_monk",
		name = "Iron Monk",
		rarity = "RARE",
		element = "WATER",
		role = "TANK",
		grades = { hp = "A", atk = "C", def = "S", crit = "D" },
		kit = kit("iron_monk"),
		passive = "iron_monk_passive",
		visualManifestId = "iron_monk",
	},
	{
		id = "venom_shade",
		name = "Venom Shade",
		rarity = "RARE",
		element = "DARK",
		role = "SUPPORT",
		grades = { hp = "B", atk = "B", def = "B", crit = "B" },
		kit = kit("venom_shade"),
		passive = "venom_shade_passive",
		visualManifestId = "venom_shade",
	},
	{
		id = "lotus_sage",
		name = "Lotus Sage",
		rarity = "RARE",
		element = "FIRE",
		role = "HEALER",
		grades = { hp = "A", atk = "A", def = "B", crit = "D" },
		kit = kit("lotus_sage"),
		passive = "lotus_sage_passive",
		visualManifestId = "lotus_sage",
	},
	{
		id = "yellow_flash",
		name = "Yellow Flash",
		rarity = "LEGENDARY",
		element = "LIGHT",
		role = "DPS",
		grades = { hp = "C", atk = "A", def = "C", crit = "A" },
		kit = kit("yellow_flash"),
		passive = "yellow_flash_passive",
		visualManifestId = "yellow_flash",
	},
	{
		id = "lightning_avenger",
		name = "Lightning Avenger",
		rarity = "LEGENDARY",
		element = "DARK",
		role = "DPS",
		grades = { hp = "C", atk = "A", def = "D", crit = "S" },
		kit = kit("lightning_avenger"),
		passive = "lightning_avenger_passive",
		visualManifestId = "lightning_avenger",
	},
	{
		id = "orange_fox_ninja",
		name = "Orange Fox Ninja",
		rarity = "EPIC",
		element = "WIND",
		role = "DPS",
		grades = { hp = "S", atk = "B", def = "C", crit = "C" },
		kit = kit("orange_fox_ninja"),
		passive = "orange_fox_ninja_passive",
		visualManifestId = "orange_fox_ninja",
	},
	{
		id = "crimson_crow",
		name = "Crimson Crow",
		rarity = "EPIC",
		element = "DARK",
		role = "SUPPORT",
		grades = { hp = "B", atk = "A", def = "C", crit = "B" },
		kit = kit("crimson_crow"),
		passive = "crimson_crow_passive",
		visualManifestId = "crimson_crow",
	},
	{
		id = "limitless_frost",
		name = "Limitless Frost",
		rarity = "MYTHIC",
		element = "LIGHT",
		role = "DPS",
		grades = { hp = "B", atk = "A", def = "B", crit = "C" },
		kit = kit("limitless_frost"),
		passive = "limitless_frost_passive",
		visualManifestId = "limitless_frost",
	},
	{
		id = "shrine_tyrant",
		name = "Shrine Tyrant",
		rarity = "LEGENDARY",
		element = "FIRE",
		role = "DPS",
		grades = { hp = "B", atk = "S", def = "C", crit = "C" },
		kit = kit("shrine_tyrant"),
		passive = "shrine_tyrant_passive",
		visualManifestId = "shrine_tyrant",
	},
	{
		id = "tidebreaker",
		name = "Tidebreaker",
		rarity = "EPIC",
		element = "WATER",
		role = "DPS",
		grades = { hp = "A", atk = "B", def = "B", crit = "C" },
		kit = kit("tidebreaker"),
		passive = "tidebreaker_passive",
		visualManifestId = "tidebreaker",
	},
	{
		id = "jade_empress",
		name = "Jade Empress",
		rarity = "LEGENDARY",
		element = "WIND",
		role = "HEALER",
		grades = { hp = "A", atk = "C", def = "A", crit = "C" },
		kit = kit("jade_empress"),
		passive = "jade_empress_passive",
		visualManifestId = "jade_empress",
	},
	{
		id = "cherry_blossom_medic",
		name = "Cherry Blossom Medic",
		rarity = "EPIC",
		element = "LIGHT",
		role = "HEALER",
		grades = { hp = "A", atk = "B", def = "A", crit = "D" },
		kit = kit("cherry_blossom_medic"),
		passive = "cherry_blossom_medic_passive",
		visualManifestId = "cherry_blossom_medic",
	},
	{
		id = "black_wolf",
		name = "Black Wolf",
		rarity = "MYTHIC",
		element = "FIRE",
		role = "DPS",
		grades = { hp = "A", atk = "A", def = "C", crit = "C" },
		kit = kit("black_wolf"),
		passive = "black_wolf_passive",
		form = { id = "awakened_wolf", name = "Awakened Wolf", kit = { ATTACK = "awakened_wolf_attack" } },
		visualManifestId = "black_wolf",
	},
}

local Units: { [string]: UnitDef } = {}
local order: { string } = {}
local roster: { string } = {}
for _, unit in list do
	assert(Units[unit.id] == nil, `duplicate unit id {unit.id}`)
	Units[unit.id] = unit
	table.insert(order, unit.id)
	if not unit.isFixture then
		table.insert(roster, unit.id)
	end
end

return table.freeze({
	byId = table.freeze(Units),
	order = table.freeze(order), -- every unit, fixtures included
	roster = table.freeze(roster), -- playable units only
})
