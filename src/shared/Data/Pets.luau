--!strict
-- The pets and their numbers. Each gives the whole team a small bonus and does
-- one thing as the battle starts. Nothing here is random, and no pet can be
-- bought. Tune with `lune run tools/pet_matrix`; art: tools/ui/draw_pets.py.

local Types = require("../BattleSim/Types")

export type Rarity = "RARE" | "EPIC" | "LEGENDARY" | "MYTHIC"
export type TeamStat = "hp" | "atk" | "def" | "critRate" | "healing"

export type PetDef = {
	id: string, -- never reuse or rename; saved in profiles
	name: string,
	rarity: Rarity,
	element: Types.Element,
	text: string, -- one line about its character
	team: { [TeamStat]: number }, -- at the top level
	-- Same. With `round`, not at the start of the battle but of that round.
	start: { name: string, on: Types.PetTarget, effects: { Types.Effect }, round: number? },
}

local list: { PetDef } = {
	{
		id = "dewdrop",
		name = "Dewdrop",
		rarity = "RARE",
		element = "WATER",
		text = "Wobbles when it laughs. It laughs a lot.",
		team = { hp = 0.03 },
		start = {
			name = "Bubble Wrap",
			on = "ALLIES",
			effects = { { op = "SHIELD", mult = 0.03, scale = "MAX_HP", adds = true } },
		},
	},
	{
		id = "ember_chick",
		name = "Ember Chick",
		rarity = "RARE",
		element = "FIRE",
		text = "Always warm. Never sit on it.",
		team = { atk = 0.03 },
		start = {
			name = "Pep Peep",
			on = "ALLIES",
			effects = { { op = "STATUS", status = "ATTACK_UP", amount = 0.05, duration = 2 } },
		},
	},
	{
		id = "pebble_turtle",
		name = "Pebble Turtle",
		rarity = "RARE",
		element = "WIND",
		text = "Has a tiny garden on its back and waters it every day.",
		team = { def = 0.03 },
		start = {
			name = "Shell Up",
			on = "ALLIES",
			effects = { { op = "STATUS", status = "DEFENSE_UP", amount = 0.2, duration = 2 } },
		},
	},
	{
		id = "button_mouse",
		name = "Button Mouse",
		rarity = "RARE",
		element = "LIGHT",
		text = "Collects buttons. Yours are next.",
		team = { critRate = 0.03 },
		start = { name = "Button Toss", on = "FRONT_ENEMIES", effects = { { op = "DAMAGE", mult = 0.4 } } },
	},
	{
		id = "sock_bat",
		name = "Sock Bat",
		rarity = "RARE",
		element = "DARK",
		text = "Lost one sock. Refuses to talk about it.",
		team = { atk = 0.015, healing = 0.04 },
		start = {
			name = "Cold Feet",
			on = "FRONT_ENEMIES",
			effects = { { op = "STATUS", status = "DEFENSE_DOWN", amount = 0.1, duration = 1 } },
		},
	},
	{
		id = "ticket_crab",
		name = "Ticket Crab",
		rarity = "RARE",
		element = "WATER",
		text = "Checks your ticket. Then checks it again, sideways.",
		team = { critRate = 0.02, def = 0.02 },
		start = {
			name = "Snip Snip",
			on = "FRONT_ENEMIES",
			effects = { { op = "STATUS", status = "ATTACK_DOWN", amount = 0.1, duration = 2 } },
		},
	},
	{
		id = "loaf_cat",
		name = "Loaf Cat",
		rarity = "RARE",
		element = "FIRE",
		text = "Is it bread? Is it a cat? It is asleep.",
		team = { hp = 0.02, def = 0.02 },
		start = {
			name = "Fresh From the Oven",
			on = "ALLIES",
			effects = { { op = "STATUS", status = "REGEN", amount = 0.02, duration = 3 } },
		},
	},
	{
		id = "chalk_snail",
		name = "Chalk Snail",
		rarity = "RARE",
		element = "WIND",
		text = "Draws a line wherever it goes. It is late for class.",
		team = { hp = 0.02, def = 0.03 },
		start = {
			name = "Chalk Circle",
			on = "FRONT_ENEMY",
			effects = { { op = "STATUS", status = "MARK", amount = 0.8, duration = 2 } },
		},
	},
	{
		id = "lantern_moth",
		name = "Lantern Moth",
		rarity = "EPIC",
		element = "FIRE",
		text = "Knows the way home, even in the fog.",
		team = { def = 0.03, healing = 0.08 },
		start = {
			name = "Warm Glow",
			on = "ALLIES",
			effects = { { op = "STATUS", status = "REGEN", amount = 0.03, duration = 3 } },
		},
	},
	{
		id = "paper_crane",
		name = "Paper Crane",
		rarity = "EPIC",
		element = "WIND",
		text = "Folded from a very important letter. Oops.",
		team = { def = 0.05 },
		start = {
			name = "Paper Cut",
			on = "FRONT_ENEMIES",
			effects = { { op = "STATUS", status = "ATTACK_DOWN", amount = 0.15, duration = 2 } },
		},
	},
	{
		id = "spore_cap",
		name = "Spore Cap",
		rarity = "EPIC",
		element = "DARK",
		text = "Sneezes a lot. Stand back.",
		team = { hp = 0.04 },
		start = {
			name = "Big Sneeze",
			on = "FRONT_ENEMIES",
			effects = { { op = "STATUS", status = "POISON", duration = 1 } },
		},
	},
	{
		id = "bullseye_owl",
		name = "Bullseye Owl",
		rarity = "EPIC",
		element = "WIND",
		text = "Never misses. Never blinks, either.",
		team = { atk = 0.04 },
		start = {
			name = "Bullseye",
			on = "FRONT_ENEMIES",
			effects = { { op = "STATUS", status = "MARK", amount = 0.6, duration = 2 } },
		},
	},
	{
		id = "hug_cactus",
		name = "Hug Cactus",
		rarity = "EPIC",
		element = "WIND",
		text = "Just wants a hug. Nobody knows how to say no.",
		team = { def = 0.04 },
		start = {
			name = "Free Hugs",
			on = "FRONT_ALLIES",
			effects = { { op = "STATUS", status = "COUNTERATTACK", duration = 1 } },
		},
	},
	{
		id = "cloud_sheep",
		name = "Cloud Sheep",
		rarity = "EPIC",
		element = "LIGHT",
		text = "Counts people to fall asleep.",
		team = { hp = 0.02 },
		start = {
			name = "Bedtime",
			on = "FRONT_ENEMY",
			effects = { { op = "STATUS", status = "SLEEP", chance = 0.35, duration = 1 } },
		},
	},
	{
		id = "spark_hedgehog",
		name = "Spark Hedgehog",
		rarity = "EPIC",
		element = "FIRE",
		text = "Tiny. Grumpy. Fully charged.",
		team = { critRate = 0.04 },
		start = {
			name = "Hot Needles",
			on = "FRONT_ENEMIES",
			effects = { { op = "STATUS", status = "BURN", duration = 1 } },
		},
	},
	{
		id = "umbrella_frog",
		name = "Umbrella Frog",
		rarity = "EPIC",
		element = "WATER",
		text = "Loves rain. Hates getting wet.",
		team = { hp = 0.03, healing = 0.04 },
		start = {
			name = "Rain Check",
			on = "ALLIES",
			effects = { { op = "CLEANSE", count = 1 }, { op = "SHIELD", mult = 0.03, scale = "MAX_HP", adds = true } },
		},
	},
	{
		id = "moon_rabbit",
		name = "Moon Rabbit",
		rarity = "LEGENDARY",
		element = "LIGHT",
		text = "Bakes rice cakes at midnight and shares every one.",
		team = { hp = 0.04, healing = 0.06 },
		start = {
			name = "Midnight Snack",
			on = "ALLIES",
			effects = { { op = "SHIELD", mult = 0.05, scale = "MAX_HP", adds = true } },
		},
	},
	{
		id = "ink_octopus",
		name = "Ink Octopus",
		rarity = "LEGENDARY",
		element = "DARK",
		text = "Eight arms, eight pens and one very long story.",
		team = { atk = 0.03, critRate = 0.03 },
		start = {
			name = "Ink Splash",
			on = "FRONT_ENEMIES",
			effects = { { op = "STATUS", status = "DEFENSE_DOWN", amount = 0.15, duration = 1 } },
		},
	},
	{
		id = "candle_fox",
		name = "Candle Fox",
		rarity = "LEGENDARY",
		element = "DARK",
		text = "Tells the best ghost stories and scares itself.",
		team = { atk = 0.04, critRate = 0.02 },
		start = {
			name = "Spooky Lights",
			on = "ENEMIES",
			effects = { { op = "STATUS", status = "MARK", amount = 0.4, duration = 2 } },
		},
	},
	{
		id = "drum_tanuki",
		name = "Drum Tanuki",
		rarity = "LEGENDARY",
		element = "FIRE",
		text = "Plays the drum on its own belly. Takes requests.",
		team = { hp = 0.03 },
		start = {
			name = "Drum Roll",
			on = "ALLIES",
			effects = {
				{ op = "ULT_CHARGE", count = 1, scope = "TARGETS" },
				{ op = "SKILL_CHARGE", count = 1, scope = "TARGETS" },
			},
			round = 3,
		},
	},
	{
		id = "popsicle_penguin",
		name = "Popsicle Penguin",
		rarity = "LEGENDARY",
		element = "WATER",
		text = "Blueberry flavor. Please do not lick.",
		team = { hp = 0.02, def = 0.02 },
		start = {
			name = "Brain Freeze",
			on = "FRONT_ENEMY",
			effects = { { op = "STATUS", status = "FREEZE", chance = 0.35 } },
		},
	},
	{
		id = "star_whale",
		name = "Star Whale",
		rarity = "MYTHIC",
		element = "WATER",
		text = "A whole night sky that learned to swim.",
		team = { hp = 0.05, def = 0.03 },
		start = {
			name = "Falling Stars",
			on = "ENEMIES",
			effects = { { op = "DAMAGE", mult = 0.2 } },
		},
	},
	{
		id = "comma_dragon",
		name = "Comma Dragon",
		rarity = "MYTHIC",
		element = "DARK",
		text = "It never ends a sentence, it just keeps going,",
		team = { atk = 0.03, critRate = 0.02 },
		start = {
			name = "To Be Continued",
			on = "ENEMIES",
			effects = { { op = "STATUS", status = "ATTACK_DOWN", amount = 0.08, duration = 2 } },
		},
	},
	{
		id = "sun_lion",
		name = "Sun Lion",
		rarity = "MYTHIC",
		element = "LIGHT",
		text = "Gets up first and wakes everybody. Everybody.",
		team = { hp = 0.03, atk = 0.015 },
		start = {
			name = "Good Morning!",
			on = "ALLIES",
			effects = {
				{ op = "CLEANSE", count = 2 },
				{ op = "STATUS", status = "ATTACK_UP", amount = 0.04, duration = 2 },
				{ op = "SHIELD", mult = 0.02, scale = "MAX_HP", adds = true },
			},
		},
	},
}

