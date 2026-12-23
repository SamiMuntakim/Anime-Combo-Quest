--!strict
-- Gale Ronin follows the wind and never asks for directions. Until now.

local Types = require("./Types")

local story: Types.Draft = {
	name = "Which Way the Wind Blows",
	bio = "Gale Ronin goes wherever the wind goes and has never once asked for directions. "
		.. "That is how three old friends met each other: all of them were out looking for Gale.",
	title = {
		name = "Never Lost",
		text = "A breezy green nameplate. This was the plan all along.",
		color = { 150, 235, 190 },
	},
	episodes = {
		{
			name = "Left at the Cloud",
			text = "Gale knows the way to the picnic. The wind said so.",
			place = "HARBOR",
			team = { "gale_ronin", "venom_shade", "iron_monk", "lotus_sage" },
			enemies = { "redwake_deckhand", "redwake_corsair", "redwake_tempest" },
			hp = 1.399,
			atk = 1.717,
			field = {
				id = "tale_tailwind",
				name = "Tailwind",
				text = "From the 2nd chase of a chain on, chases hit a quarter harder.",
				longChain = { from = 2, bonus = 0.25 },
			},
			before = {
				{ who = "gale_ronin", text = "The wind says the picnic is this way. The wind is never wrong." },
				{ who = "iron_monk", text = "The wind has brought us onto a pirate ship." },
				{ who = "gale_ronin", text = "A picnic ship! Look, somebody even left us a sandwich." },
				{ who = "redwake_deckhand", text = "That's MY lunch! Get off my deck!", mood = "SHOUT" },
			},
			after = {
				{ who = "gale_ronin", text = "So it wasn't our picnic. It was still a very good sandwich." },
				{ who = "lotus_sage", text = "You ate his lunch? Go back and say sorry. And bring him some soup." },
			},
		},
		{
			name = "No Wind at All",
			text = "Not a leaf is moving, and Gale has no idea where to go.",
			place = "HARBOR",
			tint = { 235, 235, 215 },
			team = { "gale_ronin", "venom_shade", "tidebreaker", "cherry_blossom_medic" },
			enemies = { "redwake_corsair", "redwake_tempest", "redwake_marksman", "redwake_tempest" },
			hp = 1.774,
			atk = 0.951,
			field = {
				id = "tale_calm",
				name = "Not a Breeze",
				text = "Without wind, every chain stops after 2 chases.",
				chainLimit = 2,
			},
			before = {
				{ who = "gale_ronin", text = "Do you hear that?" },
				{ who = "venom_shade", text = "I hear nothing.", mood = "WHISPER" },
				{ who = "gale_ronin", text = "Exactly! No wind! How am I supposed to know where I'm going?" },
				{ who = "redwake_tempest", text = "I put it in this jar. It kept messing up my hair." },
			},
			after = {
				{ who = "redwake_tempest", text = "Fine, take it back. It never stops talking, anyway." },
				{ who = "gale_ronin", text = "It says hello. And that your hair looks nice when it's messy." },
			},
		},
		{
			name = "The Long Way Home",
			text = "It is dark, dinner is waiting, and there is only one thing left to try.",
			place = "VILLAGE",
			tint = { 205, 205, 240 },
			team = { "gale_ronin", "orange_fox_ninja", "tidebreaker", "cherry_blossom_medic" },
			enemies = {
				"duskveil_trainee",
				{
					id = "duskveil_cleaver",
					passive = {
						id = "tale_toll",
						name = "Fair Price",
						text = "At half HP, raises the price: a Shield and harder hits.",
						phases = {
							{
								below = 0.5,
								name = "Directions Cost Extra!",
								effects = {
									{ op = "SHIELD", scale = "MAX_HP", mult = 0.12 },
									{ op = "STATUS", status = "ATTACK_UP", amount = 0.15 },
								},
							},
						},
					},
				},
				"duskveil_trainee",
			},
			hp = 1.223,
			atk = 1.775,
			before = {
				{ who = "duskveil_trainee", text = "Halt! Are you lost?" },
				{ who = "gale_ronin", text = "Never! Well. Maybe. A little. Which way is the harbor?" },
				{ who = "duskveil_trainee", text = "You're ASKING? Nobody taught us what to do when someone asks!" },
				{ who = "duskveil_cleaver", text = "Directions cost one good duel, traveler. House rules." },
			},
			after = {
				{ who = "duskveil_cleaver", text = "Left at the old well. Then straight on, toward the lanterns." },
				{ who = "gale_ronin", text = "That's all? Why did nobody ever tell me about asking?" },
			},
			epilogue = {
				{ who = "lotus_sage", text = "You're three hours late. The soup is cold." },
				{ who = "gale_ronin", text = "But I found you on the first try! I asked someone." },
				{ who = "iron_monk", text = "You asked? Lotus, please sit down. This is a big day." },
				{ who = "venom_shade", text = "I baked a cake for this. Two years ago.", mood = "WHISPER" },
			},
		},
	},
}

return story
