--!strict
-- Chapter 6: a town inside an enormous wall, and the giants who lean on it. Few
-- enemies, big ones. The story's low point. Read by Data/Stages, like the others.

return {
	name = "The Last Rampart",
	repeats = { GOLD = 380, UNIT_XP = 165 },
	intro = {
		{ who = "CREASE", text = "The Last Rampart! That's the tallest wall in the whole Chain. Don't look down." },
		{ who = "CREASE", text = "The Editor said there's nothing beyond it. How silly. Walls always have a beyond!" },
	},
	stages = {
		{
			name = "Under The Wall",
			text = "Rope scouts can't be thrown into the air. Knock them down or back instead!",
			tint = { 255, 255, 255 },
			enemies = { "rampart_scout", "rampart_scout", "rampart_scout" },
			level = 51,
			hp = 1.47,
			atk = 1.66,
			power = 6500,
			star = { kind = "COMBO", value = 8 },
			firstClear = { resources = { GOLD = 600, UNIT_XP = 250 } },
			scenes = {
				before = {
					{ who = "rampart_scout", text = "Stop! Nobody goes out and nobody comes in. How did you come in?" },
					{ who = "CREASE", text = "We, um, flew over? It's a very tall wall. I got dizzy twice." },
					{ who = "rampart_scout", text = "Over? There's nothing over there! Commander's orders! Get them!" },
				},
			},
		},
		{
			name = "Cannon Street",
			text = "Tumtum's drum makes everyone hit harder. Stop the music first!",
			tint = { 255, 240, 220 },
			enemies = { "rampart_gunner", "rampart_drummer", "rampart_gunner" },
			level = 52,
			hp = 1.26,
			atk = 2.78,
			power = 6550,
			star = { kind = "COMBO", value = 13 },
			firstClear = { resources = { GOLD = 600, UNIT_XP = 250, GEAR_ORE = 20 } },
		},
		{
			name = "Tiny",
			text = "No move takes much HP off him. Every chase counts by itself, so chain him!",
			tint = { 235, 245, 255 },
			enemies = { "rampart_stomper" },
			level = 52,
			hp = 0.61,
			atk = 3.69,
			power = 6650,
			star = { kind = "ROUNDS", value = 4 },
			firstClear = { resources = { GOLD = 600, UNIT_XP = 250, AWAKEN_MAT = 10 } },
			scenes = {
				after = {
					{
						who = "rampart_stomper",
						text = "Oh no. Was that a bakery? I only looked at a bird. Sorry! So sorry!",
					},
					{ who = "CREASE", text = "You're Tiny? What do the big ones look like? Actually, don't tell me." },
					{
						who = "rampart_stomper",
						text = "They're outside. We all want in. It's getting so... empty out there.",
					},
				},
			},
		},
		{
			name = "Soup O'Clock",
			text = "Wally takes hits for his friends. Ladle's soup gets one of them back up.",
			tint = { 255, 235, 205 },
			enemies = {
				{ id = "rampart_gunner", hp = 0.6 },
				{ id = "rampart_brick", hp = 0.8 },
				{ id = "rampart_cook", hp = 1.9 },
			},
			level = 53,
			hp = 1.17,
			atk = 3.2,
			power = 6700,
			star = { kind = "CHASES", value = 6 },
			firstClear = { resources = { GOLD = 600, UNIT_XP = 250, GEAR_ORE = 20 }, pets = { "hug_cactus" } },
		},
		{
			name = "Doorstep",
			text = "Three chases in one chain make his knees wobble, and he loses a turn!",
			tint = { 225, 235, 255 },
			enemies = { "rampart_breaker" },
			boss = 1,
			level = 53,
			hp = 0.6,
			atk = 3.86,
			power = 6800,
			star = { kind = "COMBO", value = 15 },
			firstClear = {
				resources = { GOLD = 1800, FREE_GEMS = 50, AWAKEN_MAT = 20 },
				gear = { { defId = "charm_hp_astral", secondary = "ATK" } },
			},
			scenes = {
				before = {
					{
						who = "rampart_scout",
						text = "Don't worry! I've got the giant on a rope! ...He's got me on a rope.",
					},
					{ who = "rampart_breaker", text = "KNOCK KNOCK!", mood = "SHOUT" },
					{
						who = "CREASE",
						text = "That's not knocking, that's an earthquake! Who's there?",
						mood = "SHAKE",
					},
					{
						who = "rampart_breaker",
						text = "Doorstep! Can I come in? I'll knock louder, maybe you can't hear me.",
					},
				},
				after = {
					{
						who = "rampart_breaker",
						text = "I wiped my feet and everything. Sorry about the street. And the door.",
					},
					{ who = "LEAD", text = "Come in and sit down. Slowly. Why does everyone want in so badly?" },
					{
						who = "rampart_breaker",
						text = "Our hills went white. Then our lake. I don't think it was snow.",
					},
					{
						who = "CREASE",
						text = "White like snow is fine. White like paper is... who runs this wall?",
						mood = "WHISPER",
					},
				},
			},
		},
		{
			name = "Steam Bath",
			text = "Warm steam makes you sleepy, and any hit wakes you up. Lovely water, though!",
			tint = { 255, 235, 240 },
			enemies = { "rampart_kettle", "rampart_cook", "rampart_kettle" },
			level = 54,
			hp = 0.82,
			atk = 5.16,
			power = 6850,
			star = { kind = "CHASES", value = 3 },
			firstClear = { resources = { GOLD = 750, UNIT_XP = 350, GEAR_ORE = 25 } },
			field = {
				id = "rampart_bath",
				name = "Steam Bath",
				text = "The water is lovely. Every 2nd round, everyone heals a little.",
				pulses = {
					{
						every = 2,
						on = "ALL",
						name = "Aaah, Warm Water",
						effects = { { op = "HEAL", scale = "MAX_HP", mult = 0.05 } },
					},
				},
			},
			scenes = {
				after = {
					{
						who = "rampart_cook",
						text = "Fighting on an empty tummy? Sit! Soup for you, a bathtub of it for Doorstep.",
					},
					{ who = "CREASE", text = "None for me. Steam makes me curly.", mood = "SHAKE" },
					{
						who = "rampart_cook",
						text = "Holdfast hasn't come down to eat in weeks. Take him a bowl, will you?",
					},
				},
			},
		},
		{
			name = "Peeka",
			text = "She sees who ends your chains, and pokes them hard. Let your toughest one finish!",
			tint = { 255, 225, 225 },
			enemies = { "rampart_peeper" },
			level = 54,
			hp = 0.92,
			atk = 2.95,
			power = 6950,
			star = { kind = "ROUNDS", value = 4 },
			firstClear = {
				resources = { GOLD = 750, UNIT_XP = 350 },
				gear = { { defId = "weapon_astral", secondary = "CRIT_DMG" } },
			},
			scenes = {
				after = {
					{
						who = "rampart_peeper",
						text = "Hee hee! That tickled. I see everything from up here. You all have such tiny shoes.",
					},
					{ who = "CREASE", text = "Everything? Then what's out there, on the other side of the wall?" },
					{
						who = "rampart_peeper",
						text = "I only look in, at you. I looked out once. I don't like to look out.",
						mood = "WHISPER",
					},
				},
			},
		},
		{
			name = "Just A Wall",
			text = "Four Wallys and a lot of ropes. Everyone chases twice, so build long chains!",
			tint = { 235, 230, 225 },
			enemies = { "rampart_brick", "rampart_brick", "rampart_brick", "rampart_brick" },
			level = 54,
			hp = 0.61,
			atk = 4.99,
			power = 7000,
			star = { kind = "CHASES", value = 4 },
			firstClear = { resources = { GOLD = 750, UNIT_XP = 350, AWAKEN_MAT = 15 }, pets = { "cloud_sheep" } },
			field = {
				id = "rampart_pulleys",
				name = "Rope Town",
				text = "Ropes everywhere! Everyone can chase twice in one chain.",
				chases = 2,
			},
		},
		{
			name = "Giant Crossing",
			text = "Look up! Every 2nd round a giant steps over the front rows. By accident.",
			tint = { 235, 215, 235 },
			enemies = { "rampart_scout", "rampart_kettle", "rampart_drummer", "rampart_scout" },
			level = 55,
			hp = 0.97,
			atk = 2.06,
			power = 7100,
			star = { kind = "CHASES", value = 4 },
			firstClear = { resources = { GOLD = 750, UNIT_XP = 350, GEAR_ORE = 25 } },
			field = {
				id = "rampart_crossing",
				name = "Giant Crossing",
				text = "Every 2nd round a big foot lands on both front rows. He's very sorry.",
				pulses = {
					{
						every = 2,
						on = "FRONT",
						name = "Oops! Sorry",
						effects = { { op = "DAMAGE", scale = "MAX_HP", mult = 0.06 } },
					},
				},
			},
		},
		{
			name = "Commander Holdfast",
			text = "He guards his friends, and gets up once from any blow. Save a chain for that!",
			tint = { 225, 215, 240 },
			enemies = { "rampart_gunner", "rampart_commander", "rampart_drummer", "rampart_cook" },
			boss = 2,
			level = 56,
			hp = 0.92,
			atk = 1.57,
			power = 7200,
			star = { kind = "ROUNDS", value = 5 },
			firstClear = {
				resources = { GOLD = 3000, FREE_GEMS = 100, AWAKEN_MAT = 30 },
				gear = { { defId = "weapon_astral", secondary = "CRIT_RATE" } },
			},
			scenes = {
				music = "tense",
				before = {
					{ who = "rampart_commander", text = "Far enough. This gate stays shut. For everyone's sake." },
					{ who = "CREASE", text = "But what's behind it? Unfold and explain!" },
					{
						who = "EDITOR",
						text = "Nothing. I did tell you. Please listen to the commander, just this once.",
						side = "LEFT",
					},
					{
						who = "rampart_commander",
						text = "Don't open it. Don't look. Please! HOLD THE LINE!",
						mood = "SHOUT",
					},
				},
				after = {
					{
						who = "rampart_commander",
						text = "Now you've seen it. White, all the way. I shut the gate so they could still hope.",
					},
					{
						who = "CREASE",
						text = "Did you hear a snip? Your Link! It's turning to dust! No, no, stay! ...It's gone.",
						mood = "SHAKE",
					},
					{
						who = "rampart_commander",
						text = "Then we hold here. Take my soup, you need it more. But bring back the bowl.",
					},
					{ who = "CREASE", text = "...", mood = "WHISPER" },
					{
						who = "rampart_peeper",
						text = "Psst, little bird. I looked out, just for you. There's a light. It has a cape!",
					},
				},
			},
		},
	},
	chests = {
		{ stars = 10, reward = { resources = { GOLD = 900, UNIT_XP = 400, GEAR_ORE = 30, AWAKEN_MAT = 15 } } },
		{
			stars = 20,
			reward = {
				resources = { GOLD = 1400, UNIT_XP = 600, GEAR_ORE = 50, AWAKEN_MAT = 20 },
				cosmetics = { "frame_last_rampart" },
			},
		},
		{
			stars = 27,
			reward = {
				resources = { GOLD = 2100, UNIT_XP = 950, GEAR_ORE = 80, AWAKEN_MAT = 35 },
				cosmetics = { "title_last_rampart", "skin_black_wolf_last_rampart" },
			},
		},
	},
	hard = {
		repeats = { GOLD = 440, UNIT_XP = 200, GEAR_ORE = 8, AWAKEN_MAT = 2 },
		stages = {
			{ level = 57, hp = 1.5, atk = 1.71, power = 7300, star = { kind = "COMBO", value = 7 } },
			{ level = 57, hp = 1.17, atk = 2.78, power = 7400, star = { kind = "ROUNDS", value = 3 } },
			{ level = 58, hp = 0.51, atk = 3.84, power = 7450, star = { kind = "ROUNDS", value = 4 } },
			{ level = 58, hp = 0.89, atk = 3.92, power = 7550, star = { kind = "CHASES", value = 6 } },
			{
				level = 59,
				hp = 0.51,
				atk = 4.2,
				power = 7650,
				star = { kind = "COMBO", value = 14 },
				gear = { { defId = "weapon_astral", secondary = "HP" } },
			},
			{ level = 60, hp = 0.81, atk = 4.99, power = 7700, star = { kind = "ROUNDS", value = 3 } },
			{ level = 60, hp = 0.52, atk = 4.05, power = 7800, star = { kind = "ROUNDS", value = 3 } },
			{ level = 61, hp = 0.36, atk = 5.84, power = 7900, star = { kind = "CHASES", value = 4 } },
			{ level = 61, hp = 0.83, atk = 2.13, power = 7950, star = { kind = "ROUNDS", value = 3 } },
			{
				level = 61,
				hp = 0.92,
				atk = 1.62,
				power = 8100,
				star = { kind = "ROUNDS", value = 5 },
				gear = { { defId = "charm_def_astral", secondary = "HP" } },
			},
		},
		first = { GOLD = 900, UNIT_XP = 400, GEAR_ORE = 20, AWAKEN_MAT = 10 },
		boss = { GOLD = 3750, GEAR_ORE = 80, AWAKEN_MAT = 40 },
		chests = {
			{ stars = 10, reward = { resources = { GOLD = 2200, GEAR_ORE = 50, AWAKEN_MAT = 20 } } },
			{ stars = 20, reward = { resources = { GOLD = 3500, GEAR_ORE = 70, AWAKEN_MAT = 30 } } },
			{ stars = 27, reward = { resources = { GOLD = 5300, GEAR_ORE = 100, AWAKEN_MAT = 50 } } },
		},
	},
}
