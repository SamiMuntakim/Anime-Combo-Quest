--!strict
-- Nothing can touch Limitless Frost. That is not as nice as it sounds.

local Types = require("./Types")

local story: Types.Draft = {
	name = "Hands Off",
	bio = "Nothing can touch Limitless Frost: no swords, no rain, no snowballs. He will tell you all about it, "
		.. "for hours. It sounds wonderful, until you want a high five.",
	title = { name = "Untouchable", text = "An ice-white nameplate. Snowballs welcome.", color = { 205, 235, 255 } },
	episodes = {
		{
			name = "High Five",
			text = "The pirates want to see if it's true. It's true.",
			place = "HARBOR",
			tint = { 225, 240, 255 },
			team = { "limitless_frost", "orange_fox_ninja", "cherry_blossom_medic", "iron_monk" },
			enemies = { "redwake_brute", "redwake_corsair", "redwake_brute" },
			hp = 1.48,
			atk = 1.493,
			before = {
				{ who = "limitless_frost", text = "Nobody can touch me. Go on, try. I'll wait." },
				{ who = "redwake_brute", text = "I'll hit you so hard that... huh. My fist just stopped." },
				{ who = "limitless_frost", text = "It does that. Everything does that. I'm amazing." },
				{ who = "orange_fox_ninja", text = "You are! High five! Oh. Right. Sorry." },
			},
			after = {
				{ who = "redwake_brute", text = "One question. What do you do when your nose itches?" },
				{ who = "limitless_frost", text = "We don't talk about that." },
			},
		},
		{
			name = "The Checkup",
			text = "The Medic wants to feel his pulse. She brought a very long arm.",
			place = "TOWN",
			team = { "limitless_frost", "cherry_blossom_medic", "yellow_flash", "lightning_avenger" },
			enemies = { "duskveil_boulder", "duskveil_medic", "duskveil_twin", "duskveil_medic" },
			hp = 1.31,
			atk = 2.038,
			before = {
				{ who = "cherry_blossom_medic", text = "Time for your checkup! Hold still, please." },
				{ who = "limitless_frost", text = "You can't reach me. No doctor can. It's sad, really." },
				{ who = "duskveil_medic", text = "A patient nobody could examine? Stand back! We saw him first!" },
				{ who = "cherry_blossom_medic", text = "He's MY patient!", mood = "SHOUT" },
			},
			after = {
				{ who = "cherry_blossom_medic", text = "Pulse is fine. The ego is a little swollen." },
				{ who = "limitless_frost", text = "You reached me? But nobody..." },
				{ who = "cherry_blossom_medic", text = "You switched it off, silly. You wanted the lollipop." },
			},
		},
		{
			name = "Snowball Rules",
			text = "Nobody wants to throw snowballs at someone they can't hit.",
			place = "VILLAGE",
			tint = { 225, 235, 255 },
			team = { "orange_fox_ninja", "limitless_frost", "crimson_crow", "lotus_sage" },
			enemies = {
				"duskveil_trainee",
				"duskveil_twin",
				{
					id = "duskveil_boulder",
					hp = 1.2,
					passive = {
						id = "tale_snow_fort",
						name = "Snow Fort",
						text = "Takes a third of the damage aimed at his friends.",
						protects = { share = 0.35 },
						phases = {
							{
								below = 0.5,
								name = "Bigger Fort!",
								effects = { { op = "SHIELD", scale = "MAX_HP", mult = 0.15, scope = "ALLIES" } },
							},
						},
					},
				},
				"duskveil_trainee",
			},
			hp = 0.987,
			atk = 2.701,
			field = {
				id = "tale_snow",
				name = "Snowball Fight",
				text = "Every 3rd round, a snowball freezes someone on each side.",
				pulses = {
					{
						every = 3,
						on = "RANDOM_EACH",
						name = "Splat!",
						effects = { { op = "STATUS", status = "FREEZE" } },
					},
				},
			},
			before = {
				{ who = "duskveil_trainee", text = "Snowball fight! Everybody but him. Nothing ever hits him." },
				{ who = "limitless_frost", text = "I could sit over there. And watch. I like watching." },
				{ who = "orange_fox_ninja", text = "No way! He's on my team!", mood = "SHOUT" },
				{ who = "duskveil_boulder", text = "Fine. But we get the big fort." },
			},
			after = {
				{ who = "duskveil_trainee", text = "Not one snowball hit you! That's no fun at all!" },
				{ who = "limitless_frost", text = "One more round. This time I won't cheat." },
			},
			epilogue = {
				{ who = "orange_fox_ninja", text = "Ready? You really switched it off?" },
				{ who = "limitless_frost", text = "Throw it, before I change my... pfff!", mood = "SHAKE" },
				{ who = "orange_fox_ninja", text = "RIGHT IN THE FACE!", mood = "SHOUT" },
				{ who = "limitless_frost", text = "It's cold. It's wet. It's in my collar. Again!" },
			},
		},
	},
}

return story
