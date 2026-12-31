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
	budgetException: string?, -- reason, if grades are ±1 off the 15-point budget
	kit: { ATTACK: string, SKILL: string, ULT: string, CHASE: string },
	passive: string,
	form: FormDef?,
	isFixture: boolean?, -- test unit: only in test fixtures, never shown to players
	-- Finished in the game but not drawn yet. Players never see it anywhere; tests preview
	-- it in borrowed art. To release it, replace this line with `joined = <the next number>`.
	upcoming: boolean?,
	-- For a unit in borrowed enemy art, which counts as Rare: what it will be with its own.
	-- Its stats are already those, so the fights tuned with it don't change.
	plannedRarity: Rarity?,
	joined: number?, -- place in the roster of a unit that used to be upcoming: 1, 2, 3...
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
		grades = { hp = "C", atk = "A", def = "C", crit = "B", spd = "A" },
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
		grades = { hp = "B", atk = "A", def = "C", crit = "B", spd = "B" },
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
		grades = { hp = "S", atk = "B", def = "S", crit = "D", spd = "D" },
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
		grades = { hp = "B", atk = "B", def = "B", crit = "B", spd = "B" },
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
		grades = { hp = "A", atk = "A", def = "B", crit = "D", spd = "B" },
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
		grades = { hp = "C", atk = "A", def = "D", crit = "B", spd = "S" },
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
		grades = { hp = "C", atk = "A", def = "D", crit = "A", spd = "A" },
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
		grades = { hp = "A", atk = "A", def = "C", crit = "C", spd = "B" },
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
		grades = { hp = "B", atk = "A", def = "C", crit = "C", spd = "A" },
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
		grades = { hp = "B", atk = "A", def = "B", crit = "C", spd = "B" },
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
		grades = { hp = "A", atk = "S", def = "C", crit = "C", spd = "C" },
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
		grades = { hp = "A", atk = "A", def = "B", crit = "C", spd = "C" },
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
		grades = { hp = "A", atk = "C", def = "A", crit = "C", spd = "B" },
		kit = kit("jade_empress"),
		passive = "jade_empress_passive",
		visualManifestId = "jade_empress",
	},
	{
		id = "cherry_blossom_medic",
		name = "Cherry Blossom Medic",
		rarity = "RARE", -- until it has its own art
		plannedRarity = "EPIC",
		element = "LIGHT",
		role = "HEALER",
		grades = { hp = "A", atk = "B", def = "A", crit = "D", spd = "B" },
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
		grades = { hp = "A", atk = "A", def = "C", crit = "B", spd = "C" },
		kit = kit("black_wolf"),
		passive = "black_wolf_passive",
		form = { id = "awakened_wolf", name = "Awakened Wolf", kit = { ATTACK = "awakened_wolf_attack" } },
		visualManifestId = "black_wolf",
	},
	{
		id = "light_hawk",
		name = "Light Hawk",
		rarity = "MYTHIC",
		element = "LIGHT",
		role = "DPS",
		grades = { hp = "B", atk = "S", def = "D", crit = "C", spd = "A" },
		kit = kit("light_hawk"),
		passive = "light_hawk_passive",
		form = { id = "awakened_hawk", name = "Awakened Hawk", kit = { ATTACK = "awakened_hawk_attack" } },
		visualManifestId = "light_hawk",
	},
	{
		id = "tide_surgeon",
		name = "Tide Surgeon",
		rarity = "LEGENDARY",
		element = "WATER",
		role = "HEALER",
		grades = { hp = "A", atk = "A", def = "B", crit = "D", spd = "B" },
		kit = kit("tide_surgeon"),
		passive = "tide_surgeon_passive",
		visualManifestId = "tide_surgeon",
	},
	{
		id = "oath_keeper",
		name = "Oath Keeper",
		rarity = "MYTHIC",
		element = "DARK",
		role = "DPS",
		grades = { hp = "A", atk = "A", def = "B", crit = "C", spd = "C" },
		kit = kit("oath_keeper"),
		passive = "oath_keeper_passive",
		form = {
			id = "oathbound_keeper",
			name = "Oathbound",
			kit = { ATTACK = "oathbound_keeper_attack", SKILL = "oathbound_keeper_skill" },
		},
		visualManifestId = "oath_keeper",
	},
	{
		id = "midnight_regent",
		name = "Midnight Regent",
		rarity = "LEGENDARY",
		element = "DARK",
		role = "SUPPORT",
		grades = { hp = "B", atk = "C", def = "A", crit = "C", spd = "A" },
		kit = kit("midnight_regent"),
		passive = "midnight_regent_passive",
		visualManifestId = "midnight_regent",
	},
	{
		id = "blazing_fist",
		name = "Blazing Fist",
		rarity = "MYTHIC",
		element = "FIRE",
		role = "DPS",
		grades = { hp = "B", atk = "A", def = "C", crit = "B", spd = "B" },
		kit = kit("blazing_fist"),
		passive = "blazing_fist_passive",
		visualManifestId = "blazing_fist",
	},
	{
		id = "venom_sage",
		name = "Venom Sage",
		rarity = "EPIC",
		element = "WATER",
		role = "SUPPORT",
		grades = { hp = "B", atk = "A", def = "B", crit = "D", spd = "A" },
		kit = kit("venom_sage"),
		passive = "venom_sage_passive",
		visualManifestId = "venom_sage",
	},
}

