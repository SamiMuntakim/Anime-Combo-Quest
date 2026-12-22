--!strict
-- Story enemies. Simpler than playable units: an Attack, a Skill for elites, a
-- Chase for a few of those, and no Ult or Passive. Stats are for level 1 and grow
-- like everyone else's; with only one move to use, a mob carries more ATK than a
-- unit does. Check them with `lune run tools/stage_check`. Art comes from
-- tools/sprites/import_mobs.py.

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
	kit: { ATTACK: string, SKILL: string?, CHASE: string? },
}

-- Builds one crew. A move is named after the mob and its slot.
local function crew(prefix: string, faction: string)
	return function(
		key: string,
		name: string,
		title: string,
		element: Types.Element,
		hp: number,
		atk: number,
		def: number,
		extra: { "SKILL" | "CHASE" }? -- for elites
	): MobDef
		local id = `{prefix}_{key}`
		local kit: any = { ATTACK = id .. "_attack" }
		for _, slot in extra or {} do
			kit[slot] = `{id}_{string.lower(slot)}`
		end
		return {
			id = id,
			name = name,
			title = title,
			faction = faction,
			tier = if extra then "ELITE" else "NORMAL",
			element = element,
			stats = { hp = hp, atk = atk, def = def, crit = 0.05 },
			kit = kit,
		}
	end
end

local pirate = crew("redwake", "Redwake Pirates")
local ninja = crew("duskveil", "Duskveil Squad")

local list: { MobDef } = {
	pirate("deckhand", "Kip", "Clubhand", "WATER", 580, 320, 50),
	pirate("corsair", "Vale", "Duelist", "WIND", 620, 370, 50),
	pirate("viper", "Nettle", "Assassin", "DARK", 560, 400, 40),
	pirate("marksman", "Penny", "Gunner", "FIRE", 560, 380, 40),
	pirate("tempest", "Mistral", "Storm Witch", "WIND", 580, 370, 45),
	pirate("surgeon", "Doc Brine", "Healer", "LIGHT", 600, 240, 60),
	pirate("brute", "Knuckles", "Bruiser", "FIRE", 780, 400, 60),
	pirate("guard", "Dredge", "Tank", "WATER", 900, 310, 110),
	pirate("headsman", "Cinder", "Elite Executioner", "FIRE", 1100, 370, 80, { "SKILL" }),
	pirate("captain", "Captain Rosa", "Elite Leader", "DARK", 1250, 370, 90, { "SKILL" }),

	ninja("trainee", "Pip", "Masked Trainee", "WIND", 580, 340, 50),
	ninja("smoke", "Haze", "Smoke Scout", "DARK", 540, 370, 40),
	ninja("twin", "Echo", "Paper Twin", "FIRE", 580, 380, 45),
	ninja("sealer", "Inka", "Ink Sealer", "LIGHT", 560, 360, 45),
	ninja("medic", "Salve", "Field Medic", "WATER", 620, 240, 60),
	ninja("thorn", "Bramble", "Counter Blade", "WIND", 660, 340, 70),
	ninja("boulder", "Boulder", "Gatekeeper", "WATER", 900, 360, 100),
	ninja("cleaver", "Old Cleaver", "Elite Swordsman", "WATER", 1150, 370, 80, { "SKILL", "CHASE" }),
	ninja("umbra", "Lord Umbra", "Elite Master", "DARK", 1250, 370, 90, { "SKILL", "CHASE" }),
}

local byId: { [string]: MobDef } = {}
local order: { string } = {}
for _, mob in list do
	assert(byId[mob.id] == nil, `duplicate mob id {mob.id}`)
	byId[mob.id] = mob
	table.insert(order, mob.id)
end

return table.freeze({ byId = table.freeze(byId), order = table.freeze(order) })
