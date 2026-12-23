--!strict
return {
	unit = "cloudpeak_caller",
	name = "Lou",
	role = "Commentator. Of everything",
	after = "s8-10",
	idle = {
		"AND HERE THEY COME! LEFT FOOT! RIGHT FOOT! WHAT A WALK!",
		"A BIRD LANDS ON A LAMP! NO, WAIT! IT'S A LEAF! WHAT A LEAF!",
		"This is my quiet voice. THIS IS MY OTHER ONE!",
	},
	talks = {
		{
			after = "s8-10",
			lines = {
				{ "cloudpeak_caller", "HELLO, TOWN! I'M LOU, AND THIS IS THE PLAZA! A FULL HOUSE TODAY!", "SHOUT" },
				"The tournament is over, but nobody told my voice. So I brought the gong and came here.",
				{ "railway_hunter", "Zzz... five more minutes..." },
				{ "cloudpeak_caller", "FIVE MORE MINUTES, HE SAYS! INCREDIBLE!", "SHOUT" },
			},
		},
		{
			after = "s9-10",
			lines = {
				"Sir Rust asked me to be quiet near the library. So I commentate in a whisper now.",
				{ "cloudpeak_caller", "and he turns... the page... unbelievable, dear friends...", "WHISPER" },
				{ "eclipse_rust", "I must admit that it makes the book better." },
			},
		},
		{
			after = "s10-10",
			lines = {
				"The Editor asked me something. If a page can be loud and still be beautiful.",
				"I said... I said nothing! For the first time in my life! I just nodded!",
				{ "cloudpeak_caller", "THEN I RANG THE GONG!", "SHOUT" },
			},
		},
	},
	errands = {
		{
			id = "errand_lou_1",
			after = "s8-10",
			text = "Win 6 battles with a chain of 10 hits or more",
			goal = { count = "BIG_COMBO_WINS", target = 6 },
			ask = {
				"I NEED something to shout about! Yesterday I called a leaf. For an HOUR!",
				"Give me six fights with a big chain in them! Ten hits! I'll do the voice!",
			},
			thanks = {
				{
					"cloudpeak_caller",
					"TEN! AGAIN TEN! SIX TIMES! THEY CAN'T BE STOPPED! THEY WERE STOPPED BY LUNCH!",
					"SHOUT",
				},
				"Thank you. I feel so much better.",
			},
			reward = { GOLD = 1700, UNIT_XP = 400 },
		},
		{
			id = "errand_lou_2",
			after = "s9-03",
			text = "Win 3 battles with a chain of 16 hits or more",
			goal = { win = { combo = 16 }, target = 3 },
			ask = {
				"Psst. There's a number I've never been able to shout. It's a legend. It's sixteen.",
				"SIXTEEN HITS! In ONE chain! And then twice more, because nobody will believe me!",
			},
			thanks = {
				{ "cloudpeak_caller", "SIXTEEEEEEEEEEN!", "SHOUT" },
				"I shouted it so long that the gong got jealous.",
			},
			reward = { GOLD = 2000, UNIT_XP = 500, GEAR_ORE = 40 },
		},
		{
			id = "errand_lou_3",
			after = "s10-05",
			text = "Win Stage 8-10, Master Zenith",
			goal = { win = { stage = "s8-10" }, target = 1 },
			ask = {
				"I called every fight on that mountain, and I was never allowed to say who I cheer for!",
				"The rules say so. But there's nobody left to check. Fight Zenith once more. For fun!",
				{ "cloudpeak_caller", "And I'll say it. I'll finally say it.", "WHISPER" },
			},
			thanks = {
				{ "cloudpeak_caller", "MY FAVORITE TEAM! THAT'S THEM! RIGHT THERE! THAT'S MY TEAM!", "SHOUT" },
				"I've been holding that in since round one. Here. Wear it. LOUDLY!",
			},
			reward = { GOLD = 2500, UNIT_XP = 600, AWAKEN_MAT = 15 },
		},
	},
	title = {
		id = "title_town_lou",
		name = "LOU'S FAVORITE",
		text = "A golden nameplate that is best read out loud.",
		color = { 255, 205, 80 },
	},
}
