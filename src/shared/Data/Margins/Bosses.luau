--!strict
-- Who waits at the end of a run of The Margins. Every one is put together from people
-- and moves the game has already, with new rules. How to add one:
-- docs/01-gameplay/margins.md; how strong it should be: `lune run tools/margin_check bosses`.

local Types = require("../../BattleSim/Types")

export type Member = {
	id: string, -- whose looks, element and stats it has: a mob
	name: string,
	hp: number, -- on top of what everyone in the run has
	atk: number,
	kit: { [string]: string }?, -- slot -> move id, instead of its own; "" takes the slot away
	passive: Types.PassiveDef?, -- instead of its own
}
export type BossDef = {
	id: string,
	name: string,
	text: string, -- what is special, before the fight
	tip: string,
	face: string?, -- for the map; nil: the player's own first hero
	tint: { number },
	like: string, -- the stage whose place and song it borrows
	members: { Member }?, -- nil: the player's own team
	mirror: { hp: number, atk: number }?, -- for that one
	field: Types.FieldDef?,
}

local function stick(
	name: string,
	below: number,
	moves: { [string]: string },
	more: { Types.Effect }?,
	holds: boolean?
): any
	local effects: { Types.Effect } =
		{ { op = "CLEANSE", count = 2 }, { op = "SHIELD", scale = "MAX_HP", mult = 0.07 } }
	for _, effect in more or {} do
		table.insert(effects, effect)
	end
	return { below = below, name = name, moves = moves, effects = effects, holds = holds }
end

local COPIES: Types.PassiveDef = {
	id = "margin_copy",
	name = "Copy, Paste",
	text = "Once, makes a new copy of a fallen friend. Beat them close together!",
	reviveAlly = { hp = 0.45 },
}

