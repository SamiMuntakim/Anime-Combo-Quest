--!strict
-- Venom Shade says ten words a day, mostly to plants.

local Types = require("./Types")

local story: Types.Draft = {
	name = "Ten Words a Day",
	bio = "Venom Shade says about ten words a day and saves the best ones for the garden. "
		.. "Every plant in it is poisonous, and every one of them has a name. Please don't step on Gerald.",
	title = { name = "Few Words", text = "A quiet plum nameplate. Shh.", color = { 190, 130, 215 } },
	episodes = {
		{
			name = "Keep Off the Grass",
			text = "A pirate is standing on a flower. The flower has a name.",
			place = "TOWN",
			tint = { 220, 245, 220 },
			team = { "gale_ronin", "venom_shade", "iron_monk", "lotus_sage" },
			enemies = { "redwake_corsair", "redwake_brute", "redwake_deckhand" },
			hp = 1.39,
			atk = 1.174,
			field = {
				id = "tale_garden",
				name = "Gerald's Garden",
				text = "Every 2nd round, the flowers poison whoever stands on them: your enemies.",
				pulses = {
					{ every = 2, on = "B", name = "Gerald!", effects = { { op = "STATUS", status = "POISON" } } },
				},
			},
			before = {
				{ who = "venom_shade", text = "You are standing on Gerald.", mood = "WHISPER" },
				{ who = "redwake_corsair", text = "What? Speak up! Who's Gerald?" },
				{ who = "venom_shade", text = "GERALD." },
				{ who = "gale_ronin", text = "Oh no. That's the loudest Venom has ever been. Run, pirate!" },
			},
			after = {
				{ who = "redwake_corsair", text = "My foot is green. Is my foot supposed to be green?" },
				{ who = "lotus_sage", text = "It wears off by Tuesday. Now say sorry to the flower, dear." },
			},
		},
		{
			name = "The Sad Ivy",
			text = "Nettle wants to know whose poison is better. She practiced a speech.",
			place = "HARBOR",
			tint = { 215, 240, 215 },
			team = { "tidebreaker", "venom_shade", "gale_ronin", "jade_empress" },
			enemies = { "redwake_guard", "redwake_viper", "redwake_surgeon", "redwake_viper" },
			hp = 2.137,
			atk = 1.064,
			field = {
				id = "tale_mist",
				name = "Green Mist",
				text = "Poison is in the air: all healing is a quarter weaker.",
				healing = -0.25,
			},
			before = {
				{ who = "redwake_viper", text = "The famous Venom Shade! My green water beats your little needles!" },
				{ who = "venom_shade", text = "Hm.", mood = "WHISPER" },
				{ who = "redwake_viper", text = "Say something! I practiced this speech for a week!" },
				{ who = "venom_shade", text = "Your ivy gets too much sun.", mood = "WHISPER" },
			},
			after = {
				{ who = "redwake_viper", text = "How do you know about my ivy? It's been so sad lately." },
				{ who = "venom_shade", text = "Leaf on your sleeve. Morning sun only. Sing to it.", mood = "WHISPER" },
			},
		},
		{
			name = "Something to Say",
			text = "Venom has to give a speech tomorrow, and hides in the quietest place there is.",
			place = "VILLAGE",
			tint = { 200, 200, 235 },
			team = { "iron_monk", "venom_shade", "crimson_crow", "gale_ronin" },
			enemies = {
				"duskveil_sealer",
				{
					id = "duskveil_umbra",
					passive = {
						id = "tale_bedtime",
						name = "Light Sleeper",
						text = "Wakes up at half HP: Attack Up, and off with his debuffs.",
						phases = {
							{
								below = 0.5,
								name = "Now I'm Wide Awake!",
								effects = {
									{ op = "CLEANSE", count = 4 },
									{ op = "STATUS", status = "ATTACK_UP", amount = 0.15 },
								},
							},
						},
					},
				},
				"duskveil_sealer",
			},
			hp = 1.525,
			atk = 1.004,
			field = {
				id = "tale_hush",
				name = "Hush Hour",
				text = "Shh! People are asleep. No Ults before round 3.",
				ultFrom = 3,
			},
			before = {
				{ who = "duskveil_sealer", text = "Nobody talks in this village after nine. Not a word." },
				{ who = "venom_shade", text = "Good. I have to give a speech tomorrow. I'm hiding.", mood = "WHISPER" },
				{ who = "crimson_crow", text = "That was ten words. Are you feeling well?" },
				{ who = "duskveil_umbra", text = "WHO IS WHISPERING OUT THERE?", mood = "SHOUT" },
			},
			after = {
				{ who = "duskveil_umbra", text = "You never said a thing, and your friends knew what to do. How?" },
				{ who = "venom_shade", text = "They listen.", mood = "WHISPER" },
			},
			epilogue = {
				{ who = "lotus_sage", text = "Hush, everyone! Venom wants to say something." },
				{ who = "venom_shade", text = "You are my favorite people. That's all." },
				{ who = "gale_ronin", text = "Best speech I ever heard. And I've heard mine." },
				{ who = "iron_monk", text = "I am not crying. It is the onions in the soup." },
			},
		},
	},
}

return story
