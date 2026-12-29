--!strict
-- Orange Fox Ninja and the clone who didn't want to go poof.

local Types = require("./Types")

local story: Types.Draft = {
	name = "One Too Many",
	bio = "Orange Fox Ninja never gives up, never sits still and never knows exactly how many of him there "
		.. "are. The clones are supposed to go poof when the work is done. All of them are hungry.",
	title = { name = "The Real One", text = "A loud orange nameplate. Accept no copies.", color = { 255, 150, 60 } },
	episodes = {
		{
			name = "Hands Up If You're Me",
			text = "The guards want to know which one is real. So does he.",
			place = "VILLAGE",
			team = { "orange_fox_ninja", "gale_ronin", "lightning_avenger", "lotus_sage" },
			enemies = { "duskveil_trainee", "duskveil_trainee", "duskveil_trainee", "duskveil_smoke" },
			hp = 0.983,
			atk = 2.501,
			field = {
				id = "tale_crowd",
				name = "Clones All Over",
				text = "So many feet! Everyone can chase twice in one chain.",
				chases = 2,
			},
			before = {
				{ who = "duskveil_trainee", text = "Halt! Which one of you is the real one?" },
				{ who = "orange_fox_ninja", text = "Me! No, him. Wait. Everybody, hands up if you're me!" },
				{ who = "duskveil_trainee", text = "That's... eleven hands. Why is it an odd number?" },
				{ who = "lightning_avenger", text = "It's like this every morning." },
			},
			after = {
				{ who = "orange_fox_ninja", text = "Good job, clones! Poof!" },
				{ who = "lightning_avenger", text = "One of them is still here. He's washing the dishes." },
			},
		},
		{
			name = "The One Who Stayed",
			text = "One clone won't go poof. He likes it here, and he can cook.",
			place = "TOWN",
			team = { "cherry_blossom_medic", "orange_fox_ninja", "gale_ronin", "tidebreaker" },
			enemies = { "duskveil_twin", "duskveil_sealer", "duskveil_twin", "duskveil_twin" },
			hp = 1.81,
			atk = 1.452,
			before = {
				{ who = "orange_fox_ninja", text = "You were supposed to go poof a week ago!" },
				{ who = "orange_fox_ninja", side = "RIGHT", text = "I know. But I like it here. I learned to cook!" },
				{ who = "cherry_blossom_medic", text = "The clone also cleans his room. Just saying." },
				{ who = "duskveil_twin", text = "A spare copy? We collect those! Hand him over!", mood = "SHOUT" },
			},
			after = {
				{ who = "orange_fox_ninja", side = "RIGHT", text = "You fought all of them for me? I'm only a copy." },
				{ who = "orange_fox_ninja", text = "You're ME, silly. What was I going to do, leave me behind?" },
			},
		},
		{
			name = "Count How Often",
			text = "The clone is fading. The flower that helps grows behind Boulder's gate.",
			place = "VILLAGE",
			tint = { 235, 215, 235 },
			music = "tense",
			team = { "orange_fox_ninja", "shrine_tyrant", "gale_ronin", "lotus_sage" },
			hurt = { orange_fox_ninja = 0.5 },
			enemies = {
				{
					id = "duskveil_boulder",
					hp = 1.4,
					passive = {
						id = "tale_count",
						name = "Keeps Count",
						text = "No single hit takes more than an eighth of his HP. Sits down on you at half.",
						damageCap = 0.125,
						phases = {
							{
								below = 0.5,
								name = "Stay Down Already!",
								effects = {
									{ op = "SHIELD", scale = "MAX_HP", mult = 0.12 },
									{ op = "STATUS", status = "ATTACK_UP", amount = 0.15 },
								},
							},
						},
					},
				},
				"duskveil_twin",
				"duskveil_thorn",
			},
			hp = 1.64,
			atk = 1.7,
			before = {
				{
					who = "orange_fox_ninja",
					side = "RIGHT",
					text = "I'm getting a bit see-through. It's fine. Clones do that.",
				},
				{ who = "orange_fox_ninja", text = "No way! Lotus says there's a flower for that, behind this gate." },
				{ who = "duskveil_boulder", text = "Nobody passes. I have knocked down stronger ninjas than you." },
				{ who = "orange_fox_ninja", text = "Great! Count how often I get back up!", mood = "SHOUT" },
			},
			after = {
				{
					who = "duskveil_boulder",
					text = "Nine. You got up nine times. Take the flower. And please lie down.",
				},
				{ who = "orange_fox_ninja", text = "Later!" },
			},
			epilogue = {
				{ who = "orange_fox_ninja", side = "RIGHT", text = "I feel great! So, what do I do now?" },
				{ who = "orange_fox_ninja", text = "Go and see the world! At least one of us should." },
				{ who = "orange_fox_ninja", side = "RIGHT", text = "I'll write! But you know our handwriting." },
				{ who = "lightning_avenger", text = "Two of them. For good. I need to sit down." },
			},
		},
	},
}

return story
