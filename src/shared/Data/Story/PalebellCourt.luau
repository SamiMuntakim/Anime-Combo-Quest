--!strict
-- Chapter 3: a court of the afterlife where everything that ends gets a file. The
-- first chapter with battlefield rules, Marks and boss phases, one at a time: what
-- each stage teaches is in docs/worlds/palebellcourt.md. Read by Data/Stages.

-- Shown early in 3-3, and again when Judge Vesper makes use of it.
local EVENING_BELL = {
	id = "palebell_evening_bell",
	name = "Evening Bell",
	text = "Every 2nd round the bell marks one fighter on each side. Chases hit marks harder!",
	pulses = {
		{ every = 2, on = "RANDOM_EACH", name = "Ding", effects = { { op = "STATUS", status = "MARK" } } },
	},
}

return {
	name = "Palebell Court",
	repeats = { GOLD = 240, UNIT_XP = 110 },
	intro = {
		{ who = "CREASE", text = "The stamp on Umbra's letter leads here: Palebell Court. Stamps are never wrong!" },
		{ who = "CREASE", text = "It's always evening here. Even the clouds are in alphabetical order." },
		{ who = "CREASE", text = "This court writes down everything that ends. Look at all those drawers!" },
	},
	stages = {
		{
			name = "Take A Number",
			text = "The queue is long, and nobody likes it when you cut in line.",
			tint = { 225, 232, 250 },
			enemies = { "palebell_spirit", "palebell_spirit", "palebell_spirit", "palebell_spirit" },
			level = 27,
			hp = 1.27,
			atk = 1.41,
			power = 3150,
			star = { kind = "CHASES", value = 5 },
			firstClear = { resources = { GOLD = 350, UNIT_XP = 150 } },
			scenes = {
				before = {
					{
						who = "palebell_spirit",
						text = "Take a ticket, please. I have number forty-three. They just called six.",
					},
					{ who = "CREASE", text = "Six? How long have you been waiting?" },
					{
						who = "palebell_spirit",
						text = "I forget. The chairs are nice. Hey! No cutting in!",
						mood = "SHOUT",
					},
				},
			},
		},
		{
			name = "The Stamp Desk",
			text = "Tamp stamps you, and Rook hits whoever is stamped. Tidy teamwork!",
			tint = { 255, 225, 215 },
			enemies = { "palebell_stamper", "palebell_inspector", "palebell_spirit" },
			level = 28,
			hp = 1.84,
			atk = 1.47,
			power = 3350,
			star = { kind = "CHASES", value = 6 },
			firstClear = { resources = { GOLD = 350, UNIT_XP = 150, GEAR_ORE = 20 } },
		},
		{
			name = "Evening Bell",
			text = "The big bell rings for everybody, and it's not picky about who it marks.",
			tint = { 210, 215, 245 },
			enemies = { "palebell_spirit", "palebell_inspector", "palebell_spirit", "palebell_stamper" },
			field = EVENING_BELL,
			level = 30,
			hp = 1.98,
			atk = 1.17,
			power = 3550,
			star = { kind = "CHASES", value = 8 },
			firstClear = { resources = { GOLD = 350, UNIT_XP = 150, AWAKEN_MAT = 10 } },
		},
		{
			name = "Swords Have Names",
			text = "Lark's sword is asleep. It wakes up when Lark is half beaten.",
			tint = { 205, 220, 235 },
			enemies = { "palebell_officer", "palebell_spirit", "palebell_stamper" },
			level = 31,
			hp = 2.08,
			atk = 1.69,
			power = 3750,
			star = { kind = "ROUNDS", value = 5 },
			firstClear = { resources = { GOLD = 350, UNIT_XP = 150, GEAR_ORE = 20 }, pets = { "sock_bat" } },
			scenes = {
				after = {
					{
						who = "palebell_officer",
						text = "You heard my sword's name and didn't laugh. It's shy about being a Whistle.",
					},
					{
						who = "CREASE",
						text = "But this is an office! You need pens! And a stapler! Nobody needs a sword!",
					},
					{
						who = "palebell_officer",
						text = "It opens letters. We get so many now. All white, and all very neat.",
					},
				},
			},
		},
		{
			name = "Clerk Moth",
			text = "Somewhere behind all that paper sits a very large clerk with a very large stamp.",
			tint = { 250, 240, 215 },
			enemies = { "palebell_clerk", "palebell_stamper", "palebell_inspector" },
			boss = 1,
			level = 34,
			hp = 0.83,
			atk = 2,
			power = 4050,
			star = { kind = "ROUNDS", value = 3 },
			firstClear = {
				resources = { GOLD = 1000, FREE_GEMS = 50, AWAKEN_MAT = 20 },
				gear = { { defId = "charm_hp_masterwork", secondary = "DEF" } },
			},
			scenes = {
				before = {
					{ who = "palebell_clerk", text = "Form nine. Form nine. Form... who put a bird in my inbox?" },
					{ who = "CREASE", text = "I am not a form! Nobody has ever filled me in!", mood = "SHAKE" },
					{
						who = "palebell_clerk",
						text = "Everything is a form. Hold still. This stamp weighs more than you do.",
					},
				},
				after = {
					{ who = "palebell_clerk", text = "Oh! I can see my desk. It's brown. I always wondered." },
					{
						who = "palebell_clerk",
						text = "Redwake Harbor: ended. Duskveil Village: ended. All stamped before I got here.",
					},
					{ who = "CREASE", text = "But they haven't ended! Captain Rosa shouted at me on Tuesday!" },
					{
						who = "palebell_clerk",
						text = "Then somebody files things that aren't true. Take this up to Judge Vesper.",
					},
				},
			},
		},
		{
			name = "Tea Break",
			text = "Everybody stops for tea, whichever side they are on. Then they go on fighting.",
			tint = { 250, 232, 205 },
			enemies = {
				"palebell_ringer",
				{ id = "palebell_spirit", hp = 0.55 },
				{ id = "palebell_officer", hp = 0.75 },
				"palebell_spirit",
			},
			field = {
				id = "palebell_tea_break",
				name = "Tea Break",
				text = "Every 2nd round everybody stops for tea and heals a little.",
				pulses = {
					{
						every = 2,
						on = "ALL",
						name = "Tea Is Ready",
						effects = { { op = "HEAL", scale = "MAX_HP", mult = 0.06 } },
					},
				},
			},
			level = 35,
			hp = 0.99,
			atk = 1.83,
			power = 4200,
			star = { kind = "COMBO", value = 12 },
			firstClear = { resources = { GOLD = 400, UNIT_XP = 200, GEAR_ORE = 25 } },
			scenes = {
				after = {
					{ who = "palebell_ringer", text = "The break is over when I say so. I'm the one with the bell." },
					{ who = "CREASE", text = "What happens when a spirit gets to the front of the queue?" },
					{
						who = "palebell_ringer",
						text = "Somebody says: well done. Then they get cocoa. It's a good job, this one.",
					},
				},
			},
		},
		{
			name = "A Thousand Drawers",
			text = "Hutch guards the drawers, and Folio opens closed cases again.",
			tint = { 215, 235, 225 },
			enemies = { "palebell_porter", "palebell_archivist", "palebell_inspector", "palebell_stamper" },
			level = 36,
			hp = 1.14,
			atk = 1.71,
			power = 4400,
			star = { kind = "COMBO", value = 14 },
			firstClear = {
				resources = { GOLD = 400, UNIT_XP = 200 },
				gear = { { defId = "charm_def_masterwork", secondary = "HP" } },
			},
		},
		{
			name = "Now Serving",
			text = "Number after number is called. Maybe the next one is yours!",
			tint = { 235, 220, 250 },
			enemies = { "palebell_spirit", "palebell_lamplighter", "palebell_spirit", "palebell_spirit" },
			field = {
				id = "palebell_now_serving",
				name = "Now Serving",
				text = "Every round a number is called. That fighter gets a Shield and hits harder.",
				pulses = {
					{
						every = 1,
						on = "RANDOM",
						name = "Next, Please",
						effects = {
							{ op = "SHIELD", scale = "MAX_HP", mult = 0.12 },
							{ op = "STATUS", status = "ATTACK_UP", amount = 0.25, duration = 1 },
						},
					},
				},
			},
			level = 38,
			hp = 1.03,
			atk = 2.18,
			power = 4600,
			star = { kind = "ROUNDS", value = 4 },
			firstClear = { resources = { GOLD = 400, UNIT_XP = 200, AWAKEN_MAT = 15 }, pets = { "bullseye_owl" } },
			scenes = {
				after = {
					{
						who = "palebell_spirit",
						text = "Forty-three! They called forty-three! That's me! What was I waiting for?",
					},
					{ who = "CREASE", text = 'For cocoa! And for somebody who says "well done"!' },
					{
						who = "palebell_spirit",
						text = "My friends in the queue say that every day. I think I'll take another ticket.",
					},
				},
			},
		},
		{
			name = "The Long Stairs",
			text = "Nine hundred steps, two sharp swords, and somebody turning down the lights.",
			tint = { 200, 205, 235 },
			enemies = { "palebell_officer", "palebell_ringer", "palebell_lamplighter", "palebell_officer" },
			level = 39,
			hp = 1.02,
			atk = 1.4,
			power = 4800,
			star = { kind = "ROUNDS", value = 4 },
			firstClear = { resources = { GOLD = 400, UNIT_XP = 200, GEAR_ORE = 25 } },
		},
		{
			name = "Judge Vesper",
			text = "The sword opens in three steps. When Lark knocks you back, Vesper follows!",
			tint = { 225, 215, 245 },
			enemies = { "palebell_officer", "palebell_judge", "palebell_stamper", "palebell_ringer" },
			field = EVENING_BELL,
			boss = 2,
			level = 41,
			hp = 0.7,
			atk = 1.51,
			power = 5150,
			star = { kind = "CHASES", value = 4 },
			firstClear = {
				resources = { GOLD = 1700, FREE_GEMS = 100, AWAKEN_MAT = 30 },
				gear = { { defId = "weapon_masterwork", secondary = "CRIT_RATE" } },
			},
			scenes = {
				music = "tense",
				before = {
					{
						who = "palebell_judge",
						text = "You are eleven minutes late. The file said you would come. Files do not say when.",
					},
					{
						who = "palebell_judge",
						text = "This form says your worlds have ended. It is stamped. So I took the Link.",
					},
					{ who = "CREASE", text = "They have not ended! Who says so? Unfold and explain!" },
					{ who = "palebell_judge", text = "I do not explain. I file. Open, Verdict." },
					{ who = "LEAD", text = "Then read it once more. All of it. The tiny letters too." },
				},
				after = {
					{
						who = "palebell_judge",
						text = "The small print says: unless somebody objects. You objected. For several rounds.",
					},
					{
						who = "palebell_judge",
						text = "It was so neat that I signed without reading. Once. Here is your Link.",
					},
					{
						who = "CREASE",
						text = "No name here, either. Only that neat writing. Why does everyone look at me?",
						mood = "WHISPER",
					},
					{
						who = "palebell_judge",
						text = "There is only this: a ticket for the midnight train. The destination is blank.",
					},
					{
						who = "palebell_judge",
						text = "Trains are cold, bird. Wear a scarf. That was not advice. It was a ruling.",
					},
				},
			},
		},
	},
	chests = {
		{ stars = 10, reward = { resources = { GOLD = 500, UNIT_XP = 250, GEAR_ORE = 30, AWAKEN_MAT = 15 } } },
		{
			stars = 20,
			reward = {
				resources = { GOLD = 800, UNIT_XP = 400, GEAR_ORE = 50, AWAKEN_MAT = 20 },
				cosmetics = { "frame_palebell_court" },
			},
		},
		{
			stars = 27,
			reward = {
				resources = { GOLD = 1200, UNIT_XP = 550, GEAR_ORE = 80, AWAKEN_MAT = 35 },
				cosmetics = { "title_palebell_court", "skin_jade_empress_palebell" },
			},
		},
	},
	hard = {
		repeats = { GOLD = 260, UNIT_XP = 125, GEAR_ORE = 8, AWAKEN_MAT = 2 },
		stages = {
			{ level = 42, hp = 0.66, atk = 3.14, power = 5250, star = { kind = "CHASES", value = 3 } },
			{ level = 42, hp = 2.06, atk = 1.76, power = 5300, star = { kind = "ROUNDS", value = 5 } },
			{ level = 43, hp = 1.17, atk = 1.95, power = 5350, star = { kind = "CHASES", value = 4 } },
			{ level = 43, hp = 1.28, atk = 2.65, power = 5400, star = { kind = "ROUNDS", value = 3 } },
			{
				level = 44,
				hp = 0.78,
				atk = 2.21,
				power = 5500,
				star = { kind = "ROUNDS", value = 3 },
				gear = { { defId = "weapon_snow_masterwork", secondary = "CRIT_RATE" } },
			},
			{ level = 44, hp = 1.02, atk = 1.94, power = 5550, star = { kind = "ROUNDS", value = 3 } },
			{ level = 44, hp = 0.66, atk = 3.15, power = 5600, star = { kind = "ROUNDS", value = 3 } },
			{ level = 45, hp = 0.98, atk = 2.57, power = 5650, star = { kind = "CHASES", value = 4 } },
			{ level = 46, hp = 0.86, atk = 1.59, power = 5700, star = { kind = "CHASES", value = 4 } },
			{
				level = 46,
				hp = 0.78,
				atk = 1.29,
				power = 5800,
				star = { kind = "ROUNDS", value = 5 },
				gear = { { defId = "charm_snow_masterwork", secondary = "DEF" } },
			},
		},
		first = { GOLD = 550, UNIT_XP = 250, GEAR_ORE = 20, AWAKEN_MAT = 10 },
		boss = { GOLD = 2200, GEAR_ORE = 80, AWAKEN_MAT = 40 },
		chests = {
			{ stars = 10, reward = { resources = { GOLD = 1300, GEAR_ORE = 50, AWAKEN_MAT = 20 } } },
			{ stars = 20, reward = { resources = { GOLD = 2100, GEAR_ORE = 70, AWAKEN_MAT = 30 } } },
			{ stars = 27, reward = { resources = { GOLD = 3100, GEAR_ORE = 100, AWAKEN_MAT = 50 } } },
		},
	},
}