-- Units whose art is still being drawn. Their cards for the artist are in
-- docs/02-visuals-and-audio/upcoming-units.md. Each has `upcoming` or, once it is out, `joined`:
-- the roster lists them in the order they joined, whatever their order here. The rarity
-- here is the one they get with their art; in borrowed enemy art they count as Rare.
local later: { UnitDef } = {
	{
		id = "spiky_gold_warrior",
		name = "Spiky Gold Warrior",
		rarity = "MYTHIC",
		element = "LIGHT",
		role = "DPS",
		grades = { hp = "B", atk = "S", def = "D", crit = "C", spd = "A" },
		kit = kit("spiky_gold_warrior"),
		passive = "spiky_gold_warrior_passive",
		upcoming = true,
		visualManifestId = "spiky_gold_warrior",
	},
	{
		id = "azure_slime_king",
		name = "Azure Slime King",
		rarity = "MYTHIC",
		element = "WATER",
		role = "SUPPORT",
		grades = { hp = "A", atk = "B", def = "B", crit = "C", spd = "B" },
		kit = kit("azure_slime_king"),
		passive = "azure_slime_king_passive",
		upcoming = true,
		visualManifestId = "azure_slime_king",
	},
	{
		id = "sand_gourd_guardian",
		name = "Sand Gourd Guardian",
		rarity = "LEGENDARY",
		element = "WIND",
		role = "TANK",
		grades = { hp = "S", atk = "B", def = "A", crit = "C", spd = "D" },
		kit = kit("sand_gourd_guardian"),
		passive = "sand_gourd_guardian_passive",
		upcoming = true,
		visualManifestId = "sand_gourd_guardian",
	},
	{
		id = "shield_only_hero",
		name = "Shield Only Hero",
		rarity = "LEGENDARY",
		element = "FIRE",
		role = "TANK",
		grades = { hp = "A", atk = "B", def = "A", crit = "C", spd = "C" },
		kit = kit("shield_only_hero"),
		passive = "shield_only_hero_passive",
		upcoming = true,
		visualManifestId = "shield_only_hero",
	},
	{
		id = "drowsy_elf_mage",
		name = "Drowsy Elf Mage",
		rarity = "LEGENDARY",
		element = "WATER",
		role = "SUPPORT",
		grades = { hp = "A", atk = "A", def = "C", crit = "B", spd = "C" },
		kit = kit("drowsy_elf_mage"),
		passive = "drowsy_elf_mage_passive",
		upcoming = true,
		visualManifestId = "drowsy_elf_mage",
	},
	{
		id = "bargain_day_hero",
		name = "Bargain Day Hero",
		rarity = "LEGENDARY",
		element = "LIGHT",
		role = "DPS",
		grades = { hp = "B", atk = "S", def = "C", crit = "C", spd = "B" },
		kit = kit("bargain_day_hero"),
		passive = "bargain_day_hero_passive",
		upcoming = true,
		visualManifestId = "bargain_day_hero",
	},
	{
		id = "butterfly_physician",
		name = "Butterfly Physician",
		rarity = "EPIC",
		element = "DARK",
		role = "HEALER",
		grades = { hp = "A", atk = "A", def = "C", crit = "D", spd = "A" },
		kit = kit("butterfly_physician"),
		passive = "butterfly_physician_passive",
		upcoming = true,
		visualManifestId = "butterfly_physician",
	},
	{
		id = "copy_eye_sensei",
		name = "Copy Eye Sensei",
		rarity = "EPIC",
		element = "WIND",
		role = "SUPPORT",
		grades = { hp = "B", atk = "A", def = "C", crit = "C", spd = "A" },
		kit = kit("copy_eye_sensei"),
		passive = "copy_eye_sensei_passive",
		upcoming = true,
		visualManifestId = "copy_eye_sensei",
	},
	{
		id = "one_boom_wizard",
		name = "One Boom Wizard",
		rarity = "EPIC",
		element = "FIRE",
		role = "DPS",
		grades = { hp = "B", atk = "S", def = "C", crit = "B", spd = "C" },
		kit = kit("one_boom_wizard"),
		passive = "one_boom_wizard_passive",
		upcoming = true,
		visualManifestId = "one_boom_wizard",
	},
	{
		id = "gentle_tin_giant",
		name = "Gentle Tin Giant",
		rarity = "EPIC",
		element = "WATER",
		role = "TANK",
		grades = { hp = "S", atk = "C", def = "S", crit = "C", spd = "D" },
		kit = kit("gentle_tin_giant"),
		passive = "gentle_tin_giant_passive",
		upcoming = true,
		visualManifestId = "gentle_tin_giant",
	},
	{
		id = "bamboo_muzzle_demon",
		name = "Bamboo Muzzle Demon",
		rarity = "RARE",
		element = "DARK",
		role = "SUPPORT",
		grades = { hp = "A", atk = "B", def = "C", crit = "B", spd = "B" },
		kit = kit("bamboo_muzzle_demon"),
		passive = "bamboo_muzzle_demon_passive",
		upcoming = true,
		visualManifestId = "bamboo_muzzle_demon",
	},
	{
		id = "hairpin_healer",
		name = "Hairpin Healer",
		rarity = "RARE",
		element = "WIND",
		role = "HEALER",
		grades = { hp = "A", atk = "B", def = "A", crit = "D", spd = "B" },
		kit = kit("hairpin_healer"),
		passive = "hairpin_healer_passive",
		upcoming = true,
		visualManifestId = "hairpin_healer",
	},
}

