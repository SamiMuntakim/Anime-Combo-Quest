--!strict
-- Tidebreaker wants to build something, for a change.

local Types = require("./Types")

local story: Types.Draft = {
	name = "Boat Nineteen",
	bio = "Tidebreaker hits first, hugs second and breaks a lot of things in between. He is building a boat, "
		.. "all by himself. The first eighteen are at the bottom of the harbor.",
	title = { name = "Harbor Hugger", text = "A sea-blue nameplate. Handle with care.", color = { 90, 185, 245 } },
	episodes = {
		{
			name = "Just One Little Nail",
			text = "Boat nineteen is almost done. Nobody touch her, please.",
			place = "HARBOR",
			team = { "tidebreaker", "yellow_flash", "gale_ronin", "venom_shade" },
			enemies = { "redwake_guard", "redwake_deckhand", "redwake_marksman" },
			hp = 2.639,
			atk = 1.409,
			before = {
				{ who = "tidebreaker", text = "Boat nineteen! Nobody touch her. Not even me!" },
				{ who = "yellow_flash", text = "You're holding a hammer." },
				{ who = "tidebreaker", text = "Just one little nail." },
				{ who = "redwake_guard", text = "Hey! Who's making all that noise on OUR pier?", mood = "SHOUT" },
			},
			after = {
				{ who = "redwake_guard", text = "Your boat. Um. It was a nice boat. While it was one." },
				{ who = "tidebreaker", text = "BOAT TWENTY!", mood = "SHOUT" },
			},
		},
		{
			name = "Gentle Hands",
			text = "The Medic teaches him to be careful. They run out of doors.",
			place = "TOWN",
			team = { "cherry_blossom_medic", "tidebreaker", "limitless_frost", "crimson_crow" },
			enemies = { "redwake_brute", "redwake_marksman", "redwake_guard", "redwake_corsair" },
			hp = 1.11,
			atk = 2.202,
			field = {
				id = "tale_planks",
				name = "Loose Planks",
				text = "From the 3rd chase of a chain on, things break: chases hit a third harder.",
				longChain = { from = 3, bonus = 0.33 },
			},
			before = {
				{ who = "cherry_blossom_medic", text = "Gentle hands! Just knock softly. Like this." },
				{ who = "tidebreaker", text = "The door is gone." },
				{ who = "cherry_blossom_medic", text = "It was an old door." },
				{ who = "redwake_marksman", text = "They broke another one! Stop them, they've got a wall next!" },
			},
			after = {
				{ who = "tidebreaker", text = "Look! One egg! I held it the whole fight, and it's fine!" },
				{ who = "cherry_blossom_medic", text = "I'm so proud! Come here! No, wait, put the egg down first." },
			},
		},
		{
			name = "The Big Wave",
			text = "A giant wave rolls toward the harbor. He is not called Tidebreaker for nothing.",
			place = "HARBOR",
			tint = { 195, 215, 245 },
			music = "tense",
			team = { "tidebreaker", "limitless_frost", "yellow_flash", "lotus_sage" },
			enemies = {
				"redwake_guard",
				{
					id = "redwake_captain",
					passive = {
						id = "tale_not_my_pier",
						name = "Not My Pier!",
						text = "At half HP, calls all hands: Shields for her crew.",
						phases = {
							{
								below = 0.5,
								name = "Hold the Pier!",
								effects = { { op = "SHIELD", scale = "MAX_HP", mult = 0.12, scope = "ALLIES" } },
							},
						},
					},
				},
				"redwake_corsair",
			},
			hp = 0.91,
			atk = 1.863,
			field = {
				id = "tale_wave",
				name = "High Tide",
				text = "Every 2nd round, a wave splashes over everybody.",
				pulses = {
					{
						every = 2,
						on = "ALL",
						name = "Splash!",
						effects = { { op = "DAMAGE", scale = "MAX_HP", mult = 0.05 } },
					},
				},
			},
			before = {
				{ who = "redwake_captain", text = "A wave as tall as my mast! It'll flatten the pier!" },
				{ who = "tidebreaker", text = "I'm TIDEBREAKER. I've waited for this wave all my life!" },
				{ who = "redwake_captain", text = "You'd break the wave AND the pier! Show me you can aim, first!" },
			},
			after = {
				{ who = "redwake_captain", text = "You broke a wave in half! And the pier hasn't got a scratch!" },
				{ who = "tidebreaker", text = "I aimed. That's new." },
			},
			epilogue = {
				{ who = "redwake_captain", text = "The harbor made you something. Boat twenty-one." },
				{ who = "tidebreaker", text = "Who hammered in all those nails?" },
				{ who = "yellow_flash", text = "Everybody. One each. The last one is yours." },
				{ who = "tidebreaker", text = "My eyes are leaking. But look! The boat isn't!", mood = "SHAKE" },
			},
		},
	},
}

return story
