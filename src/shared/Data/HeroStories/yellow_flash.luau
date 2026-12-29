--!strict
-- Yellow Flash is always early, and always alone when he gets there.

local Types = require("./Types")

local story: Types.Draft = {
	name = "Much Too Early",
	bio = "Yellow Flash has never been late. He has never been on time, either: he is always early, "
		.. "waiting there with snacks. He would love to know what it's like when somebody waits for him.",
	title = {
		name = "Already Here",
		text = "A bright gold nameplate. It was here before you.",
		color = { 255, 225, 90 },
	},
	episodes = {
		{
			name = "Ready, Set",
			text = "Vale wants a race to the lighthouse. It's over before it starts.",
			place = "HARBOR",
			team = { "yellow_flash", "cherry_blossom_medic", "tidebreaker", "iron_monk" },
			enemies = { "redwake_corsair", "redwake_deckhand", "redwake_corsair" },
			hp = 1.989,
			atk = 1.581,
			before = {
				{ who = "redwake_corsair", text = "First one to the lighthouse wins! Ready? Set..." },
				{ who = "yellow_flash", text = "I'm back. There's a lovely bench up there." },
				{ who = "redwake_corsair", text = "I didn't say GO yet!", mood = "SHOUT" },
				{ who = "tidebreaker", text = "Get used to it. He came to my birthday three days early." },
			},
			after = {
				{ who = "redwake_corsair", text = "How do you DO that?" },
				{ who = "yellow_flash", text = "I throw a knife first. Then I'm just where the knife is." },
			},
		},
		{
			name = "The Slow Lane",
			text = "Iron Monk carries a very tall cake. Yellow Flash has to walk.",
			place = "TOWN",
			team = { "iron_monk", "yellow_flash", "limitless_frost", "lotus_sage" },
			enemies = { "redwake_marksman", "redwake_viper", "redwake_brute", "redwake_marksman" },
			hp = 1.409,
			atk = 1.987,
			field = {
				id = "tale_cake",
				name = "Careful, Cake!",
				text = "Every 2nd round, the cake wobbles and your team huddles up: small Shields.",
				pulses = {
					{
						every = 2,
						on = "A",
						name = "It wobbles!",
						effects = { { op = "SHIELD", scale = "MAX_HP", mult = 0.04 } },
					},
				},
			},
			before = {
				{ who = "yellow_flash", text = "The party is behind that hill. I've been there twice already." },
				{ who = "iron_monk", text = "I walk slowly. The cake is tall." },
				{ who = "yellow_flash", text = "Take your time. I'm good at waiting. I do it all day." },
				{ who = "redwake_marksman", text = "CAKE!", mood = "SHOUT" },
			},
			after = {
				{ who = "iron_monk", text = "The cake is safe. You stood in front of it the whole time." },
				{ who = "yellow_flash", text = "I've never seen the middle of a road before. It's nice!" },
			},
		},
		{
			name = "Exactly One Hour",
			text = "The ninjas have to keep him busy for an hour. They won't say why.",
			place = "VILLAGE",
			tint = { 230, 220, 255 },
			team = { "yellow_flash", "gale_ronin", "limitless_frost", "cherry_blossom_medic" },
			enemies = {
				{ id = "duskveil_twin", hp = 0.7 },
				{
					id = "duskveil_twin",
					hp = 1.7,
					passive = {
						id = "tale_stall",
						name = "Paper Backup",
						text = "Once, folds a fallen copy back into shape. Beat this Echo first!",
						reviveAlly = { hp = 0.5 },
						phases = {
							{
								below = 0.5,
								name = "Only Half an Hour Left!",
								effects = { { op = "SHIELD", scale = "MAX_HP", mult = 0.15 } },
							},
						},
					},
				},
				{ id = "duskveil_twin", hp = 0.7 },
				{ id = "duskveil_twin", hp = 0.7 },
			},
			hp = 1.109,
			atk = 1.783,
			before = {
				{ who = "duskveil_twin", text = "Stop! You have to fight all of me. It takes exactly one hour." },
				{ who = "yellow_flash", text = "Why exactly an hour?" },
				{
					who = "duskveil_twin",
					text = "No reason! Nobody is blowing up balloons! Get him, me!",
					mood = "SHAKE",
				},
			},
			after = {
				{ who = "duskveil_twin", text = "Fifty-nine minutes. Close enough! You can go home now. Slowly!" },
				{ who = "yellow_flash", text = "Everyone is so strange today." },
			},
			epilogue = {
				{ who = "tidebreaker", text = "SURPRISE! Happy birthday!", mood = "SHOUT" },
				{ who = "yellow_flash", text = "You're all here. Before me." },
				{ who = "iron_monk", text = "We started last Tuesday." },
				{ who = "yellow_flash", text = "So this is what it's like. I could get used to it." },
			},
		},
	},
}

return story
