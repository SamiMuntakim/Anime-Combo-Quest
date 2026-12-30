--!strict
-- Chapter 5: a school for sorcerers where the curses are crossed-out names. Curses
-- jump, copy and go off, and some rooms have rules. Read by Data/Stages, like the others.

-- The law of a closed room: slow to start, and made for long chains.
local CLASSROOM = {
	id = "cursebound_classroom",
	name = "Closed Class",
	text = "No Ults before round 3. From the 2nd chase of a chain on, chases hit 30% harder.",
	ultFrom = 3,
	longChain = { from = 2, bonus = 0.3 },
}

return {
	name = "Cursebound Academy",
	repeats = { GOLD = 340, UNIT_XP = 150 },
	intro = {
		{ who = "CREASE", text = "Cursebound Academy! Quick, let's bring back that suitcase. It's bigger than me!" },
		{ who = "CREASE", text = "A school for sorcerers. So pretty! And why does everybody look so tired?" },
	},
	stages = {
		{
			name = "The Wooden Gate",
			text = "Nodd yawns, and a hero may fall asleep too. Any hit wakes a sleeper.",
			tint = { 240, 228, 250 },
			enemies = { "cursebound_pupil", "cursebound_pupil", "cursebound_pupil" },
			level = 46,
			hp = 1.28,
			atk = 3.58,
			power = 5750,
			star = { kind = "COMBO", value = 12 },
			firstClear = { resources = { GOLD = 500, UNIT_XP = 250 } },
			scenes = {
				before = {
					{
						who = "cursebound_pupil",
						text = "New here? Class starts at six. It ends at... it doesn't really end.",
					},
					{ who = "CREASE", text = "When do you sleep?" },
					{ who = "cursebound_pupil", text = "In the middle of sentences, mostly. Like right n... zzz." },
				},
			},
		},
		{
			name = "Ink on the Stairs",
			text = "Smudge's ink poisons one hero, then jumps to another. Wash it off, or be quick!",
			tint = { 222, 215, 250 },
			enemies = { "cursebound_smudge", { id = "cursebound_pupil", hp = 0.65 }, "cursebound_smudge" },
			level = 46,
			hp = 1.29,
			atk = 4.04,
			power = 5800,
			star = { kind = "CHASES", value = 3 },
			firstClear = { resources = { GOLD = 500, UNIT_XP = 250, GEAR_ORE = 20 } },
		},
		{
			name = "Locker Hall",
			text = "Rattle hides in a locker until everybody else is down. Then it's your turn.",
			tint = { 212, 232, 245 },
			enemies = { "cursebound_smudge", "cursebound_locker", "cursebound_pupil" },
			level = 47,
			hp = 1.13,
			atk = 3.2,
			power = 5850,
			star = { kind = "ROUNDS", value = 3 },
			firstClear = { resources = { GOLD = 500, UNIT_XP = 250, AWAKEN_MAT = 10 } },
			scenes = {
				after = {
					{
						who = "cursebound_locker",
						text = "I wasn't scared. I just like lockers. One door, and I'm the one holding it.",
					},
					{ who = "CREASE", text = "Move over! Is there room for a crane? What are we hiding from?" },
					{
						who = "cursebound_locker",
						text = "From the red line. Nobody can cross you out if they can't find you.",
						mood = "WHISPER",
					},
				},
			},
		},
		{
			name = "Closed Classroom",
			text = "Ults have to wait here, but long chains hit harder. Nib's second note goes off!",
			tint = { 245, 235, 215 },
			enemies = { "cursebound_pupil", "cursebound_note", "cursebound_copycat" },
			level = 47,
			hp = 1.34,
			atk = 2.07,
			power = 5900,
			field = CLASSROOM,
			star = { kind = "COMBO", value = 14 },
			firstClear = { resources = { GOLD = 500, UNIT_XP = 250, GEAR_ORE = 20 }, pets = { "chalk_snail" } },
		},
		{
			name = "Prefect Nix",
			text = "Nix punishes whoever ends a chain. Let different heroes finish!",
			tint = { 235, 215, 245 },
			enemies = {
				{ id = "cursebound_prefect", hp = 0.9 },
				{ id = "cursebound_note", hp = 0.5 },
				"cursebound_copycat",
			},
			boss = 1,
			level = 48,
			hp = 0.71,
			atk = 2.44,
			power = 6000,
			star = { kind = "ROUNDS", value = 3 },
			firstClear = {
				resources = { GOLD = 1550, FREE_GEMS = 50, AWAKEN_MAT = 20 },
				gear = { { defId = "charm_hp_astral", secondary = "DEF" } },
			},
			scenes = {
				before = {
					{
						who = "cursebound_prefect",
						text = "Rule 1: no shouting. Rule 2: no running. Rule 3: no paper birds.",
					},
					{ who = "CREASE", text = "That last one is new! The ink is still wet!" },
					{
						who = "cursebound_prefect",
						text = "Repeat a mistake and it's detention. So do try something different.",
					},
				},
				after = {
					{
						who = "cursebound_prefect",
						text = "You broke eleven rules, and nothing bad happened. That isn't in my handbook.",
					},
					{ who = "CREASE", text = "What are all the rules for?" },
					{
						who = "cursebound_prefect",
						text = "The Headmaster says: stay quiet, and nobody will cross you out.",
					},
					{ who = "CREASE", text = "Cross who out? Unfold and explain!" },
					{ who = "cursebound_prefect", text = "Ask the curses. They were people in a story once." },
				},
			},
		},
		{
			name = "Button E4",
			text = "Clunk guards the snack machine. No single hit gets through: chain it!",
			tint = { 225, 245, 240 },
			enemies = { "cursebound_vending", "cursebound_janitor", "cursebound_pupil" },
			level = 48,
			hp = 0.88,
			atk = 3.34,
			power = 6050,
			star = { kind = "ROUNDS", value = 4 },
			firstClear = { resources = { GOLD = 650, UNIT_XP = 300, GEAR_ORE = 25 } },
			scenes = {
				before = {
					{
						who = "cursebound_vending",
						text = "Stand back. Nobody has used this machine since somebody pressed E4.",
					},
					{ who = "CREASE", text = "What happened at E4?" },
					{ who = "cursebound_vending", text = "We don't talk about E4.", mood = "WHISPER" },
				},
				after = {
					{
						who = "CREASE",
						text = "It gave me something! It's... a tiny umbrella! For the rain! I love it here!",
						mood = "SHAKE",
					},
					{
						who = "cursebound_vending",
						text = "Huh. All these years, and it only wanted to be asked nicely.",
					},
				},
			},
		},
		{
			name = "Gym Class",
			text = "Everyone chases twice in one chain. Coach Huff always runs one more lap at 1 HP.",
			tint = { 250, 225, 205 },
			enemies = { "cursebound_coach", "cursebound_copycat", "cursebound_coach" },
			level = 49,
			hp = 1.29,
			atk = 1.83,
			power = 6100,
			field = {
				id = "cursebound_gym",
				name = "Extra Laps",
				text = "Everybody warms up: each fighter may chase twice in one chain.",
				chases = 2,
			},
			star = { kind = "CHASES", value = 6 },
			firstClear = {
				resources = { GOLD = 650, UNIT_XP = 300 },
				gear = { { defId = "charm_def_astral", secondary = "HP" } },
			},
		},
		{
			name = "Pop Quiz",
			text = "Round 1 is a snack, round 2 a nap, round 3 a Mark for all. Then it starts again.",
			tint = { 245, 240, 190 },
			enemies = { "cursebound_vending", "cursebound_note", "cursebound_pupil", "cursebound_locker" },
			level = 49,
			hp = 0.92,
			atk = 2.41,
			power = 6150,
			field = {
				id = "cursebound_quiz",
				name = "Pop Quiz",
				text = "Every round a new question: first a snack, then a nap, then Marks for everybody.",
				pulses = {
					{
						every = 3,
						from = 1,
						on = "LOWEST_EACH",
						name = "A: Snack!",
						effects = { { op = "HEAL", scale = "MAX_HP", mult = 0.12 } },
					},
					{
						every = 3,
						from = 2,
						on = "RANDOM_EACH",
						name = "B: Nap!",
						effects = { { op = "STATUS", status = "SLEEP", duration = 1 } },
					},
					{
						every = 3,
						from = 3,
						on = "ALL",
						name = "C: All Of You!",
						effects = { { op = "STATUS", status = "MARK" } },
					},
				},
			},
			star = { kind = "CHASES", value = 8 },
			firstClear = { resources = { GOLD = 650, UNIT_XP = 300, AWAKEN_MAT = 15 }, pets = { "candle_fox" } },
		},
		{
			name = "The Name Cellar",
			text = "Mop helps a fallen friend back up once. Beat Mop early, or do the work twice!",
			tint = { 190, 205, 235 },
			enemies = { "cursebound_coach", "cursebound_janitor", "cursebound_smudge", "cursebound_copycat" },
			level = 50,
			hp = 1.07,
			atk = 1.64,
			power = 6200,
			star = { kind = "CHASES", value = 4 },
			firstClear = { resources = { GOLD = 650, UNIT_XP = 300, GEAR_ORE = 25 } },
			scenes = {
				after = {
					{ who = "cursebound_smudge", text = "I had a name once. Then somebody drew a line through it." },
					{ who = "CREASE", text = "That's awful! Me and my friends would never do that!" },
					{ who = "EDITOR", text = "My friends and I. Please." },
					{
						who = "CREASE",
						text = "Who said that? There's nobody there! Just a page with a collar!",
						mood = "SHAKE",
					},
					{
						who = "EDITOR",
						text = "I am the Editor. I cut what is too loud. You are all very loud. Quiet, please.",
					},
				},
			},
		},
		{
			name = "Headmaster Blot",
			text = "Blot takes half of every hit on the Smudges. Hit them all at once!",
			tint = { 225, 185, 240 },
			enemies = { "cursebound_smudge", "cursebound_headmaster", "cursebound_smudge", "cursebound_janitor" },
			boss = 2,
			level = 50,
			hp = 0.93,
			atk = 1.13,
			power = 6300,
			field = CLASSROOM,
			star = { kind = "CHASES", value = 5 },
			firstClear = {
				resources = { GOLD = 2550, FREE_GEMS = 100, AWAKEN_MAT = 30 },
				gear = { { defId = "weapon_astral", secondary = "CRIT_RATE" } },
			},
			scenes = {
				music = "tense",
				before = {
					{
						who = "cursebound_headmaster",
						text = "So you have met the Editor. Then you know why I lock every door.",
					},
					{
						who = "cursebound_headmaster",
						text = "Every name the Editor crosses out, I carry home. In here, nobody can lose it.",
					},
					{ who = "CREASE", text = "But nobody can find it again, either!" },
					{ who = "LEAD", text = "A name is for calling out loud. Open up, Headmaster." },
					{ who = "cursebound_headmaster", text = "CLASS IS CLOSED!", mood = "SHOUT" },
				},
				after = {
					{
						who = "cursebound_smudge",
						text = "That's my suitcase! Under the line it says Pemberton! I was going to be a wizard!",
					},
					{
						who = "cursebound_headmaster",
						text = "I kept their names locked up for years. I never thought of giving them back.",
					},
					{
						who = "cursebound_headmaster",
						text = "Take the Link. The next one is at the Last Rampart, the wall around everything.",
					},
					{ who = "CREASE", text = "The Editor is coming back! Everybody look tidy!", mood = "WHISPER" },
					{ who = "EDITOR", text = "Please turn around. You will find there is nothing beyond the wall." },
				},
			},
		},
	},
	chests = {
		{ stars = 10, reward = { resources = { GOLD = 750, UNIT_XP = 350, GEAR_ORE = 30, AWAKEN_MAT = 15 } } },
		{
			stars = 20,
			reward = {
				resources = { GOLD = 1200, UNIT_XP = 550, GEAR_ORE = 50, AWAKEN_MAT = 20 },
				cosmetics = { "frame_cursebound_academy" },
			},
		},
		{
			stars = 27,
			reward = {
				resources = { GOLD = 1800, UNIT_XP = 800, GEAR_ORE = 80, AWAKEN_MAT = 35 },
				cosmetics = { "title_cursebound_academy", "skin_limitless_frost_cursebound" },
			},
		},
	},
	hard = {
		repeats = { GOLD = 380, UNIT_XP = 175, GEAR_ORE = 8, AWAKEN_MAT = 2 },
		stages = {
			{ level = 51, hp = 0.89, atk = 4.39, power = 6500, star = { kind = "CHASES", value = 3 } },
			{ level = 52, hp = 1.25, atk = 3.63, power = 6550, star = { kind = "CHASES", value = 3 } },
			{ level = 52, hp = 1.25, atk = 3.33, power = 6650, star = { kind = "CHASES", value = 4 } },
			{ level = 53, hp = 2.51, atk = 1.74, power = 6700, star = { kind = "CHASES", value = 7 } },
			{
				level = 53,
				hp = 0.9,
				atk = 2.39,
				power = 6800,
				star = { kind = "ROUNDS", value = 6 },
				gear = { { defId = "weapon_astral", secondary = "CRIT_DMG" } },
			},
			{ level = 54, hp = 2.02, atk = 2.2, power = 6850, star = { kind = "COMBO", value = 15 } },
			{ level = 54, hp = 1.38, atk = 1.77, power = 6900, star = { kind = "COMBO", value = 16 } },
			{ level = 54, hp = 0.89, atk = 2.46, power = 7000, star = { kind = "CHASES", value = 7 } },
			{ level = 55, hp = 0.83, atk = 1.92, power = 7050, star = { kind = "CHASES", value = 5 } },
			{
				level = 55,
				hp = 0.99,
				atk = 1.29,
				power = 7150,
				star = { kind = "CHASES", value = 5 },
				gear = { { defId = "charm_def_astral", secondary = "HP" } },
			},
		},
		first = { GOLD = 800, UNIT_XP = 350, GEAR_ORE = 20, AWAKEN_MAT = 10 },
		boss = { GOLD = 3250, GEAR_ORE = 80, AWAKEN_MAT = 40 },
		chests = {
			{ stars = 10, reward = { resources = { GOLD = 1900, GEAR_ORE = 50, AWAKEN_MAT = 20 } } },
			{ stars = 20, reward = { resources = { GOLD = 3050, GEAR_ORE = 70, AWAKEN_MAT = 30 } } },
			{ stars = 27, reward = { resources = { GOLD = 4550, GEAR_ORE = 100, AWAKEN_MAT = 50 } } },
		},
	},
}
