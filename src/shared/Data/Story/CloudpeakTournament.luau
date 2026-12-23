--!strict
-- Chapter 8: a tournament on a mountain above the clouds, hosted by the Editor. Every
-- stage is a round of the bracket. Read by Data/Stages, like the others.

return {
	name = "Cloudpeak Tournament",
	repeats = { GOLD = 450, UNIT_XP = 195 },
	intro = {
		{ who = "CREASE", text = "Cloudpeak! So much wind! Somebody hold my umbrella! No, wait, hold ME!" },
		{ who = "EDITOR", text = "Welcome, dear fighters. Ten worlds are too many. Let us settle it politely." },
		{ who = "EDITOR", text = "The winner's world stays. The others will be tidied away. Please bow." },
		{ who = "CREASE", text = "Tidied away? Everyone here is fighting for their HOME?", mood = "SHAKE" },
	},
	stages = {
		{
			name = "Round One: Hum",
			text = "Hum charges up for two turns, then shouts at everyone. Don't wait politely!",
			tint = { 255, 238, 205 },
			enemies = { "cloudpeak_pusher", "cloudpeak_charger", "cloudpeak_pusher" },
			level = 63,
			hp = 0.76,
			atk = 3.62,
			power = 8400,
			star = { kind = "COMBO", value = 14 },
			firstClear = { resources = { GOLD = 750, UNIT_XP = 350 } },
			scenes = {
				before = {
					{
						who = "cloudpeak_charger",
						text = "HAAAAAAAA... Sorry. Nearly charged. Could you wait three turns?",
					},
					{ who = "CREASE", text = "Please do NOT wait three turns!" },
				},
			},
		},
		{
			name = "Mind The Edge",
			text = "Bump pushes the weakest one towards the edge, and up here the wind helps.",
			tint = { 225, 238, 255 },
			enemies = { "cloudpeak_pusher", "cloudpeak_flick", "cloudpeak_pusher" },
			level = 63,
			hp = 0.93,
			atk = 3.13,
			power = 8450,
			star = { kind = "ROUNDS", value = 4 },
			field = {
				id = "cloudpeak_edge",
				name = "Ring's Edge",
				text = "Every 2nd round, wind pushes the weakest fighter on each side to the edge.",
				pulses = {
					{
						every = 2,
						on = "LOWEST_EACH",
						name = "Almost Ring Out!",
						effects = { { op = "DAMAGE", scale = "MAX_HP", mult = 0.06 } },
					},
				},
			},
			firstClear = { resources = { GOLD = 750, UNIT_XP = 350, GEAR_ORE = 20 } },
		},
		{
			name = "Ping And Pong",
			text = "Beat one twin, and the other pulls them back in. Beat them together!",
			tint = { 255, 228, 215 },
			enemies = { "cloudpeak_ping", "cloudpeak_pong" },
			level = 63,
			hp = 2.2,
			atk = 3.74,
			power = 8550,
			star = { kind = "CHASES", value = 6 },
			firstClear = { resources = { GOLD = 750, UNIT_XP = 350, AWAKEN_MAT = 10 } },
		},
		{
			name = "Granny Plum",
			text = "Just one grandmother. How hard can it be?",
			tint = { 245, 225, 250 },
			enemies = { "cloudpeak_granny" },
			level = 63,
			hp = 2.69,
			atk = 9.52,
			power = 8600,
			star = { kind = "ROUNDS", value = 3 },
			firstClear = { resources = { GOLD = 750, UNIT_XP = 350, GEAR_ORE = 20 }, pets = { "drum_tanuki" } },
			scenes = {
				after = {
					{
						who = "cloudpeak_granny",
						text = "Such lovely manners! Have a cookie. You look thin, paper bird.",
					},
					{ who = "CREASE", text = "I'm SUPPOSED to look thin!" },
					{
						who = "cloudpeak_granny",
						text = "I fight for my world too, dear. All my grandchildren live in it.",
					},
					{ who = "LEAD", text = "Then we'll make sure there's room for them. For everybody's." },
				},
			},
		},
		{
			name = "Comet",
			text = "First a very long speech, then a very big punch. Land a chase in between!",
			tint = { 255, 220, 195 },
			enemies = { "cloudpeak_comet", "cloudpeak_pusher" },
			boss = 1,
			level = 64,
			hp = 0.68,
			atk = 3.46,
			power = 8700,
			star = { kind = "CHASES", value = 4 },
			firstClear = {
				resources = { GOLD = 2300, FREE_GEMS = 50, AWAKEN_MAT = 20 },
				gear = { { defId = "charm_hp_astral", secondary = "ATK" } },
			},
			scenes = {
				before = {
					{
						who = "cloudpeak_comet",
						text = "I'm Comet! Fastest fists, fastest mouth and fastest lunch on the mountain!",
					},
					{
						who = "cloudpeak_comet",
						text = "If I lose, my whole street is gone. So I don't lose! Nothing personal!",
					},
					{ who = "LEAD", text = "We like your street. Nobody should lose a street." },
					{
						who = "cloudpeak_comet",
						text = "Too late, I already started! Did you see it? You missed it!",
						mood = "SHOUT",
					},
				},
				after = {
					{ who = "cloudpeak_comet", text = "I lost? Me? Let me say that slowly. I... lost." },
					{ who = "cloudpeak_comet", text = "If you win all of this, will you think of my street?" },
					{ who = "LEAD", text = "Come and cheer for us. You're the loudest person we know." },
					{
						who = "cloudpeak_comet",
						text = "Front row! Best seat! FRIENDS! Did I say that out loud?",
						mood = "SHOUT",
					},
				},
			},
		},
		{
			name = "Snack Break",
			text = "The food stalls are open for everyone. Even for the mascot.",
			tint = { 255, 240, 210 },
			enemies = { "cloudpeak_mascot", { id = "cloudpeak_charger", hp = 1.25 } },
			level = 64,
			hp = 0.91,
			atk = 5.96,
			power = 8750,
			star = { kind = "COMBO", value = 14 },
			field = {
				id = "cloudpeak_snacks",
				name = "Snack Break",
				text = "Every 2nd round, the food stalls feed everyone: all fighters heal a little.",
				pulses = {
					{
						every = 2,
						on = "ALL",
						name = "Free Dumplings!",
						effects = { { op = "HEAL", scale = "MAX_HP", mult = 0.06 } },
					},
				},
			},
			firstClear = { resources = { GOLD = 950, UNIT_XP = 400, GEAR_ORE = 25 } },
		},
		{
			name = "Don't Hit The Host",
			text = "Lou can't be hurt while a fighter stands, and never stops talking.",
			tint = { 230, 245, 240 },
			enemies = { "cloudpeak_flick", "cloudpeak_caller", "cloudpeak_flick" },
			level = 64,
			hp = 1.7,
			atk = 4.17,
			power = 8800,
			star = { kind = "ROUNDS", value = 6 },
			firstClear = {
				resources = { GOLD = 950, UNIT_XP = 400 },
				gear = { { defId = "weapon_astral", secondary = "CRIT_DMG" } },
			},
			scenes = {
				before = {
					{
						who = "cloudpeak_caller",
						text = "WELCOME BACK! I'm Lou! Nobody may hit the commentator! It's in the rules!",
						mood = "SHOUT",
					},
					{
						who = "EDITOR",
						text = 'It is. I wrote them. And it is "whoever", not "who ever", on your sign.',
					},
				},
				after = {
					{
						who = "cloudpeak_caller",
						text = "Can you keep a secret? Our host never looks at the ring. Only at the clouds.",
						mood = "WHISPER",
					},
					{ who = "cloudpeak_caller", text = "Always with an old pencil stub in one hand. Odd, isn't it?" },
					{
						who = "CREASE",
						text = "A pencil? What kind of pencil? I mean... who cares! Not me!",
						mood = "SHAKE",
					},
				},
			},
		},
		{
			name = "Family Day",
			text = "Granny Plum came to watch the twins. Then she put her glasses away.",
			tint = { 250, 225, 235 },
			enemies = { "cloudpeak_ping", "cloudpeak_granny", "cloudpeak_pong" },
			level = 64,
			hp = 0.81,
			atk = 4.96,
			power = 8900,
			star = { kind = "CHASES", value = 3 },
			firstClear = { resources = { GOLD = 950, UNIT_XP = 400, AWAKEN_MAT = 15 }, pets = { "popsicle_penguin" } },
		},
		{
			name = "Semi-Final",
			text = "Two of them charge behind a very soft wall. The gong lets everyone chase twice!",
			tint = { 255, 226, 170 },
			enemies = {
				"cloudpeak_mascot",
				{ id = "cloudpeak_charger", hp = 1.4 },
				"cloudpeak_flick",
				{ id = "cloudpeak_charger", hp = 1.4 },
			},
			level = 64,
			hp = 1.38,
			atk = 1.58,
			power = 8950,
			star = { kind = "CHASES", value = 10 },
			field = {
				id = "cloudpeak_gong",
				name = "Golden Gong",
				text = "The gong rings for everyone: each fighter may chase twice a round.",
				chases = 2,
			},
			firstClear = { resources = { GOLD = 950, UNIT_XP = 400, GEAR_ORE = 25 } },
			scenes = {
				before = {
					{
						who = "redwake_captain",
						text = "I sailed a ship up a mountain for this seat! Hit them, little crew!",
						mood = "SHOUT",
					},
					{
						who = "duskveil_umbra",
						text = "My village is here too. We practiced being loud.",
						side = "LEFT",
					},
					{ who = "capeline_first", text = "Every hero I know has come. And not one of us wants the prize." },
					{
						who = "cloudpeak_comet",
						text = "I saved everybody snacks! Then I ate them! Go, go, GO!",
						side = "LEFT",
					},
				},
			},
		},
		{
			name = "Master Zenith",
			text = "The sillier the warm-up, the bigger the blast. Chain twice to spoil it!",
			tint = { 255, 214, 150 },
			enemies = { "cloudpeak_master" },
			boss = 1,
			level = 65,
			hp = 2.56,
			atk = 2.98,
			power = 9050,
			star = { kind = "CHASES", value = 12 },
			field = {
				id = "cloudpeak_gong",
				name = "Golden Gong",
				text = "The gong rings for everyone: each fighter may chase twice a round.",
				chases = 2,
			},
			firstClear = {
				resources = { GOLD = 3800, FREE_GEMS = 100, AWAKEN_MAT = 30 },
				gear = { { defId = "weapon_astral", secondary = "CRIT_RATE" } },
			},
			scenes = {
				music = "tense",
				before = {
					{
						who = "EDITOR",
						text = "The last match. One world stays, and then we shall all have some quiet.",
					},
					{ who = "cloudpeak_master", text = "Slurp. Is my soup quiet enough for you, old friend?" },
					{ who = "LEAD", text = "Nobody loses a home today, Master. We promise." },
					{
						who = "cloudpeak_master",
						text = "Hm! Good answer. But I still have to test it. Hold my noodles.",
					},
					{
						who = "cloudpeak_master",
						text = "Actually, no. Don't touch my noodles. HAAAAAAAA!",
						mood = "SHOUT",
					},
				},
				after = {
					{ who = "EDITOR", text = "We have a winner. Which world shall stay? Please fill in the form." },
					{ who = "LEAD", text = "All of them stay.", mood = "SHOUT" },
					{
						who = "EDITOR",
						text = "There is no box for that. I shall write it in... Oh. My hand is shaking.",
						mood = "SHAKE",
					},
					{
						who = "cloudpeak_master",
						text = "The Editor used to come here to draw. Take the Link, and go ask why that stopped.",
					},
					{
						who = "CREASE",
						text = "The Editor DREW? ...My oldest fold itches. Never mind. Next is Eclipse Keep. Brr.",
						mood = "WHISPER",
					},
				},
			},
		},
	},
	chests = {
		{ stars = 10, reward = { resources = { GOLD = 1100, UNIT_XP = 500, GEAR_ORE = 30, AWAKEN_MAT = 15 } } },
		{
			stars = 20,
			reward = {
				resources = { GOLD = 1800, UNIT_XP = 800, GEAR_ORE = 50, AWAKEN_MAT = 20 },
				cosmetics = { "frame_cloudpeak_tournament" },
			},
		},
		{
			stars = 27,
			reward = {
				resources = { GOLD = 2700, UNIT_XP = 1150, GEAR_ORE = 80, AWAKEN_MAT = 35 },
				cosmetics = { "title_cloudpeak_tournament", "skin_orange_fox_ninja_cloudpeak" },
			},
		},
	},
	hard = {
		repeats = { GOLD = 560, UNIT_XP = 250, GEAR_ORE = 10, AWAKEN_MAT = 3 },
		stages = {
			{ level = 66, hp = 0.58, atk = 4.49, power = 9400, star = { kind = "COMBO", value = 14 } },
			{ level = 66, hp = 1.14, atk = 3.01, power = 9450, star = { kind = "ROUNDS", value = 5 } },
			{ level = 67, hp = 2.01, atk = 4.07, power = 9550, star = { kind = "CHASES", value = 7 } },
			{ level = 67, hp = 2.47, atk = 11.03, power = 9600, star = { kind = "ROUNDS", value = 3 } },
			{
				level = 68,
				hp = 1.23,
				atk = 2.37,
				power = 9700,
				star = { kind = "CHASES", value = 8 },
				gear = { { defId = "weapon_bird_astral", secondary = "CRIT_DMG" } },
			},
			{ level = 68, hp = 0.85, atk = 6.58, power = 9750, star = { kind = "CHASES", value = 5 } },
			{ level = 68, hp = 1.45, atk = 4.6, power = 9850, star = { kind = "ROUNDS", value = 6 } },
			{ level = 68, hp = 0.78, atk = 5.24, power = 9900, star = { kind = "CHASES", value = 3 } },
			{ level = 68, hp = 0.86, atk = 2.18, power = 10000, star = { kind = "CHASES", value = 8 } },
			{
				level = 69,
				hp = 2.51,
				atk = 2.93,
				power = 10100,
				star = { kind = "CHASES", value = 12 },
				gear = { { defId = "charm_bird_astral", secondary = "ATK" } },
			},
		},
		first = { GOLD = 1150, UNIT_XP = 500, GEAR_ORE = 20, AWAKEN_MAT = 10 },
		boss = { GOLD = 4750, GEAR_ORE = 80, AWAKEN_MAT = 40 },
		chests = {
			{ stars = 10, reward = { resources = { GOLD = 2800, GEAR_ORE = 50, AWAKEN_MAT = 20 } } },
			{ stars = 20, reward = { resources = { GOLD = 4500, GEAR_ORE = 70, AWAKEN_MAT = 30 } } },
			{ stars = 27, reward = { resources = { GOLD = 6700, GEAR_ORE = 100, AWAKEN_MAT = 50 } } },
		},
	},
}