local MAX_LEVEL = 10
local START_SHARE = 0.5 -- of the top numbers, at level 1

local byId: { [string]: PetDef } = {}
local order: { string } = {}
for _, def in list do
	assert(byId[def.id] == nil, `duplicate pet id {def.id}`)
	byId[def.id] = def
	table.insert(order, def.id)
end

local Pets = {
	byId = table.freeze(byId),
	order = table.freeze(order), -- by rarity, then by how early they can be found
	MAX_LEVEL = MAX_LEVEL,
}

-- The share of its top numbers a pet has at a level.
local function growth(level: number): number
	return START_SHARE + (1 - START_SHARE) * (level - 1) / (MAX_LEVEL - 1)
end

function Pets.team(petId: string, level: number): { [TeamStat]: number }
	local out = {}
	for stat, amount in byId[petId].team do
		out[stat] = amount * growth(level)
	end
	return out
end

-- What it does as the battle starts. Strengths grow with the level; durations and counts
-- don't.
function Pets.effects(petId: string, level: number): { Types.Effect }
	local out = {}
	for i, effect in byId[petId].start.effects do
		local copy = table.clone(effect)
		copy.mult = if effect.mult then effect.mult * growth(level) else nil
		copy.chance = if effect.chance then effect.chance * growth(level) else nil
		copy.amount = if effect.amount then effect.amount * growth(level) else nil
		out[i] = copy
	end
	return out
end

-- The pet as BattleSim takes it.
function Pets.snapshot(petId: string, level: number): Types.PetSnapshot
	local def = byId[petId]
	return {
		id = def.id,
		name = def.name,
		level = level,
		element = def.element,
		team = Pets.team(petId, level) :: any,
		start = {
			name = def.start.name,
			on = def.start.on,
			effects = Pets.effects(petId, level),
			round = def.start.round,
		},
	}
end

return table.freeze(Pets)
