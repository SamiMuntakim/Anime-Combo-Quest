--!strict
-- Cherry Blossom Medic has very strong hands and very small patients.

local Types = require("./Types")

local story: Types.Draft = {
	name = "Two Fingers",
	bio = "Cherry Blossom Medic can mend a broken wing with two fingers. She can also flatten a wall with one. "
		.. "The trick is to remember which is which, and she is working on that.",
	title = { name = "Gentle, Mostly", text = "A blossom-pink nameplate. Wash your hands!", color = { 255, 165, 200 } },
	episodes = {
		{
			name = "Quiet Hours",
			text = "Doc Brine thinks his sick bay is better. He says so, loudly.",
			place = "TOWN",
			tint = { 255, 235, 242 },
			team = { "cherry_blossom_medic", "tidebreaker", "crimson_crow", "iron_monk" },
			enemies = { "redwake_guard", "redwake_surgeon", "redwake_brute" },
			hp = 1.509,
			atk = 4.754,
			before = {
				{ who = "cherry_blossom_medic", text = "This is a sick bay. Quiet hours are from now until forever." },
				{ who = "redwake_surgeon", text = "Mine is bigger! And we have a parrot!" },
				{ who = "tidebreaker", text = "I'm only here because of a splinter." },
				{ who = "cherry_blossom_medic", text = "I SAID QUIET!", mood = "SHOUT" },
			},
			after = {
				{ who = "redwake_surgeon", text = "You knocked down your own wall." },
				{ who = "cherry_blossom_medic", text = "Patients need fresh air. It says so in every book." },
			},
		},
		{
			name = "Coat Rack",
			text = "Crimson Crow is due for some medicine and nowhere to be found.",
			place = "VILLAGE",
			team = { "orange_fox_ninja", "cherry_blossom_medic", "crimson_crow", "gale_ronin" },
			enemies = { "duskveil_smoke", "duskveil_twin", "duskveil_smoke", "duskveil_sealer" },
			hp = 1.478,
			atk = 1.091,
			field = {
				id = "tale_pollen",
				name = "Pollen Season",
				text = "Every 2nd round, the blossoms heal the weakest on each side a little.",
				pulses = {
					{
						every = 2,
						on = "LOWEST_EACH",
						name = "Achoo!",
						effects = { { op = "HEAL", scale = "MAX_HP", mult = 0.08 } },
					},
				},
			},
			before = {
				{ who = "cherry_blossom_medic", text = "Crimson Crow! Time for your medicine!" },
				{ who = "crimson_crow", text = "Crimson Crow isn't here. I am a coat rack." },
				{ who = "duskveil_smoke", text = "Hide behind us, coat rack! We hate medicine, too!" },
				{ who = "cherry_blossom_medic", text = "Then I'll need MORE SPOONS!", mood = "SHOUT" },
			},
			after = {
				{ who = "cherry_blossom_medic", text = "Open wide. There. Was that so bad?" },
				{ who = "crimson_crow", text = "It tastes like cherries." },
				{ who = "cherry_blossom_medic", text = "Everything here does." },
			},
		},
		{
			name = "The Smallest Patient",
			text = "Pip's bird needs a steady hand. Old Cleaver doesn't know that.",
			place = "VILLAGE",
			tint = { 250, 220, 235 },
			music = "tense",
			team = { "tidebreaker", "cherry_blossom_medic", "yellow_flash", "lightning_avenger" },
			enemies = {
				"duskveil_boulder",
				{
					id = "duskveil_cleaver",
					passive = {
						id = "tale_loud",
						name = "Loud Old Man",
						text = "Yells at 60% HP and scares your team. Gets louder at 30%.",
						phases = {
							{
								below = 0.6,
								name = "WHAT'S GOING ON HERE?",
								effects = {
									{ op = "STATUS", status = "ATTACK_DOWN", amount = 0.15, scope = "ENEMIES" },
								},
							},
							{
								below = 0.3,
								name = "I SAID, WHAT'S GOING ON?",
								effects = { { op = "STATUS", status = "ATTACK_UP", amount = 0.2 } },
							},
						},
					},
				},
				"duskveil_twin",
			},
			hp = 1.368,
			atk = 1.229,
			before = {
				{ who = "duskveil_trainee", text = "My bird fell out of her nest. Can you fix her? She's so small." },
				{ who = "cherry_blossom_medic", text = "Of course. I need light, quiet and very steady hands." },
				{ who = "duskveil_cleaver", text = "INTRUDERS! Everybody up!", mood = "SHOUT" },
				{ who = "cherry_blossom_medic", text = "Not NOW! Friends, keep them away from us. Softly!" },
			},
			after = {
				{ who = "duskveil_cleaver", text = "You fought with one hand. What have you got in the other?" },
				{ who = "cherry_blossom_medic", text = "Shh. She's asleep.", mood = "WHISPER" },
			},
			epilogue = {
				{ who = "duskveil_trainee", text = "She's flying! Look! She's really flying!" },
				{ who = "cherry_blossom_medic", text = "Two fingers. That's all it took." },
				{ who = "duskveil_cleaver", text = "Tell the bird I'm sorry about the yelling." },
				{ who = "duskveil_trainee", text = "She liked it! I named her Boom." },
			},
		},
	},
}

return story