local list: { BossDef } = {
	{
		id = "rough_draft",
		name = "The Rough Draft",
		text = "Your own team, in pencil. What you can do, they can do too, except for the boons.",
		tip = "You know them best! Take out whoever starts their chains.",
		tint = { 225, 225, 230 },
		like = "s10-01",
		mirror = { hp = 1.15, atk = 0.62 },
	},
	{
		id = "collage",
		name = "The Collage",
		text = "Glued together from three other bosses. At 75%, 50% and 25% HP the next piece shows.",
		tip = "Each piece starts with a Shield. Break it with small hits and keep your Ults for the last one.",
		face = "rampart_commander",
		tint = { 255, 225, 190 },
		like = "s7-05",
		members = {
			{ id = "blank_sketch", name = "Glue", hp = 0.9, atk = 0.7 },
			{
				id = "rampart_commander",
				name = "The Collage",
				hp = 2.3,
				atk = 0.9,
				kit = { SKILL = "redwake_captain_skill", CHASE = "" },
				passive = {
					id = "margin_collage",
					name = "Stuck Together",
					text = "At 75%, 50% and 25% HP it shows another boss's Skill and gets a Shield.",
					phases = {
						stick("The Pirate Bit", 0.75, { SKILL = "duskveil_cleaver_skill" }),
						stick("The Judge Bit", 0.5, { SKILL = "palebell_judge_ring" }),
						stick("Bits Everywhere", 0.25, { SKILL = "palebell_judge_open" }, {
							{ op = "STATUS", status = "ATTACK_UP", amount = 0.2 },
						}, true),
					},
				},
			},
			{ id = "blank_sketch", name = "Tape", hp = 0.9, atk = 0.7 },
		},
	},
	{
		id = "copy_machine",
		name = "The Copy Machine",
		text = "Everybody here can bring one fallen friend back, once. The machine lets no big hit through.",
		tip = "Beat them close together, so nobody is left to make copies.",
		face = "cursebound_vending",
		tint = { 205, 235, 240 },
		like = "s5-05",
		members = {
			{ id = "duskveil_twin", name = "Copy A", hp = 0.95, atk = 0.8, passive = COPIES },
			{
				id = "cursebound_vending",
				name = "The Machine",
				hp = 1.1,
				atk = 1,
				kit = { SKILL = "duskveil_umbra_skill" },
				passive = {
					id = "margin_machine",
					name = "Paper Jam",
					text = "No hit takes over an eighth of its HP. Once, it prints a fallen friend again.",
					damageCap = 0.125,
					reviveAlly = { hp = 0.45 },
				},
			},
			{ id = "duskveil_twin", name = "Copy B", hp = 0.95, atk = 0.8, passive = COPIES },
			{ id = "duskveil_twin", name = "Copy C", hp = 0.95, atk = 0.8, passive = COPIES },
		},
	},
	{
		id = "deadline",
		name = "The Deadline",
		text = "Tick, tock! From round 5 on, time itself hurts your team more and more.",
		tip = "Don't save anything. Win before the clock gets loud.",
		face = "railway_conductor",
		tint = { 190, 170, 225 },
		like = "s4-10",
		members = {
			{ id = "railway_waiter", name = "Second Hand", hp = 1, atk = 0.8 },
			{
				id = "railway_conductor",
				name = "The Deadline",
				hp = 2,
				atk = 0.85,
				kit = { CHASE = "" },
				passive = {
					id = "margin_deadline",
					name = "Any Minute Now",
					text = "Every 2nd turn, gets a Shield. At half HP, the alarm goes off.",
					onTurns = { every = 2, effects = { { op = "SHIELD", scale = "MAX_HP", mult = 0.05 } } },
					phases = { stick("Rrrring", 0.5, { SKILL = "railway_conductor_whistle" }) },
				},
			},
			{ id = "railway_lamp", name = "Alarm Bell", hp = 0.9, atk = 0.8 },
		},
		field = {
			id = "margin_deadline",
			name = "Tick Tock",
			text = "From round 5 on, your team loses 7% HP every round. From round 8, twice that.",
			pulses = {
				{ from = 5, on = "A", name = "Tick", effects = { { op = "DAMAGE", scale = "MAX_HP", mult = 0.07 } } },
				{ from = 8, on = "A", name = "Tock", effects = { { op = "DAMAGE", scale = "MAX_HP", mult = 0.07 } } },
			},
		},
	},
	{
		id = "big_staple",
		name = "The Big Staple",
		text = "No single hit takes more than a sliver of its HP. A chain of 3 bends it.",
		tip = "Many hits! Every chase counts by itself, and Burn finds a way in.",
		face = "rampart_stomper",
		tint = { 200, 215, 225 },
		like = "s6-05",
		members = {
			{
				id = "rampart_stomper",
				name = "The Big Staple",
				hp = 1,
				atk = 1,
				kit = { SKILL = "duskveil_cleaver_skill" },
				passive = {
					id = "margin_staple",
					name = "Solid Metal",
					text = "No hit takes over 6% of its HP. A chain of 3 on it gives it Defense Down.",
					damageCap = 0.06,
					immuneStatuses = { "POISON" },
					onChained = {
						chases = 3,
						effects = {
							{ op = "STATUS", status = "DEFENSE_DOWN", scope = "SELF" },
							{ op = "STATUS", status = "ATTACK_DOWN", scope = "SELF" },
						},
					},
					phases = {
						{
							below = 0.5,
							name = "Ka-chunk",
							effects = { { op = "STATUS", status = "ATTACK_UP", amount = 0.2 } },
						},
					},
				},
			},
		},
	},
	{
		id = "double_spread",
		name = "The Double Spread",
		text = "Two bosses, one picture. Each takes half the hits for the other, and gets angry if left alone.",
		tip = "Hurt them evenly and finish both quickly, or Stun one so it can't help.",
		face = "duskveil_umbra",
		tint = { 215, 185, 235 },
		like = "s2-10",
		members = {
			{
				id = "redwake_captain",
				name = "Left Page",
				hp = 1.75,
				atk = 1,
				passive = {
					id = "margin_left",
					name = "Same Picture",
					text = "Takes half of the hits aimed at the Right Page. Alone, it gets a Shield and hits harder.",
					protects = { ally = "duskveil_umbra", share = 0.5 },
					onAllyDefeated = {
						{ op = "SHIELD", scale = "MAX_HP", mult = 0.15 },
						{ op = "STATUS", status = "ATTACK_UP", duration = 5 },
					},
				},
			},
			{
				id = "duskveil_umbra",
				name = "Right Page",
				hp = 1.75,
				atk = 1,
				passive = {
					id = "margin_right",
					name = "Same Picture",
					text = "Takes half of the hits aimed at the Left Page. Alone, it gets a Shield and hits harder.",
					protects = { ally = "redwake_captain", share = 0.5 },
					onAllyDefeated = {
						{ op = "SHIELD", scale = "MAX_HP", mult = 0.15 },
						{ op = "STATUS", status = "ATTACK_UP", duration = 5 },
					},
				},
			},
		},
	},
}

local byId: { [string]: BossDef } = {}
local order: { string } = {}
for _, def in list do
	assert(not byId[def.id], `two bosses are called {def.id}`)
	byId[def.id] = def
	table.insert(order, def.id)
end

return table.freeze({ byId = table.freeze(byId), order = table.freeze(order) })
