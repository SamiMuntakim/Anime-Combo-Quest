--!strict
-- Chapter 1: a pirate harbor. The starter team meets every kind of trouble once.
-- Read by Data/Stages, which adds ids and rewards for repeats.

local Economy = require("../Economy")

return {
	name = "Redwake Harbor",
	repeats = Economy.STORY_REPEAT,
	intro = {
		{ who = "CREASE", text = "Look out! I can't steer! I'm made of paper!", mood = "SHAKE" },
		{ who = "CREASE", text = "Ow. Is my beak bent? I'm Crease, and I've looked everywhere for you!" },
		{ who = "CREASE", text = "You can link heroes together. Please hurry, the pirates have the first Link!" },
	},
	stages = {
		{
			name = "Low Tide",
			text = "The harbor crew's new recruits. Go easy on them!",
			tint = { 255, 255, 255 },
			enemies = { "redwake_deckhand", "redwake_deckhand" },
			level = 1,
			hp = 1,
			atk = 1.0,
			power = 950,
			star = { kind = "COMBO", value = 5 },
			firstClear = { resources = { GOLD = 100, UNIT_XP = 50 } },
		},
		{
			name = "Crossed Blades",
			text = "A duelist has been waiting all night for someone good.",
			tint = { 255, 255, 255 },
			enemies = { "redwake_corsair", "redwake_deckhand", "redwake_deckhand" },
			level = 2,
			hp = 1,
			atk = 1.1,
			power = 1050,
			star = { kind = "ROUNDS", value = 5 },
			firstClear = { resources = { GOLD = 100, UNIT_XP = 50 } },
		},
		{
			name = "Green Water",
			text = "Something under the pier smells like poison.",
			tint = { 225, 255, 225 },
			enemies = { "redwake_deckhand", "redwake_viper", "redwake_corsair" },
			level = 4,
			hp = 1,
			atk = 1.1,
			power = 1100,
			star = { kind = "CHASES", value = 2 },
			firstClear = { resources = { GOLD = 150, UNIT_XP = 75 } },
			scenes = {
				after = {
					{
						who = "redwake_viper",
						text = "You walked right through my green water? Nobody does that. It stains.",
					},
					{ who = "CREASE", text = "Did you see? One hero kicks, the next one finishes. That is a chain!" },
					{ who = "CREASE", text = "Every world hangs on one great Chain too. And somebody is cutting it." },
				},
			},
		},
		{
			name = "Powder Deck",
			text = "Dredge blocks the way while the gunners reload. Wear the shield down!",
			tint = { 255, 235, 215 },
			enemies = { "redwake_guard", "redwake_marksman", "redwake_deckhand", "redwake_marksman" },
			level = 6,
			hp = 1,
			atk = 0.94,
			power = 1200,
			star = { kind = "COMBO", value = 9 },
			firstClear = { resources = { GOLD = 150, UNIT_XP = 75 } },
		},
		{
			name = "One Swing",
			text = "Cinder has never needed a second swing.",
			tint = { 255, 205, 195 },
			enemies = {
				{ id = "redwake_headsman", hp = 0.85 },
				{ id = "redwake_deckhand", hp = 0.65 },
				"redwake_corsair",
			},
			boss = 1,
			level = 8,
			hp = 1.4,
			atk = 0.8,
			power = 1350,
			star = { kind = "ROUNDS", value = 8 },
			drop = "life_ring",
			firstClear = {
				resources = { GOLD = 250, UNIT_XP = 125, FREE_GEMS = 100, AWAKEN_MAT = 10 },
				gear = { { defId = "life_ring_rare" } },
			},
			scenes = {
				before = {
					{ who = "redwake_headsman", text = "I'm Cinder. One swing. That's all I ever need." },
					{
						who = "CREASE",
						text = "That blade folds things forever. I do not want to be folded forever.",
						mood = "WHISPER",
					},
					{
						who = "redwake_headsman",
						text = "Is that bird talking? The captain never said anything about a bird.",
					},
				},
				after = {
					{ who = "redwake_headsman", text = "So this is what a second swing feels like. Tiring." },
					{
						who = "redwake_headsman",
						text = "The captain used to sing, you know. Then the stars went out over the sea.",
					},
					{ who = "CREASE", text = "Stars don't just go out. That's a broken Link! We have to reach her." },
				},
			},
		},
		{
			name = "Storm Warning",
			text = "The wind is on their side tonight.",
			tint = { 205, 215, 255 },
			enemies = { "redwake_corsair", "redwake_tempest", "redwake_brute", "redwake_viper" },
			level = 9,
			hp = 1,
			atk = 0.74,
			power = 1450,
			star = { kind = "COMBO", value = 9 },
			firstClear = {
				resources = { GOLD = 200, UNIT_XP = 100, GEAR_ORE = 20 },
				gear = {
					{ defId = "weapon_common", secondary = "CRIT_RATE" },
					{ defId = "charm_hp_common", secondary = "DEF" },
				},
			},
		},
		{
			name = "Doctor's Orders",
			text = "Doc Brine patches them up as fast as you knock them down.",
			tint = { 255, 255, 255 },
			enemies = { "redwake_guard", "redwake_surgeon", "redwake_brute", "redwake_marksman" },
			level = 10,
			hp = 0.9,
			atk = 0.89,
			power = 1550,
			star = { kind = "ROUNDS", value = 6 },
			firstClear = {
				resources = { GOLD = 200, UNIT_XP = 100, GEAR_ORE = 20 },
				gear = { { defId = "weapon_common", secondary = "CRIT_DMG" } },
			},
			scenes = {
				after = {
					{ who = "redwake_surgeon", text = "Hold still, that's a nasty scratch. There. Next patient!" },
					{ who = "CREASE", text = "Um, Doctor? You know we just beat you?" },
					{ who = "redwake_surgeon", text = "And on tired feet, too! Drink some water. Doctor's orders." },
					{ who = "CREASE", text = "No water near me, please. I'll wait over here, where it's dry." },
				},
			},
		},
		{
			name = "Broadside",
			text = "All cannons, all at once.",
			tint = { 255, 220, 205 },
			enemies = { "redwake_brute", "redwake_marksman", "redwake_corsair", "redwake_tempest" },
			level = 11,
			hp = 1,
			atk = 0.9,
			power = 1650,
			star = { kind = "CHASES", value = 3 },
			-- With stage 5, exactly the first awakening.
			firstClear = { resources = { GOLD = 500, UNIT_XP = 100, AWAKEN_MAT = 15 } },
		},
		{
			name = "Last Watch",
			text = "Get past Cinder one more time, and the captain is next.",
			tint = { 215, 205, 245 },
			enemies = { "redwake_headsman", "redwake_surgeon", "redwake_guard", "redwake_viper" },
			level = 12,
			hp = 0.8,
			atk = 1.1,
			power = 1700,
			star = { kind = "ROUNDS", value = 6 },
			firstClear = {
				resources = { GOLD = 200, UNIT_XP = 100, GEAR_ORE = 20 },
				gear = { { defId = "charm_def_common", secondary = "HP" } },
			},
			scenes = {
				before = {
					{ who = "redwake_headsman", text = "Me again. I practiced the second swing." },
					{
						who = "redwake_headsman",
						text = "If you win, be kind to Rosa. She only wants her sea back.",
						mood = "WHISPER",
					},
					{ who = "CREASE", text = "Wants it back? But the sea is right there!" },
				},
			},
		},
		{
			name = "Captain Rosa",
			text = "The whole harbor answers to her. Bring everything you have!",
			tint = { 255, 200, 215 },
			enemies = { "redwake_guard", "redwake_captain", "redwake_headsman", "redwake_surgeon" },
			boss = 2,
			level = 14,
			hp = 0.53,
			atk = 1.27,
			power = 1850,
			star = { kind = "CHASES", value = 4 },
			drop = "rusty_hook",
			firstClear = {
				resources = { GOLD = 500, FREE_GEMS = 500, AWAKEN_MAT = 25 },
				gear = { { defId = "rusty_hook_rare" } },
			},
			scenes = {
				music = "tense",
				before = {
					{
						who = "redwake_captain",
						text = "My sea used to go on forever. Now it just stops, like a torn page.",
					},
					{
						who = "redwake_captain",
						text = "This Link is all I have left of it. Nobody takes it from me!",
						mood = "SHOUT",
					},
					{ who = "CREASE", text = "She isn't mean. She's scared. Quick, everybody, link up!" },
					{ who = "LEAD", text = "We didn't come to take it, Captain. We came to fix it." },
				},
				after = {
					{ who = "redwake_captain", text = "Listen. Waves! Real ones, far out. How did you do that?" },
					{
						who = "CREASE",
						text = "You held the Link all alone. It only works when it's joined to something.",
					},
					{
						who = "redwake_captain",
						text = "Then take it, and join it up. If you ever need a ship, shout. I'm louder.",
					},
					{
						who = "CREASE",
						text = "One Link back! The next is with the ninjas. I hope they don't own scissors.",
					},
				},
			},
		},
	},
	chests = {
		{ stars = 10, reward = { resources = { GOLD = 200, UNIT_XP = 100, GEAR_ORE = 30, AWAKEN_MAT = 5 } } },
		{ stars = 20, reward = { resources = { GOLD = 300, UNIT_XP = 150, GEAR_ORE = 60, AWAKEN_MAT = 15 } } },
		{
			stars = 27,
			reward = {
				resources = { GOLD = 500, UNIT_XP = 250, GEAR_ORE = 100, AWAKEN_MAT = 25 },
				cosmetics = { "title_road_master" },
			},
		},
	},
	-- Hard Mode: the same stages and enemies at these levels, each with a modifier.
	hard = {
		repeats = { GOLD = 150, UNIT_XP = 75, GEAR_ORE = 5, AWAKEN_MAT = 1 },
		stages = {
			{ level = 25, hp = 1.06, atk = 3.36, power = 2800, star = { kind = "COMBO", value = 14 } },
			{ level = 26, hp = 2.1, atk = 1.21, power = 2900, star = { kind = "COMBO", value = 14 } },
			{ level = 27, hp = 1.35, atk = 1.58, power = 3050, star = { kind = "CHASES", value = 4 } },
			{ level = 28, hp = 0.8, atk = 1.83, power = 3150, star = { kind = "ROUNDS", value = 4 } },
			{ level = 30, hp = 0.96, atk = 1.57, power = 3300, star = { kind = "CHASES", value = 6 } },
			{ level = 30, hp = 1.08, atk = 0.99, power = 3350, star = { kind = "COMBO", value = 11 } },
			{ level = 31, hp = 1.05, atk = 1.45, power = 3400, star = { kind = "ROUNDS", value = 6 } },
			{ level = 32, hp = 1.1, atk = 1.08, power = 3450, star = { kind = "CHASES", value = 5 } },
			{ level = 33, hp = 0.84, atk = 1.32, power = 3500, star = { kind = "ROUNDS", value = 5 } },
			{
				level = 34,
				hp = 0.75,
				atk = 1.1,
				power = 3750,
				star = { kind = "CHASES", value = 6 },
				pets = { "paper_crane" },
			},
		},
		first = { GOLD = 400, UNIT_XP = 200, GEAR_ORE = 20, AWAKEN_MAT = 5 },
		boss = { GOLD = 1500, GEAR_ORE = 80, AWAKEN_MAT = 25 },
		chests = {
			{ stars = 10, reward = { resources = { GOLD = 1000, GEAR_ORE = 60, AWAKEN_MAT = 15 } } },
			{ stars = 20, reward = { resources = { GOLD = 1500, GEAR_ORE = 90, AWAKEN_MAT = 25 } } },
			{ stars = 27, reward = { resources = { GOLD = 2500, GEAR_ORE = 150, AWAKEN_MAT = 50 } } },
		},
	},
}
