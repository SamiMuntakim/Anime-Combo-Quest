--!strict
-- Lotus Sage heals everybody, whether they like soup or not.

local Types = require("./Types")

local story: Types.Draft = {
	name = "Soup Solves It",
	bio = "Lotus Sage has patched up every hero in this book at least twice. She knits, she scolds, she cooks. "
		.. "Her soup tastes like a lawn, and nobody has ever dared to tell her.",
	title = {
		name = "Second Helping?",
		text = "A warm orange nameplate. You look thin, dear.",
		color = { 255, 175, 105 },
	},
	episodes = {
		{
			name = "Doctor Against Soup",
			text = "Two healers, one patient, and nobody asked the patient.",
			place = "HARBOR",
			team = { "gale_ronin", "venom_shade", "crimson_crow", "lotus_sage" },
			enemies = { "redwake_guard", "redwake_brute", "redwake_surgeon" },
			hp = 1.971,
			atk = 1.117,
			field = {
				id = "tale_house_call",
				name = "House Call",
				text = "Two healers are showing off: all healing is a quarter stronger.",
				healing = 0.25,
			},
			before = {
				{ who = "redwake_surgeon", text = "This patient needs rest!" },
				{ who = "lotus_sage", text = "This patient needs soup!" },
				{ who = "redwake_brute", text = "This patient would like to go home." },
				{ who = "lotus_sage", text = "SIT DOWN!", mood = "SHOUT" },
			},
			after = {
				{ who = "redwake_brute", text = "I feel great! It tasted like a meadow, but I feel great." },
				{ who = "redwake_surgeon", text = "What is IN that soup? I must know. For medicine." },
			},
		},
		{
			name = "One Leaf, Please",
			text = "The secret ingredient grows in Bramble's garden, behind all the thorns.",
			place = "VILLAGE",
			tint = { 250, 220, 230 },
			team = { "yellow_flash", "iron_monk", "lightning_avenger", "lotus_sage" },
			enemies = { "duskveil_thorn", "duskveil_trainee", "duskveil_thorn", "duskveil_smoke" },
			hp = 1.81,
			atk = 1.487,
			field = {
				id = "tale_thorns",
				name = "Thorny Path",
				text = "Every 2nd round, the thorns scratch everybody in the front row.",
				pulses = {
					{
						every = 2,
						on = "FRONT",
						name = "Ouch!",
						effects = { { op = "DAMAGE", scale = "MAX_HP", mult = 0.06 } },
					},
				},
			},
			before = {
				{ who = "duskveil_thorn", text = "These are my roses. Hands off." },
				{ who = "lotus_sage", text = "I only need one leaf, dear. And you need a scarf. It's cold." },
				{ who = "duskveil_thorn", text = "I'm a fierce ninja! I don't need a... is that real wool?" },
				{ who = "lotus_sage", text = "You can have it after we fight. Chin up, elbows in." },
			},
			after = {
				{ who = "duskveil_thorn", text = "It's so soft. Take the leaf. Take two." },
				{ who = "lotus_sage", text = "Come by on Sunday. You're much too thin." },
			},
		},
		{
			name = "Be Honest",
			text = "Lotus asked about the soup, and Gale told the truth.",
			place = "TOWN",
			tint = { 255, 225, 205 },
			team = { "lotus_sage", "iron_monk", "shrine_tyrant", "gale_ronin" },
			enemies = {
				"redwake_corsair",
				{
					id = "redwake_headsman",
					passive = {
						id = "tale_hungry",
						name = "Skipped Lunch",
						text = "Gets grumpy at half HP: cleans off debuffs and hits harder.",
						phases = {
							{
								below = 0.5,
								name = "I'm Hungry, Too!",
								effects = {
									{ op = "CLEANSE", count = 3 },
									{ op = "STATUS", status = "ATTACK_UP", amount = 0.2 },
								},
							},
						},
					},
				},
				"redwake_viper",
			},
			hp = 1.198,
			atk = 1.635,
			field = {
				id = "tale_empty",
				name = "Empty Stomach",
				text = "No breakfast! Every 2nd round, your team loses a bit of HP.",
				pulses = {
					{
						every = 2,
						on = "A",
						name = "Grrrumble",
						effects = { { op = "DAMAGE", scale = "MAX_HP", mult = 0.05 } },
					},
				},
			},
			before = {
				{ who = "lotus_sage", text = "Be honest. Is my soup any good?" },
				{ who = "gale_ronin", text = "It's... very green." },
				{ who = "lotus_sage", text = "I see. Then I won't cook today." },
				{ who = "iron_monk", text = "Bad news. Cinder is at the door, and nobody has had breakfast." },
			},
			after = {
				{ who = "redwake_headsman", text = "You beat me on an empty stomach? That's scary." },
				{ who = "gale_ronin", text = "We were so weak! Lotus, please. We need the green stuff." },
			},
			epilogue = {
				{ who = "lotus_sage", text = "But you said it tastes like a lawn." },
				{ who = "gale_ronin", text = "It does. It tastes like a lawn, and like home." },
				{ who = "redwake_headsman", text = "Could I have a bowl? I brought my own spoon." },
				{ who = "lotus_sage", text = "Sit, sit! There's always enough." },
			},
		},
	},
}

return story