local Units: { [string]: UnitDef } = {}
local order: { string } = {}
local roster: { string } = {}
local upcoming: { string } = {}
local function add(unit: UnitDef)
	assert(Units[unit.id] == nil, `duplicate unit id {unit.id}`)
	Units[unit.id] = unit
	table.insert(order, unit.id)
end

for _, unit in list do
	add(unit)
	if not unit.isFixture then
		table.insert(roster, unit.id)
	end
end
local joined: { UnitDef } = {}
for _, unit in later do
	if unit.upcoming then
		unit.plannedRarity, unit.rarity = unit.rarity, "RARE"
	end
	add(unit)
	if unit.upcoming then
		assert(not unit.joined, `{unit.id}: upcoming and joined at once`)
		table.insert(upcoming, unit.id)
	else
		assert(unit.joined, `{unit.id}: say when it joined`)
		table.insert(joined, unit)
	end
end
table.sort(joined, function(a: UnitDef, b: UnitDef): boolean
	return (a.joined :: number) < (b.joined :: number)
end)
for i, unit in joined do
	assert(unit.joined == i, `{unit.id}: joined should count 1, 2, 3...`)
	table.insert(roster, unit.id)
end

return table.freeze({
	byId = table.freeze(Units),
	order = table.freeze(order), -- every unit, fixtures and upcoming ones included
	roster = table.freeze(roster), -- what players can get today; use this one for anything they see
	upcoming = table.freeze(upcoming),
})
