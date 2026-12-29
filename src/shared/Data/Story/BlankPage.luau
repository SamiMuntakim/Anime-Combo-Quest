--!strict
-- Chapter 10, the last one: an empty page that gets drawn full. It starts as grey
-- pencil and every stage lets in more colour (`tint`); from stage 4 on, rules of
-- the older worlds come back in new mixes (`field`). Read by Data/Stages.

return {
	name = "The Blank Page",
	repeats = { GOLD = 550, UNIT_XP = 235 },
	intro = { -- without Crease, who left at the end of chapter 9
		{ who = "LEAD", text = "So this is behind the white door. More white. It smells like a new notebook." },
		{
			who = "LEAD",
			text = "Crease would worry about the ink. Good thing we have the tiny umbrella.",
			mood = "WHISPER",
		},
		{ who = "EDITOR", text = "Good morning. Please wipe your feet. Nobody has ever stepped on this page." },
	},
	stages = {
		{
			name = "Pencil People",
			text = "Four sketches, hardly there. On their 3rd turn they get inked, so be quick!",
			tint = { 176, 180, 190 },
			enemies = { "blank_sketch", "blank_sketch", "blank_sketch", "blank_sketch" },
			level = 69,
			hp = 1.32,
			atk = 2.7,
			power = 10050,
			star = { kind = "CHASES", value = 5 },
			firstClear = { resources = { GOLD = 950, UNIT_XP = 400 } },
			scenes = {
				before = {
					{ who = "blank_sketch", text = "Hi! I'm new! I have half a nose and no plan at all." },
					{ who = "LEAD", text = "Do you really want to fight us?" },
					{ who = "blank_sketch", text = "I don't know! They stopped drawing me right after the fist!" },
				},
			},
		},
		{
			name = "Rub It Out",
			text = "Scrub rubs out everything good you put on. Hit first, buff later!",
			tint = { 186, 190, 198 },
			enemies = { "blank_eraser", "blank_sketch", "blank_eraser" },
			level = 69,
			hp = 0.88,
			atk = 2.96,
			power = 10100,
			star = { kind = "COMBO", value = 14 },
			firstClear = { resources = { GOLD = 950, UNIT_XP = 400, GEAR_ORE = 20 } },
		},
		{
			name = "No Doors In Town",
			text = "Nobody ever notices Bob, so nobody can hit him. Beat his friends first!",
			tint = { 198, 200, 204 },
			enemies = { "blank_border", "blank_extra", "blank_blot", "blank_sketch" },
			level = 69,
			hp = 0.95,
			atk = 2.96,
			power = 10150,
			star = { kind = "COMBO", value = 14 },
			firstClear = { resources = { GOLD = 950, UNIT_XP = 400, AWAKEN_MAT = 10 } },
			scenes = {
				after = {
					{ who = "blank_extra", text = "You saw me? I've been in the back of every single chapter!" },
					{
						who = "redwake_captain",
						text = "Ahoy, paper town! A little bird said you need us. I brought a bucket of sea!",
						mood = "SHOUT",
						side = "LEFT",
					},
					{ who = "LEAD", text = "A little bird? Was it made of paper?" },
					{
						who = "duskveil_umbra",
						text = "Yes. It asked one question and flew into my door. We came with the answer.",
					},
					{ who = "blank_extra", text = "Can I come too? I'm really good at standing in the back." },
				},
			},
		},
		{
			name = "No Repetition",
			text = "A correction in red: a chain stops after 2 chases. Make both of them count!",
			tint = { 206, 206, 208 },
			enemies = { "blank_blot", "blank_bubble", "blank_sketch", "blank_bubble" },
			field = {
				id = "blank_repetition",
				name = "No Repetition",
				text = "Correction: no repetition, please. A chain stops after 2 chases.",
				chainLimit = 2,
			},
			level = 69,
			hp = 1.52,
			atk = 2.97,
			power = 10250,
			star = { kind = "CHASES", value = 4 },
			firstClear = { resources = { GOLD = 950, UNIT_XP = 400, GEAR_ORE = 20 }, pets = { "ink_octopus" } },
		},
		{
			name = "Red Pen",
			text = "End a chain of 2 on Red Pen and you hit softer. Take turns, or break its friends first!",
			tint = { 222, 206, 204 },
			enemies = { "blank_border", "blank_redpen", "blank_sketch" },
			boss = 2,
			field = {
				id = "blank_repetition",
				name = "No Repetition",
				text = "Correction: no repetition, please. A chain stops after 2 chases.",
				chainLimit = 2,
			},
			level = 70,
			hp = 1.54,
			atk = 1.74,
			power = 10300,
			star = { kind = "ROUNDS", value = 7 },
			firstClear = {
				resources = { GOLD = 2800, FREE_GEMS = 100, AWAKEN_MAT = 20 },
				gear = { { defId = "charm_hp_astral", secondary = "ATK" } },
			},
			scenes = {
				before = {
					{ who = "blank_redpen", text = 'Stop. In the last fight you said "ow". It is spelled "ouch".' },
					{ who = "LEAD", text = "Who are you?" },
					{
						who = "blank_redpen",
						text = "Who are you, PLEASE. I correct the Editor's pages. All of them. Twice.",
					},
					{
						who = "blank_redpen",
						text = "And this page has too many friends on it. Crossing out!",
						mood = "SHOUT",
					},
				},
				after = {
					{
						who = "blank_redpen",
						text = "I checked that chain for mistakes. There are none. I need to sit down.",
					},
					{
						who = "palebell_judge",
						text = "This form says ten worlds are too many. I object. Objection granted.",
						side = "LEFT",
					},
					{
						who = "railway_conductor",
						text = "Last stop: the Blank Page! It wasn't on the map, so I drew it in myself.",
					},
					{
						who = "blank_redpen",
						text = "Go on, then. The big desk. The Editor hasn't slept for ten worlds.",
					},
				},
			},
		},
		{
			name = "Lunch In The Margins",
			text = "A picnic beside the page. Every 2nd round everyone has a bite and heals a little.",
			tint = { 224, 222, 214 },
			enemies = { "blank_extra", "blank_tracer", "blank_border" },
			field = { -- the steam bath of chapter 6, with sandwiches
				id = "blank_lunch",
				name = "Lunch Break",
				text = "Every 2nd round everyone has a sandwich and heals a little.",
				pulses = {
					{
						every = 2,
						on = "ALL",
						name = "Sandwich!",
						effects = { { op = "HEAL", scale = "MAX_HP", mult = 0.05 } },
					},
				},
			},
			level = 70,
			hp = 0.99,
			atk = 4.64,
			power = 10350,
			star = { kind = "CHASES", value = 6 },
			firstClear = { resources = { GOLD = 1150, UNIT_XP = 500, GEAR_ORE = 25 } },
		},
		{
			name = "The Wrong Track",
			text = "The night train cuts straight across the page. Duck in round 2, stay awake in round 3!",
			tint = { 230, 224, 222 },
			enemies = {
				{ id = "blank_bubble", hp = 0.7 },
				{ id = "blank_ruler", hp = 0.9 },
				"blank_sketch",
				"blank_tracer",
			},
			field = { -- chapter 4's low bridges and long tunnel, on one track
				id = "blank_train",
				name = "Wrong Track",
				text = "Even rounds: a bump for both back rows. Every 3rd round someone on each side dozes off.",
				pulses = {
					{
						every = 2,
						on = "BACK",
						name = "Mind The Ink!",
						effects = { { op = "DAMAGE", scale = "MAX_HP", mult = 0.05 } },
					},
					{
						every = 3,
						on = "RANDOM_EACH",
						name = "Tunnel Of Margins",
						effects = { { op = "STATUS", status = "SLEEP", duration = 1 } },
					},
				},
			},
			level = 70,
			hp = 1.84,
			atk = 2.75,
			power = 10450,
			star = { kind = "ROUNDS", value = 5 },
			firstClear = {
				resources = { GOLD = 1150, UNIT_XP = 500 },
				gear = { { defId = "weapon_astral", secondary = "CRIT_DMG" } },
			},
			scenes = {
				after = {
					{
						who = "cursebound_headmaster",
						text = "Today's lesson: coloring outside the lines. There is no test.",
						side = "LEFT",
					},
					{
						who = "rampart_commander",
						text = "The gate is open! We brought paint, ladders and giants. Did you bring my bowl?",
					},
					{
						who = "capeline_first",
						text = "Number One, reporting! I had a nap. Shall I do the sky? It needs doing.",
						side = "LEFT",
					},
					{ who = "EDITOR", text = "Please stop. You are going over the edges." },
					{ who = "LEAD", text = "That's where all the good stuff is." },
				},
			},
		},
		{
			name = "The Ink Ocean",
			text = "Waves of ink hit both front rows every 2nd round, just like home in the harbor.",
			tint = { 236, 232, 236 },
			enemies = { { id = "blank_blot", hp = 0.6 }, "blank_ruler", "blank_blot", "blank_eraser" },
			field = { -- Redwake's sea with Duskveil's quiet ink in it
				id = "blank_ocean",
				name = "High Ink",
				text = "Every 2nd round a wave of ink splashes both front rows.",
				pulses = {
					{
						every = 2,
						on = "FRONT",
						name = "SPLASH!",
						effects = { { op = "DAMAGE", scale = "MAX_HP", mult = 0.06 } },
					},
				},
			},
			level = 70,
			hp = 1.02,
			atk = 2.77,
			power = 10500,
			star = { kind = "COMBO", value = 12 },
			firstClear = { resources = { GOLD = 1150, UNIT_XP = 500, AWAKEN_MAT = 15 } },
		},
		{
			name = "The Big Splash Page",
			text = "No borders left! Everyone may chase twice, on a page drawn by ten worlds.",
			tint = { 248, 244, 236 },
			enemies = { "blank_ruler", "blank_border", "blank_tracer", "blank_blot" },
			field = { -- the double chases of chapters 5 and 6, and the last round of chapter 8
				id = "blank_splash",
				name = "Splash Page",
				text = "Everyone chases twice in one chain. From the 3rd chase of a chain on, chases hit harder.",
				chases = 2,
				longChain = { from = 3, bonus = 0.2 },
			},
			level = 71,
			hp = 1.25,
			atk = 2.24,
			power = 10550,
			star = { kind = "CHASES", value = 9 },
			firstClear = { resources = { GOLD = 1150, UNIT_XP = 500, GEAR_ORE = 25 } },
			scenes = {
				after = {
					{
						who = "cloudpeak_master",
						text = "Slurp. So this is where my old friend went. Sit down, everyone. I found a bowl.",
						side = "LEFT",
					},
					{
						who = "eclipse_king",
						text = "I was promised a next page. I came to help fill it. I brought the black crayon.",
					},
					{
						who = "blank_editor",
						text = "Ten worlds, all on one page. What a mess. Is that... is that my harbor?",
					},
					{ who = "LEAD", text = "You drew it. You can come and look." },
					{
						who = "blank_editor",
						text = "No. My mind is made up. The last Link is on my desk. Please, let us finish this.",
						mood = "WHISPER",
					},
				},
			},
		},
		{
			name = "The Editor",
			text = "Four drafts, each with a Shield and a new Skill. Save your Ults for the Final Draft!",
			tint = { 255, 255, 255 },
			enemies = { "blank_border", { id = "blank_editor", hp = 1.5 }, "blank_tracer" },
			boss = 2,
			field = { -- the whole story in one rule: chains are how worlds touch
				id = "blank_everybody",
				name = "Full Page",
				text = "All your friends are here! Everyone chases twice in one chain, and long chains hit harder.",
				chases = 2,
				longChain = { from = 3, bonus = 0.2 },
			},
			level = 71,
			hp = 0.79,
			atk = 2.23,
			power = 10650,
			star = { kind = "CHASES", value = 7 },
			firstClear = {
				resources = { GOLD = 4700, FREE_GEMS = 300, AWAKEN_MAT = 30 },
				pets = { "comma_dragon" },
				gear = { { defId = "weapon_astral", secondary = "CRIT_RATE" } },
			},
			scenes = {
				music = "tense",
				before = {
					{
						who = "CREASE",
						text = "Look out! I STILL can't steer! I'm STILL made of paper!",
						mood = "SHAKE",
					},
					{
						who = "CREASE",
						text = "You kept my umbrella! Hold it a bit longer. I have to deliver a letter. It's me.",
					},
					{
						who = "blank_editor",
						text = '"Dear reader, I drew ten worlds for you. Did anybody like them?" That is mine.',
						mood = "WHISPER",
					},
					{
						who = "CREASE",
						text = "So I went and asked them all! Turn around. Hear that noise? That's the answer!",
					},
					{
						who = "blank_editor",
						text = "It is too loud! It is too late! Please, just let me finish!",
						mood = "SHOUT",
					},
				},
				after = {
					{
						who = "blank_editor",
						text = "All that noise was a yes? I thought everyone had come to complain.",
					},
					{
						who = "blank_editor",
						text = "I was so tired. I thought that stopping meant wiping everything away.",
					},
					{
						who = "CREASE",
						text = "Stopping means a nap! Then the old pencil. Me and my friends will hold the corners.",
					},
					{
						who = "blank_editor",
						text = "My friends and... No. Me and my friends. That sounds much better.",
					},
					{ who = "blank_editor", text = "Page eleven. Still completely blank. Oh, isn't that wonderful?" },
				},
			},
		},
	},
	chests = {
		{ stars = 10, reward = { resources = { GOLD = 1400, UNIT_XP = 600, GEAR_ORE = 30, AWAKEN_MAT = 15 } } },
		{
			stars = 20,
			reward = {
				resources = { GOLD = 2200, UNIT_XP = 950, GEAR_ORE = 50, AWAKEN_MAT = 20 },
				cosmetics = { "frame_blank_page" },
			},
		},
		{
			stars = 27,
			reward = {
				resources = { GOLD = 3300, UNIT_XP = 1400, GEAR_ORE = 80, AWAKEN_MAT = 35 },
				cosmetics = { "title_blank_page", "skin_yellow_flash_blank_page" },
			},
		},
	},
	hard = {
		repeats = { GOLD = 680, UNIT_XP = 300, GEAR_ORE = 10, AWAKEN_MAT = 3 },
		stages = {
			{ level = 72, hp = 1.08, atk = 2.85, power = 10800, star = { kind = "COMBO", value = 13 } },
			{ level = 73, hp = 0.98, atk = 2.51, power = 10850, star = { kind = "COMBO", value = 14 } },
			{ level = 73, hp = 0.77, atk = 3.52, power = 10950, star = { kind = "ROUNDS", value = 4 } },
			{ level = 74, hp = 1.52, atk = 2.74, power = 11050, star = { kind = "CHASES", value = 5 } },
			{ level = 75, hp = 1.15, atk = 2.16, power = 11250, star = { kind = "ROUNDS", value = 7 } },
			{ level = 75, hp = 1.26, atk = 3.29, power = 11300, star = { kind = "CHASES", value = 6 } },
			{ level = 76, hp = 1.3, atk = 3.53, power = 11400, star = { kind = "ROUNDS", value = 5 } },
			{ level = 76, hp = 0.88, atk = 2.89, power = 11500, star = { kind = "COMBO", value = 11 } },
			{ level = 77, hp = 1.14, atk = 2.21, power = 11600, star = { kind = "CHASES", value = 9 } },
			{ level = 78, hp = 0.75, atk = 2.09, power = 11800, star = { kind = "CHASES", value = 8 } },
		},
		first = { GOLD = 1400, UNIT_XP = 600, GEAR_ORE = 20, AWAKEN_MAT = 10 },
		boss = { GOLD = 5800, GEAR_ORE = 80, AWAKEN_MAT = 40 },
		chests = {
			{ stars = 10, reward = { resources = { GOLD = 3400, GEAR_ORE = 50, AWAKEN_MAT = 20 } } },
			{ stars = 20, reward = { resources = { GOLD = 5450, GEAR_ORE = 70, AWAKEN_MAT = 30 } } },
			{ stars = 27, reward = { resources = { GOLD = 8150, GEAR_ORE = 100, AWAKEN_MAT = 50 } } },
		},
	},
}
