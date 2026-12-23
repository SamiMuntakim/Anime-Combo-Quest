--!strict
-- Chapter 7: a city by day where every second person has a hero licence. Small odd powers
-- that help each other: every stage asks whom to beat first. Read by Data/Stages.

return {
	name = "Capeline City",
	repeats = { GOLD = 400, UNIT_XP = 175 },
	intro = {
		{ who = "CREASE", text = "The light really did have a cape! And look, so does everybody else here!" },
		{ who = "CREASE", text = "So much sun. And I still feel the Link we lost. Right here, in my smallest fold." },
	},
	stages = {
		{
			name = "License, Please",
			text = "Tagalong takes hits for everybody he likes. He likes everybody.",
			tint = { 250, 250, 240 },
			enemies = { "capeline_tagalong", "capeline_zip", "capeline_zip" },
			level = 57,
			hp = 1.29,
			atk = 2.88,
			power = 7400,
			star = { kind = "CHASES", value = 4 },
			firstClear = { resources = { GOLD = 700, UNIT_XP = 300 } },
			scenes = {
				before = {
					{ who = "capeline_zip", text = "Stop! Hero license, please. No license, no saving people." },
					{ who = "CREASE", text = "We've saved six worlds! Well. Five and a half." },
					{ who = "capeline_tagalong", text = "Ooh! Can I hold the form? I'm a sidekick. I hold things!" },
				},
			},
		},
		{
			name = "The Donut Truck",
			text = "Do-Over never lets a friend stay down. The donuts are free for heroes.",
			tint = { 255, 240, 220 },
			enemies = { "capeline_zip", { id = "capeline_doover", hp = 0.65 }, { id = "capeline_tagalong", hp = 1.25 } },
			level = 58,
			hp = 1.64,
			atk = 2.84,
			power = 7500,
			star = { kind = "ROUNDS", value = 5 },
			firstClear = { resources = { GOLD = 700, UNIT_XP = 300, GEAR_ORE = 20 } },
		},
		{
			name = "Rooftop Relay",
			text = "Pinpoint points at you. Zip is already on the way.",
			tint = { 225, 240, 255 },
			enemies = { "capeline_zip", "capeline_pinpoint", "capeline_zip" },
			level = 58,
			hp = 1.79,
			atk = 2.34,
			power = 7600,
			star = { kind = "CHASES", value = 5 },
			firstClear = { resources = { GOLD = 700, UNIT_XP = 300, AWAKEN_MAT = 10 } },
		},
		{
			name = "Fan Club",
			text = "The crowd cheers for everybody. Coach Pep cheers even louder.",
			tint = { 255, 235, 235 },
			enemies = { "capeline_zip", "capeline_coach", "capeline_tagalong", "capeline_doover" },
			field = {
				id = "capeline_crowd",
				name = "Loud Crowd",
				text = "Every 2nd round the crowd cheers. Everyone hits harder for a turn!",
				pulses = {
					{
						every = 2,
						on = "ALL",
						name = "Go, Heroes!",
						effects = { { op = "STATUS", status = "ATTACK_UP", amount = 0.2, duration = 1 } },
					},
				},
			},
			level = 60,
			hp = 1.33,
			atk = 2.31,
			power = 7700,
			star = { kind = "CHASES", value = 6 },
			firstClear = { resources = { GOLD = 700, UNIT_XP = 300, GEAR_ORE = 20 }, pets = { "spark_hedgehog" } },
		},
		{
			name = "Headline",
			text = "What she prints comes true. Today's front page is about you!",
			tint = { 225, 220, 245 },
			enemies = {
				"capeline_boing",
				{ id = "capeline_headline", hp = 1.35 },
				{ id = "capeline_doover", hp = 0.4 },
			},
			boss = 2,
			level = 60,
			hp = 0.51,
			atk = 4.02,
			power = 7850,
			star = { kind = "CHASES", value = 3 },
			firstClear = {
				resources = { GOLD = 2050, FREE_GEMS = 50, AWAKEN_MAT = 20 },
				gear = { { defId = "charm_hp_astral", secondary = "DEF" } },
			},
			scenes = {
				before = {
					{
						who = "capeline_headline",
						text = 'Got my front page! "Strangers lose fight." Now go and lose it.',
					},
					{ who = "CREASE", text = "You can't print it before it happens!" },
					{
						who = "capeline_headline",
						text = "Sure I can! In my paper, whatever I print comes true.",
						mood = "SHOUT",
					},
				},
				after = {
					{
						who = "capeline_headline",
						text = '"Strangers win." Huh. That\'s the first true thing I wrote all year.',
					},
					{
						who = "capeline_headline",
						text = 'Someone kept mailing me headlines. So neat. "Number One needs no help, thank you."',
					},
					{ who = "CREASE", text = "And do they? Need help?", mood = "WHISPER" },
					{ who = "capeline_headline", text = "Kid, Number One hasn't sat down in nine years. Print THAT." },
				},
			},
		},
		{
			name = "Hero School",
			text = "Kettle boils over whenever a classmate falls. Deep breaths, Kettle.",
			tint = { 240, 245, 230 },
			enemies = { "capeline_kettle", "capeline_pinpoint", "capeline_zip" },
			level = 61,
			hp = 1.18,
			atk = 3.25,
			power = 7900,
			star = { kind = "ROUNDS", value = 3 },
			firstClear = { resources = { GOLD = 850, UNIT_XP = 350, GEAR_ORE = 25 } },
		},
		{
			name = "Washing Day",
			text = "Capes are flying off the lines. Mind your head!",
			tint = { 225, 245, 250 },
			enemies = { "capeline_kettle", "capeline_coach", "capeline_boing", "capeline_coach" },
			field = {
				id = "capeline_laundry",
				name = "Washing Day",
				text = "Every 2nd round a wet cape lands on one of each side: no Skill or Ult for a turn.",
				pulses = {
					{
						every = 2,
						on = "RANDOM_EACH",
						name = "Flying Cape!",
						effects = { { op = "STATUS", status = "SILENCE", duration = 1 } },
					},
				},
			},
			level = 61,
			hp = 0.93,
			atk = 4.12,
			power = 8000,
			star = { kind = "CHASES", value = 5 },
			firstClear = {
				resources = { GOLD = 850, UNIT_XP = 350 },
				gear = { { defId = "charm_def_astral", secondary = "HP" } },
			},
		},
		{
			name = "Class Photo",
			text = "Smile! There are four heroes in this picture. You can only see three.",
			tint = { 240, 225, 245 },
			enemies = {
				"capeline_boing",
				{ id = "capeline_wallflower", hp = 0.65 },
				{ id = "capeline_tagalong", hp = 0.75 },
				{ id = "capeline_pinpoint", hp = 0.65 },
			},
			level = 61,
			hp = 2.46,
			atk = 1.71,
			power = 8100,
			star = { kind = "COMBO", value = 16 },
			firstClear = { resources = { GOLD = 850, UNIT_XP = 350, AWAKEN_MAT = 15 }, pets = { "umbrella_frog" } },
			scenes = {
				after = {
					{ who = "capeline_wallflower", text = "You waved at me. Nobody waves at the invisible one." },
					{
						who = "CREASE",
						text = "We lost a Link at the wall. So I look twice for things that aren't there.",
					},
					{
						who = "capeline_wallflower",
						text = "When the lights go out, we hold hands. Then nobody gets lost.",
					},
					{ who = "CREASE", text = "Hands? I only have wings. Do wings count?" },
				},
			},
		},
		{
			name = "The Top Five",
			text = "The best team in the rankings. Who do you beat first?",
			tint = { 255, 230, 205 },
			enemies = {
				{ id = "capeline_kettle", hp = 0.6 },
				{ id = "capeline_doover", hp = 0.6 },
				"capeline_tagalong",
				{ id = "capeline_coach", hp = 1.35 },
			},
			level = 62,
			hp = 1.17,
			atk = 3.18,
			power = 8200,
			star = { kind = "ROUNDS", value = 4 },
			firstClear = { resources = { GOLD = 850, UNIT_XP = 350, GEAR_ORE = 25 } },
			scenes = {
				after = {
					{ who = "LEAD", text = "Everybody, take a hand. Now call someone you miss." },
					{
						who = "redwake_captain",
						text = "Rosa here! Who's tugging on my sea? I was SINGING! Is that you, little bird?",
						mood = "SHOUT",
					},
					{
						who = "duskveil_umbra",
						text = "Umbra. My door is open these days. We hear you from the garden.",
					},
					{
						who = "palebell_judge",
						text = "Judge Vesper. This call breaks four rules. Go on.",
					},
					{ who = "CREASE", text = "They remember us! They all REMEMBER us!", mood = "SHAKE" },
				},
			},
		},
		{
			name = "Number One",
			text = "Smiling on every poster, and so very tired. Somebody has to say: sit down.",
			tint = { 255, 225, 190 },
			enemies = { "capeline_boing", "capeline_first", "capeline_tagalong", "capeline_coach" },
			field = {
				id = "capeline_crowd",
				name = "Loud Crowd",
				text = "Every 2nd round the crowd cheers. Everyone hits harder for a turn!",
				pulses = {
					{
						every = 2,
						on = "ALL",
						name = "Go, Number One!",
						effects = { { op = "STATUS", status = "ATTACK_UP", amount = 0.2, duration = 1 } },
					},
				},
			},
			boss = 2,
			level = 62,
			hp = 0.78,
			atk = 2.03,
			power = 8350,
			star = { kind = "ROUNDS", value = 5 },
			firstClear = {
				resources = { GOLD = 3400, FREE_GEMS = 100, AWAKEN_MAT = 30 },
				gear = { { defId = "weapon_astral", secondary = "CRIT_RATE" } },
			},
			scenes = {
				music = "tense",
				before = {
					{
						who = "capeline_first",
						text = "Stand back, citizens! I've got this. I've always got this. Ha ha!",
					},
					{ who = "CREASE", text = "Your smile is shaking. When did you last sit down?" },
					{
						who = "capeline_first",
						text = "If I sit down, everybody falls! So I can't stop! I CAN'T!",
						mood = "SHOUT",
					},
					{
						who = "railway_conductor",
						text = "Madam Midnight here. Even a night train has two drivers, dear.",
					},
					{
						who = "cursebound_headmaster",
						text = "Headmaster Blot. Asking for help gets full marks. Begin.",
					},
				},
				after = {
					{
						who = "capeline_first",
						text = "I'm sitting. And the city is still up! You were all holding it? Take my Link, too.",
					},
					{
						who = "rampart_commander",
						text = "Holdfast, from the wall! There's a new Link in the sky. Whose is it?",
					},
					{
						who = "CREASE",
						text = "The one we lost! We made it again! By hand! And by wing! That's seven Links!",
					},
					{
						who = "CREASE",
						text = 'Oh, mail. "You are invited to the Cloudpeak Tournament." That neat writing again.',
					},
					{ who = "EDITOR", text = '"The winner\'s world may stay. Kind regards."' },
				},
			},
		},
	},
	chests = {
		{ stars = 10, reward = { resources = { GOLD = 1000, UNIT_XP = 450, GEAR_ORE = 30, AWAKEN_MAT = 15 } } },
		{
			stars = 20,
			reward = {
				resources = { GOLD = 1600, UNIT_XP = 700, GEAR_ORE = 50, AWAKEN_MAT = 20 },
				cosmetics = { "frame_capeline_city" },
			},
		},
		{
			stars = 27,
			reward = {
				resources = { GOLD = 2400, UNIT_XP = 1050, GEAR_ORE = 80, AWAKEN_MAT = 35 },
				cosmetics = { "title_capeline_city", "skin_tidebreaker_capeline" },
			},
		},
	},
	hard = {
		repeats = { GOLD = 500, UNIT_XP = 225, GEAR_ORE = 10, AWAKEN_MAT = 3 },
		stages = {
			{ level = 63, hp = 1.22, atk = 2.91, power = 8450, star = { kind = "CHASES", value = 5 } },
			{ level = 63, hp = 1.76, atk = 2.83, power = 8550, star = { kind = "ROUNDS", value = 5 } },
			{ level = 63, hp = 1.79, atk = 2.46, power = 8600, star = { kind = "ROUNDS", value = 4 } },
			{ level = 64, hp = 1.21, atk = 2.71, power = 8700, star = { kind = "ROUNDS", value = 5 } },
			{
				level = 64,
				hp = 0.23,
				atk = 4.86,
				power = 8800,
				star = { kind = "COMBO", value = 11 },
				gear = { { defId = "weapon_kite_astral", secondary = "CRIT_RATE" } },
			},
			{ level = 64, hp = 1.37, atk = 3.12, power = 8850, star = { kind = "ROUNDS", value = 4 } },
			{ level = 64, hp = 1.49, atk = 3.45, power = 8950, star = { kind = "CHASES", value = 8 } },
			{ level = 65, hp = 2.16, atk = 2.01, power = 9050, star = { kind = "ROUNDS", value = 6 } },
			{ level = 65, hp = 0.77, atk = 4.69, power = 9100, star = { kind = "CHASES", value = 4 } },
			{
				level = 66,
				hp = 0.66,
				atk = 2.17,
				power = 9250,
				star = { kind = "CHASES", value = 4 },
				gear = { { defId = "charm_kite_astral", secondary = "ATK" } },
			},
		},
		first = { GOLD = 1000, UNIT_XP = 450, GEAR_ORE = 20, AWAKEN_MAT = 10 },
		boss = { GOLD = 4250, GEAR_ORE = 80, AWAKEN_MAT = 40 },
		chests = {
			{ stars = 10, reward = { resources = { GOLD = 2500, GEAR_ORE = 50, AWAKEN_MAT = 20 } } },
			{ stars = 20, reward = { resources = { GOLD = 4000, GEAR_ORE = 70, AWAKEN_MAT = 30 } } },
			{ stars = 27, reward = { resources = { GOLD = 6000, GEAR_ORE = 100, AWAKEN_MAT = 50 } } },
		},
	},
}
