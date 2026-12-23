--!strict
-- Crimson Crow comes to every dinner. Nobody ever notices.

local Types = require("./Types")

local story: Types.Draft = {
	name = "Never There",
	bio = "Crimson Crow is hard to find, harder to hit and impossible to invite to dinner. Half of the time "
		.. "you are talking to a flock of birds in a coat. The birds are good listeners.",
	title = { name = "Flock of One", text = "A dark red nameplate. Was it here a second ago?", color = { 225, 80, 95 } },
	episodes = {
		{
			name = "Shiny Things",
			text = "Captain Rosa's spoons are gone. The crows know nothing.",
			place = "HARBOR",
			tint = { 250, 220, 220 },
			team = { "crimson_crow", "cherry_blossom_medic", "lightning_avenger", "venom_shade" },
			enemies = { "redwake_deckhand", { id = "redwake_captain", hp = 0.8 }, "redwake_marksman" },
			hp = 2.05,
			atk = 1.656,
			before = {
				{ who = "redwake_captain", text = "My medals! My good spoons! Where is that crow?", mood = "SHOUT" },
				{ who = "crimson_crow", text = "It was the birds. I have nothing to do with the birds." },
				{ who = "redwake_captain", text = "There's a spoon sticking out of your sleeve." },
				{ who = "crimson_crow", text = "That is a very small sword." },
			},
			after = {
				{ who = "crimson_crow", text = "Everything is back. The hat isn't yours, but it suits you." },
				{ who = "redwake_captain", text = "It does, doesn't it? Say, where did you... oh. Gone again." },
			},
		},
		{
			name = "Left of the Lamp",
			text = "Haze is invisible, and rather sad about it.",
			place = "VILLAGE",
			tint = { 205, 210, 225 },
			team = { "venom_shade", "crimson_crow", "gale_ronin", "cherry_blossom_medic" },
			enemies = { "duskveil_smoke", "duskveil_trainee", "duskveil_smoke", "duskveil_smoke" },
			hp = 1.469,
			atk = 0.98,
			field = {
				id = "tale_fog",
				name = "Thick Fog",
				text = "Every 3rd round, everyone vanishes and dodges the next move.",
				pulses = {
					{ every = 3, on = "ALL", name = "Poof!", effects = { { op = "STATUS", status = "DODGE" } } },
				},
			},
			before = {
				{ who = "duskveil_smoke", text = "Nobody ever sees me. I waved at Pip for an hour once." },
				{ who = "crimson_crow", text = "I know. I go to every dinner, and they say I never come." },
				{ who = "venom_shade", text = "You sit next to me.", mood = "WHISPER" },
				{ who = "duskveil_smoke", text = "Then find me in this fog! If you can see me, that is!" },
			},
			after = {
				{ who = "duskveil_smoke", text = "You found me! Every single time! How?" },
				{ who = "crimson_crow", text = "Left of the lamp, on one leg. It's a very good stance." },
			},
		},
		{
			name = "The Shadows Won't Come Home",
			text = "Lord Umbra has lost his shadows and knows only one expert.",
			place = "VILLAGE",
			tint = { 215, 190, 230 },
			music = "tense",
			team = { "crimson_crow", "limitless_frost", "venom_shade", "lotus_sage" },
			enemies = {
				"duskveil_smoke",
				{
					id = "duskveil_umbra",
					passive = {
						id = "tale_shadows",
						name = "Lost Shadows",
						text = "Vanishes at 60% and 30% HP: dodges, and loses his debuffs.",
						phases = {
							{
								below = 0.6,
								name = "Where Did I Go?",
								effects = { { op = "CLEANSE", count = 3 }, { op = "STATUS", status = "DODGE" } },
							},
							{
								below = 0.3,
								name = "Gone Again!",
								effects = {
									{ op = "STATUS", status = "DODGE" },
									{ op = "SHIELD", scale = "MAX_HP", mult = 0.12 },
								},
							},
						},
					},
				},
				"duskveil_twin",
			},
			hp = 0.64,
			atk = 1.418,
			before = {
				{ who = "duskveil_umbra", text = "I taught my shadows to disappear. Now they won't come back." },
				{ who = "crimson_crow", text = "Coming back is the hard part. I never learned it myself." },
				{
					who = "duskveil_umbra",
					text = "Then we practice. Shadows! Everybody! After the bird!",
					mood = "SHOUT",
				},
			},
			after = {
				{ who = "duskveil_umbra", text = "They're home! All of them! What did you tell them?" },
				{ who = "crimson_crow", text = "That dinner is ready. It works on almost everyone." },
			},
			epilogue = {
				{ who = "lotus_sage", text = "There you are, dear. I set a plate for you. I always do." },
				{ who = "crimson_crow", text = "Even when you thought I wasn't here?" },
				{ who = "lotus_sage", text = "Especially then." },
				{ who = "venom_shade", text = "Sit.", mood = "WHISPER" },
			},
		},
	},
}

return story
