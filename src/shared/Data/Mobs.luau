--!strict
-- Story enemies. Simpler than playable units: an Attack, a Skill for elites, a
-- Chase for a few of those. Bosses of later worlds also have an Ult and a passive
-- (docs/01-gameplay/enemy-toolbox.md). Stats are for level 1 and grow
-- like everyone else's; with only one move to use, a mob carries more ATK than a
-- unit does. Check them with `lune run tools/stage_check`. Art comes from
-- tools/sprites/import_mobs.py.

local Crew = require("./Crew")
local MobSpeeds = require("./MobSpeeds")
local StatGrades = require("./StatGrades")
local Worlds = require("./Worlds")

export type MobDef = Crew.MobDef

local pirate = Crew("redwake", "Redwake Pirates")
local ninja = Crew("duskveil", "Duskveil Squad")

local list: { MobDef } = {
	pirate("deckhand", "Kip", "Clubhand", "WATER", 580, 320, 50),
	pirate("corsair", "Vale", "Duelist", "WIND", 620, 370, 50),
	pirate("viper", "Nettle", "Assassin", "DARK", 560, 400, 40),
	pirate("marksman", "Penny", "Gunner", "FIRE", 560, 380, 40),
	pirate("tempest", "Mistral", "Storm Witch", "WIND", 580, 370, 45),
	pirate("surgeon", "Doc Brine", "Healer", "LIGHT", 600, 240, 60),
	pirate("brute", "Thump", "Bruiser", "FIRE", 780, 400, 60),
	pirate("guard", "Dredge", "Tank", "WATER", 900, 310, 110),
	pirate("headsman", "Cinder", "Elite Axe Master", "FIRE", 1100, 370, 80, { "SKILL" }),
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
local function add(mobs: { MobDef })
	for _, mob in mobs do
		assert(byId[mob.id] == nil, `duplicate mob id {mob.id}`)
		local speed: StatGrades.Grade = MobSpeeds[mob.id] or "B"
		mob.stats.spd = StatGrades.VALUES[speed].spd
		byId[mob.id] = mob
		table.insert(order, mob.id)
	end
end
add(list)
for _, world in Worlds do
	add(world.mobs)
end
for id in MobSpeeds do
	assert(byId[id], `speed for unknown mob {id}`)
end

return table.freeze({ byId = table.freeze(byId), order = table.freeze(order) })
