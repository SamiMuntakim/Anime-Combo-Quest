--!strict
-- Story enemies. Simpler than playable units: an Attack, a Skill for elites, and
-- no Ult, Chase or Passive. Stats are for level 1 and grow like everyone else's;
-- check them with `lune run tools/stage_check`. Kits come from the crews' guides
-- in assets/mobs/, art from tools/sprites/import_mobs.py.

local Types = require("../BattleSim/Types")

export type Tier = "NORMAL" | "ELITE"

export type MobDef = {
	id: string,
	name: string,
	title: string, -- what they do in the crew
	faction: string,
	tier: Tier,
	element: Types.Element,
	stats: { hp: number, atk: number, def: number, crit: number },
	kit: { ATTACK: string, SKILL: string? },
}

local function pirate(
	key: string,
	name: string,
	title: string,
	element: Types.Element,
	hp: number,
	atk: number,
	def: number,
	tier: Tier?
): MobDef
	local id = "redwake_" .. key
	return {
		id = id,
		name = name,
		title = title,
		faction = "Redwake Pirates",
		tier = tier or "NORMAL",
		element = element,
		stats = { hp = hp, atk = atk, def = def, crit = 0.05 },
		kit = { ATTACK = id .. "_attack", SKILL = if tier == "ELITE" then id .. "_skill" else nil },
	}
end

local list: { MobDef } = {
	pirate("deckhand", "Kip", "Clubhand", "WATER", 480, 100, 50),
	pirate("corsair", "Vale", "Duelist", "WIND", 520, 125, 50),
	pirate("viper", "Nettle", "Assassin", "DARK", 460, 125, 40),
	pirate("marksman", "Penny", "Gunner", "FIRE", 460, 130, 40),
	pirate("tempest", "Mistral", "Storm Witch", "WIND", 480, 125, 45),
	pirate("surgeon", "Doc Brine", "Healer", "LIGHT", 500, 90, 60),
	pirate("brute", "Knuckles", "Bruiser", "FIRE", 660, 130, 60),
	pirate("guard", "Dredge", "Tank", "WATER", 780, 110, 110),
	pirate("headsman", "Cinder", "Elite Executioner", "FIRE", 1250, 165, 80, "ELITE"),
	pirate("captain", "Captain Rosa", "Elite Leader", "DARK", 1500, 165, 90, "ELITE"),
}

local byId: { [string]: MobDef } = {}
local order: { string } = {}
for _, mob in list do
	assert(byId[mob.id] == nil, `duplicate mob id {mob.id}`)
	byId[mob.id] = mob
	table.insert(order, mob.id)
end

return table.freeze({ byId = table.freeze(byId), order = table.freeze(order) })
