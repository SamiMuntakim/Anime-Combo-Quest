--!strict
-- Shrine Tyrant is looking for a throne and finds a cushion.

local Types = require("./Types")

local story: Types.Draft = {
	name = "Know Your Place",
	bio = "Shrine Tyrant rules over an empty shrine, four cushions and a cat. He speaks like a king and sits "
		.. "like a king. All he needs is a proper throne, and somebody to be impressed by it.",
	title = { name = "Row One, Seat One", text = "A royal red nameplate. Mind the cushion.", color = { 235, 85, 70 } },
	episodes = {
		{
			name = "The Royal Stool",
			text = "He has found a throne. It belongs to the ship's cook.",
			place = "HARBOR",
			tint = { 255, 225, 210 },
			team = { "shrine_tyrant", "tidebreaker", "lotus_sage", "iron_monk" },
			enemies = { "redwake_deckhand", "redwake_brute", "redwake_marksman" },
			hp = 2.288,
			atk = 1.513,
			before = {
				{ who = "shrine_tyrant", text = "A fine throne, pirate. It is mine now." },
				{ who = "redwake_brute", text = "That's the cook's stool." },
				{ who = "shrine_tyrant", text = "Bow down before the... cook's stool!", mood = "SHOUT" },
				{ who = "tidebreaker", text = "It only has three legs, Your Majesty." },
			},
			after = {
				{ who = "shrine_tyrant", text = "It wobbles. A king does not wobble." },
				{ who = "tidebreaker", text = "It's upside down, big guy." },
			},
		},
		{
			name = "The Seating Plan",
			text = "A festival, two hundred guests, and someone who is very good at places.",
			place = "TOWN",
			tint = { 255, 235, 210 },
			team = { "gale_ronin", "shrine_tyrant", "jade_empress", "iron_monk" },
			enemies = { "duskveil_trainee", "duskveil_trainee", "duskveil_trainee", "duskveil_trainee" },
			hp = 1.21,
			atk = 2.537,
			field = {
				id = "tale_seats",
				name = "Front Row Seats",
				text = "Every 2nd round, people push: the front row loses a bit of HP.",
				pulses = {
					{
						every = 2,
						on = "FRONT",
						name = "Don't push!",
						effects = { { op = "DAMAGE", scale = "MAX_HP", mult = 0.06 } },
					},
				},
			},
			before = {
				{ who = "shrine_tyrant", text = "You: row two. You: by the window. KNOW YOUR PLACE!" },
				{ who = "jade_empress", text = "He's wonderful at this. Nobody has argued about chairs all day." },
				{ who = "duskveil_trainee", text = "We all want to sit together! All twenty of us!" },
				{ who = "shrine_tyrant", text = "There are four seats left. You shall EARN them." },
			},
			after = {
				{ who = "duskveil_trainee", text = "We all fit! How did you do that?" },
				{ who = "shrine_tyrant", text = "Small ones in front, loud ones by the door. Obviously." },
			},
		},
		{
			name = "A Real Throne",
			text = "Lord Umbra has one, and he would be glad to get rid of it.",
			place = "VILLAGE",
			tint = { 240, 200, 210 },
			music = "tense",
			team = { "shrine_tyrant", "cherry_blossom_medic", "yellow_flash", "jade_empress" },
			enemies = {
				"duskveil_boulder",
				{
					id = "duskveil_umbra",
					passive = {
						id = "tale_throne",
						name = "Cold Throne",
						text = "Can't be hurt while Boulder stands. Beat Boulder first!",
						immuneWhile = { ally = "duskveil_boulder" },
						phases = {
							{
								below = 0.5,
								name = "It Hurts My Back!",
								effects = {
									{ op = "CLEANSE", count = 3 },
									{ op = "STATUS", status = "ATTACK_UP", amount = 0.15 },
								},
							},
						},
					},
				},
				"duskveil_trainee",
			},
			hp = 1.026,
			atk = 1.508,
			before = {
				{ who = "duskveil_umbra", text = "You want a throne? Take mine. It's cold, and nobody visits." },
				{ who = "shrine_tyrant", text = "FINALLY! Step aside, everyone!", mood = "SHOUT" },
				{ who = "jade_empress", text = "Careful, dear. I've had one for years. It's bad for your back." },
				{ who = "duskveil_umbra", text = "You do have to win it, though. My guards insist." },
			},
			after = {
				{ who = "shrine_tyrant", text = "It is big. It is gold. Why is it so quiet up here?" },
				{ who = "jade_empress", text = "Because there's only one chair, silly." },
			},
			epilogue = {
				{ who = "lotus_sage", text = "There's one seat left, at the little table. With the children." },
				{ who = "shrine_tyrant", text = "A king does NOT sit at the little table." },
				{ who = "duskveil_trainee", text = "We saved you the red cushion!" },
				{ who = "shrine_tyrant", text = "Hm. Make room.", mood = "WHISPER" },
			},
		},
	},
}

return story
