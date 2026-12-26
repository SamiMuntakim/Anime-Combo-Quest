--!strict
-- Everybody agrees with Jade Empress. She is so tired of it.

local Types = require("./Types")

local story: Types.Draft = {
	name = "Somebody Say No",
	bio = "Everyone who meets Jade Empress adores her, follows her and agrees with her. She hasn't heard an "
		.. "honest answer in years, and her greatest wish is to lose a board game.",
	title = {
		name = "Your Majesty",
		text = "A jade-green nameplate. You may disagree with it.",
		color = { 95, 215, 160 },
	},
	episodes = {
		{
			name = "A Plain Fish Lady",
			text = "Nobody will recognize her in this disguise. Her fish wears a ribbon.",
			place = "HARBOR",
			tint = { 225, 250, 235 },
			team = { "tidebreaker", "jade_empress", "gale_ronin", "iron_monk" },
			enemies = { "redwake_deckhand", "redwake_brute", "redwake_deckhand", "redwake_corsair" },
			hp = 1.77,
			atk = 1.035,
			before = {
				{ who = "jade_empress", text = "Nobody will know me. Today I am a plain fish lady." },
				{ who = "tidebreaker", text = "Your fish is wearing a ribbon." },
				{ who = "redwake_deckhand", text = "Your Majesty! I mean, fish lady! May I carry your... everything?" },
				{ who = "redwake_brute", text = "No, I'll carry it! ME!", mood = "SHOUT" },
			},
			after = {
				{ who = "redwake_deckhand", text = "We lost! I've never been so happy!" },
				{ who = "jade_empress", text = "You see? I can't even have a proper argument." },
			},
		},
		{
			name = "Please Beat Me",
			text = "Inka lets her win every game. This has to stop.",
			place = "VILLAGE",
			team = { "orange_fox_ninja", "jade_empress", "crimson_crow", "lightning_avenger" },
			enemies = { "duskveil_sealer", "duskveil_thorn", "duskveil_twin", "duskveil_sealer" },
			hp = 1.242,
			atk = 1.369,
			field = {
				id = "tale_applause",
				name = "Loud Applause",
				text = "Every 3rd round, someone on each side is too charmed to fight.",
				pulses = {
					{
						every = 3,
						on = "RANDOM_EACH",
						name = "Bravo!",
						effects = { { op = "STATUS", status = "CHARM" } },
					},
				},
			},
			before = {
				{ who = "jade_empress", text = "You walked your king into my trap. On purpose." },
				{ who = "duskveil_sealer", text = "Your smile is worth more than any game, my lady." },
				{ who = "jade_empress", text = "I want to LOSE! Will somebody please beat me?", mood = "SHOUT" },
				{ who = "duskveil_sealer", text = "If my lady wishes. Everyone! Be rude!" },
			},
			after = {
				{ who = "duskveil_sealer", text = "We really tried to win. Then you waved at us." },
				{ who = "jade_empress", text = "I was STRETCHING." },
			},
		},
		{
			name = "The Silly Hat",
			text = "Someone finally tells the truth. He has fur on his coat.",
			place = "VILLAGE",
			tint = { 215, 240, 225 },
			team = { "black_wolf", "jade_empress", "orange_fox_ninja", "gale_ronin" },
			enemies = {
				"duskveil_thorn",
				{
					id = "duskveil_cleaver",
					passive = {
						id = "tale_hat",
						name = "Defender of the Hat",
						text = "Hits harder whenever a friend falls. Gathers himself at half HP.",
						onAllyDefeated = { { op = "STATUS", status = "ATTACK_UP", amount = 0.15 } },
						phases = {
							{
								below = 0.5,
								name = "It's a LOVELY Hat!",
								effects = { { op = "SHIELD", scale = "MAX_HP", mult = 0.15 } },
							},
						},
					},
				},
				"duskveil_smoke",
			},
			hp = 1.274,
			atk = 1.785,
			before = {
				{ who = "black_wolf", text = "Your tea is cold. And that hat is silly." },
				{ who = "jade_empress", text = "Say that again. Slowly." },
				{ who = "duskveil_cleaver", text = "How dare he! Defend the Empress's hat!", mood = "SHOUT" },
				{ who = "jade_empress", text = "No, no! Defend the WOLF!" },
			},
			after = {
				{ who = "duskveil_cleaver", text = "The hat is a LITTLE silly, my lady. Now that you ask." },
				{ who = "jade_empress", text = "Thank you! That's the nicest thing I've heard all year!" },
			},
			epilogue = {
				{ who = "black_wolf", text = "You lost. Nine times. You're bad at this." },
				{ who = "jade_empress", text = "I'm TERRIBLE at it! Again!" },
				{ who = "black_wolf", text = "No. It's late." },
				{ who = "jade_empress", text = "He said no! Did everyone hear that? He said no to me!" },
			},
		},
	},
}

return story
