--!strict
-- Unit definitions. The five below are the original example units from
-- GAME_DESIGN.md §5.10 (engine test roster). Launch parody units come next.

local StatGrades = require("./StatGrades")
local Types = require("../BattleSim/Types")

export type Rarity = "RARE" | "EPIC" | "LEGENDARY" | "MYTHIC"
export type Role = "TANK" | "SUPPORT" | "HEALER" | "DPS"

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
		visualManifestId = "placeholder_agile",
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
		visualManifestId = "placeholder_heavy",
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
		visualManifestId = "placeholder_agile",
	},
	{
		id = "lotus_sage",
		name = "Lotus Sage",
		rarity = "EPIC",
		element = "LIGHT",
		role = "HEALER",
		grades = { hp = "A", atk = "A", def = "B", crit = "D" },
		kit = kit("lotus_sage"),
		passive = "lotus_sage_passive",
		visualManifestId = "placeholder_caster",
	},
}

local Units: { [string]: UnitDef } = {}
local order: { string } = {}
for _, unit in list do
	assert(Units[unit.id] == nil, `duplicate unit id {unit.id}`)
	Units[unit.id] = unit
	table.insert(order, unit.id)
end

return table.freeze({
	byId = table.freeze(Units),
	order = table.freeze(order), -- stable roster order for tools and UI
})
