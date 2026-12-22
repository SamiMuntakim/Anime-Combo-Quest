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
	start: { name: string, on: "ALLIES" | "FRONT_ENEMIES" | "ENEMIES", effects: { Types.Effect } }, -- same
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

-- What it does as the battle starts. Strengths grow with the level; durations don't.
function Pets.effects(petId: string, level: number): { Types.Effect }
	local out = {}
	for i, effect in byId[petId].start.effects do
		local copy = table.clone(effect)
		copy.mult = if effect.mult then effect.mult * growth(level) else nil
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
		start = { name = def.start.name, on = def.start.on, effects = Pets.effects(petId, level) },
	}
end

return table.freeze(Pets)
