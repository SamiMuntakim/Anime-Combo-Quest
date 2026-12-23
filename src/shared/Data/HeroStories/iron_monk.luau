--!strict
-- Iron Monk keeps every promise, also the silly ones.

local Types = require("./Types")

local story: Types.Draft = {
	name = "A Vow Is a Vow",
	bio = "Iron Monk has never broken a promise. Somebody once asked him to hold a door, and he held it "
		.. "for two days. He is calm, kind and very hard to move, so be careful what you ask him.",
	title = {
		name = "Rock Solid",
		text = "A stone-blue nameplate. It said it would stay, so it stays.",
		color = { 140, 175, 215 },
	},
	episodes = {
		{
			name = "Hold This",
			text = "Kip asked him to hold a rope for one second. That was yesterday.",
			place = "HARBOR",
			team = { "iron_monk", "yellow_flash", "crimson_crow", "lotus_sage" },
			enemies = { "redwake_brute", "redwake_deckhand", "redwake_corsair" },
			hp = 1.69,
			atk = 1.437,
			before = {
				{
					who = "redwake_deckhand",
					text = "You're still holding my rope? I said one second. That was yesterday!",
				},
				{ who = "iron_monk", text = "I said I would hold it. So I held it." },
				{ who = "lotus_sage", text = "He does this. Last spring he held an umbrella until summer." },
				{
					who = "redwake_brute",
					text = "That rope belongs to our anchor! Let go, or we make you!",
					mood = "SHOUT",
				},
			},
			after = {
				{ who = "iron_monk", text = "Here is your rope. You only had to ask for it back." },
				{ who = "redwake_deckhand", text = "Oh. Sorry. You held it really well, though." },
			},
		},
		{
			name = "Soup Duty",
			text = "He promised Lotus to guard the soup, and Venom a quiet night.",
			place = "TOWN",
			tint = { 215, 215, 245 },
			team = { "iron_monk", "shrine_tyrant", "venom_shade", "lotus_sage" },
			enemies = { "redwake_marksman", "redwake_brute", "redwake_marksman", "redwake_guard" },
			hp = 1.14,
			atk = 1.636,
			field = {
				id = "tale_soup",
				name = "Hot Soup",
				text = "Every 2nd round, the weakest on each side sneaks a sip and heals.",
				pulses = {
					{
						every = 2,
						on = "LOWEST_EACH",
						name = "Slurp!",
						effects = { { op = "HEAL", scale = "MAX_HP", mult = 0.1 } },
					},
				},
			},
			before = {
				{ who = "iron_monk", text = "I promised Lotus to guard this soup, and Venom a quiet night." },
				{ who = "venom_shade", text = "Shh.", mood = "WHISPER" },
				{ who = "redwake_marksman", text = "SOUP! Everybody, bring the cannons!", mood = "SHOUT" },
				{ who = "iron_monk", text = "Please do not shout near the soup." },
			},
			after = {
				{ who = "venom_shade", text = "Very quiet. I only heard four explosions.", mood = "WHISPER" },
				{ who = "iron_monk", text = "The soup is safe. One carrot rolled away. I will tell Lotus myself." },
			},
		},
		{
			name = "The Gate and the Letter",
			text = "Boulder promised to let nobody in. Iron Monk promised to go in.",
			place = "VILLAGE",
			team = { "iron_monk", "cherry_blossom_medic", "crimson_crow", "shrine_tyrant" },
			enemies = {
				{
					id = "duskveil_boulder",
					hp = 1.3,
					passive = {
						id = "tale_gate",
						name = "Also a Promise",
						text = "Stands in front of the others. Digs in at half HP.",
						protects = { share = 0.3 },
						phases = {
							{
								below = 0.5,
								name = "I Will Not Move!",
								effects = {
									{ op = "SHIELD", scale = "MAX_HP", mult = 0.2 },
									{ op = "TAUNT", duration = 2 },
								},
							},
						},
					},
				},
				"duskveil_smoke",
				"duskveil_thorn",
				"duskveil_medic",
			},
			hp = 0.7,
			atk = 2.265,
			before = {
				{ who = "duskveil_boulder", text = "I promised that nobody gets through this gate." },
				{ who = "iron_monk", text = "I promised to bring this letter through this gate." },
				{ who = "duskveil_boulder", text = "Then one of us breaks a promise today." },
				{ who = "iron_monk", text = "No. I will push, and you will be very brave about it." },
			},
			after = {
				{ who = "duskveil_boulder", text = "You didn't go through the gate. You moved the whole gate." },
				{ who = "iron_monk", text = "So nobody got through it. Your promise is fine." },
			},
			epilogue = {
				{ who = "duskveil_boulder", text = "And the letter? Who is it for?" },
				{ who = "iron_monk", text = "For you. I promised to write if I ever met someone like me." },
				{ who = "duskveil_boulder", text = "Nobody ever writes to a gatekeeper.", mood = "SHAKE" },
				{ who = "iron_monk", text = "I will come again next year. That is a promise." },
			},
		},
	},
}

return story
