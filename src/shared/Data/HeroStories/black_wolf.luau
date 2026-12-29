--!strict
-- Black Wolf doesn't have friends. They all have blankets from him, though.

local Types = require("./Types")

local story: Types.Draft = {
	name = "The Night Watch",
	bio = "Black Wolf doesn't do friends, parties or small talk. He does do the night watch, every single "
		.. "night, so that everyone else can sleep. He would like you not to mention it.",
	title = {
		name = "Still Standing",
		text = "An iron-gray nameplate with a scratch in it.",
		color = { 175, 175, 190 },
	},
	episodes = {
		{
			name = "Stop Following Me",
			text = "Pip wants to carry his sword. The sword is heavier than Pip's house.",
			place = "HARBOR",
			tint = { 225, 220, 235 },
			team = { "black_wolf", "gale_ronin", "orange_fox_ninja", "lotus_sage" },
			enemies = { "redwake_brute", "redwake_viper", "redwake_brute" },
			hp = 1.44,
			atk = 1.492,
			before = {
				{ who = "black_wolf", text = "Stop following me." },
				{ who = "duskveil_trainee", text = "But you're so cool! Can I carry your sword?" },
				{ who = "black_wolf", text = "It's heavier than your house." },
				{ who = "redwake_brute", text = "Hey, shorty! Nice mask. Hand it over!", mood = "SHOUT" },
			},
			after = {
				{ who = "duskveil_trainee", text = "You saved my mask!" },
				{ who = "black_wolf", text = "They were in my way. Go home. And button up your coat." },
			},
		},
		{
			name = "Hair on the Pillow",
			text = "There is black fur all over the house. He knows nothing about it.",
			place = "TOWN",
			tint = { 215, 210, 235 },
			team = { "iron_monk", "black_wolf", "limitless_frost", "orange_fox_ninja" },
			enemies = { "redwake_marksman", "redwake_corsair", "redwake_tempest", "redwake_deckhand" },
			hp = 1.759,
			atk = 2.179,
			field = {
				id = "tale_full_moon",
				name = "Full Moon",
				text = "Everybody is wild tonight: all fighters do 10% more damage.",
				stats = { { atk = 0.1 } },
			},
			before = {
				{ who = "orange_fox_ninja", text = "There's black hair on my pillow. And in the soup." },
				{ who = "black_wolf", text = "I know nothing about any hair." },
				{ who = "iron_monk", text = "The paw prints lead to your room." },
				{ who = "redwake_marksman", text = "There's a giant wolf in here! Get it!", mood = "SHOUT" },
			},
			after = {
				{ who = "orange_fox_ninja", text = "You ARE the wolf! That's amazing! Can I ride on you?" },
				{ who = "black_wolf", text = "No." },
				{ who = "iron_monk", text = "He did not say never." },
			},
		},
		{
			name = "The Longest Night",
			text = "Three nights without sleep, and they are coming again.",
			place = "VILLAGE",
			tint = { 185, 185, 225 },
			music = "tense",
			team = { "black_wolf", "cherry_blossom_medic", "gale_ronin", "iron_monk" },
			hurt = { black_wolf = 0.5 },
			enemies = {
				"duskveil_smoke",
				{
					id = "duskveil_umbra",
					passive = {
						id = "tale_night",
						name = "Darkest Hour",
						text = "At half HP, the lanterns go out: a Shield, and he hits harder.",
						phases = {
							{
								below = 0.5,
								name = "Lights Out!",
								effects = {
									{ op = "SHIELD", scale = "MAX_HP", mult = 0.12 },
									{ op = "STATUS", status = "ATTACK_UP", amount = 0.15 },
								},
							},
						},
					},
				},
				"duskveil_thorn",
			},
			hp = 0.984,
			atk = 1.473,
			before = {
				{ who = "duskveil_smoke", text = "The big one can hardly stand. He hasn't slept for three nights!" },
				{ who = "black_wolf", text = "Quiet. The little one is asleep.", mood = "WHISPER" },
				{ who = "duskveil_umbra", text = "Step aside, wolf. This is my village. I'll guard it myself." },
				{ who = "black_wolf", text = "I've heard \"step aside\" all my life. I'm still here." },
			},
			after = {
				{ who = "duskveil_umbra", text = "Why do you keep getting up?" },
				{ who = "black_wolf", text = "Someone has to. Might as well be me." },
			},
			epilogue = {
				{ who = "duskveil_trainee", text = "Go to bed! It's our turn. We made a plan and everything!" },
				{ who = "iron_monk", text = "I promised to watch until sunrise." },
				{ who = "black_wolf", text = "You'll need a blanket. It gets cold by the gate." },
				{ who = "duskveil_trainee", text = "He's snoring already. Shh.", mood = "WHISPER" },
			},
		},
	},
}

return story
