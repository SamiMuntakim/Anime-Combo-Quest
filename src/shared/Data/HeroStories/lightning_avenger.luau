--!strict
-- Lightning Avenger has a list. Everyone is afraid of it, for no reason at all.

local Types = require("./Types")

local story: Types.Draft = {
	name = "The List",
	bio = "Lightning Avenger wears black, stares at the moon and keeps a list of names. Every day he crosses "
		.. "one off. People hide when he takes it out. Nobody has ever dared to ask what it is for.",
	title = {
		name = "Who's Next?",
		text = "A midnight violet nameplate. It only looks angry.",
		color = { 165, 140, 255 },
	},
	episodes = {
		{
			name = "You're on the List",
			text = "Kip is on the list. Kip would rather not be on the list.",
			place = "HARBOR",
			tint = { 215, 210, 245 },
			team = { "lightning_avenger", "orange_fox_ninja", "crimson_crow", "cherry_blossom_medic" },
			enemies = { "redwake_deckhand", "redwake_guard", "redwake_deckhand", "redwake_deckhand" },
			hp = 1.597,
			atk = 1.412,
			before = {
				{ who = "lightning_avenger", text = "You there. You're on my list." },
				{ who = "redwake_deckhand", text = "THE list? Me? Crew! HELP!", mood = "SHAKE" },
				{ who = "orange_fox_ninja", text = "Why do you always have to say it like that?" },
				{ who = "lightning_avenger", text = "Like what?" },
			},
			after = {
				{ who = "redwake_deckhand", text = "Please! What did I ever do to you?" },
				{ who = "lightning_avenger", text = "Last winter you gave me half of your fish. Thank you. Next!" },
			},
		},
		{
			name = "Guarding the Table",
			text = "A thunderstorm is coming. He is under the table, on purpose.",
			place = "TOWN",
			tint = { 190, 195, 235 },
			team = { "yellow_flash", "lightning_avenger", "orange_fox_ninja", "lotus_sage" },
			enemies = { "redwake_tempest", "redwake_brute", "redwake_tempest", "redwake_viper" },
			hp = 2.49,
			atk = 1.059,
			field = {
				id = "tale_thunder",
				name = "Thunderstorm",
				text = "Every 2nd round, lightning strikes someone on each side.",
				pulses = {
					{
						every = 2,
						on = "RANDOM_EACH",
						name = "BOOM!",
						effects = { { op = "DAMAGE", scale = "MAX_HP", mult = 0.08 } },
					},
				},
			},
			before = {
				{ who = "orange_fox_ninja", text = "Why are you under the table?" },
				{ who = "lightning_avenger", text = "I am guarding it." },
				{
					who = "redwake_tempest",
					text = "Storm delivery! One extra large thunder for this address!",
					mood = "SHOUT",
				},
				{ who = "lightning_avenger", text = "I like lightning. The noise afterwards was never my idea." },
			},
			after = {
				{ who = "redwake_tempest", text = "You fought my whole storm with your eyes closed!" },
				{ who = "lightning_avenger", text = "They were narrowed. It's a style." },
			},
		},
		{
			name = "The Last Name",
			text = "One name is left on the list, and he won't let anyone read it.",
			place = "VILLAGE",
			tint = { 205, 200, 240 },
			music = "tense",
			team = { "lightning_avenger", "limitless_frost", "orange_fox_ninja", "cherry_blossom_medic" },
			enemies = {
				"duskveil_trainee",
				{
					id = "duskveil_cleaver",
					passive = {
						id = "tale_old_teacher",
						name = "Old Teacher",
						text = "Marks whoever ends a chain of 2 on him. Shows off at half HP.",
						onChained = { chases = 2, effects = { { op = "STATUS", status = "MARK" } } },
						phases = {
							{
								below = 0.5,
								name = "Lesson Two!",
								effects = { { op = "SHIELD", scale = "MAX_HP", mult = 0.15 } },
							},
						},
					},
				},
				"duskveil_twin",
				"duskveil_trainee",
			},
			hp = 1.721,
			atk = 1.048,
			before = {
				{ who = "orange_fox_ninja", text = "Only one name left! Let me see. It's all smudged." },
				{ who = "lightning_avenger", text = "Give that BACK!", mood = "SHOUT" },
				{ who = "duskveil_cleaver", text = "No lightning in the village, boy! These houses are made of wood!" },
				{ who = "lightning_avenger", text = "Then we'll be quick." },
			},
			after = {
				{ who = "duskveil_cleaver", text = "Good footwork. Who taught you to count on your friends?" },
				{ who = "lightning_avenger", text = "Nobody. They just keep showing up." },
			},
			epilogue = {
				{ who = "orange_fox_ninja", text = "So? Who's the last name?" },
				{
					who = "lightning_avenger",
					text = "You. You shared your umbrella once. Thank you. Don't make it weird.",
				},
				{ who = "orange_fox_ninja", text = "I'm telling EVERYONE!", mood = "SHOUT" },
				{ who = "lightning_avenger", text = "I'm starting a different list." },
			},
		},
	},
}

return story
