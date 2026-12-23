--!strict
return {
	unit = "blank_extra",
	name = "Bob",
	role = "Stands in the back",
	after = "s10-10",
	idle = {
		"Oh, hi! Were you looking for somebody behind me?",
		"I'm in the back of every picture of this town. Even the ones from before I came.",
		"Take your time. I'm really good at standing.",
	},
	talks = {
		{
			after = "s10-10",
			lines = {
				"You came to talk to ME? On purpose?",
				"The Editor gave me an easel. There's a picture of the whole town on it, half done.",
				{ "LEAD", "Who is that in the front, Bob?" },
				"That's... oh. That's me. I've never been in the front before.",
			},
		},
	},
	errands = {
		{
			id = "errand_bob_1",
			after = "s10-10",
			text = "Win Stage 10-3, No Doors In Town",
			goal = { win = { stage = "s10-03" }, target = 1 },
			ask = {
				"The town on my page still has no doors. I told them how doors work. They were amazed.",
				"Could you go and show them how to knock? You're good at knocking.",
			},
			thanks = {
				"They drew one! It leads to another door. And behind that one is a door!",
				"They're very happy. I think they've gone a bit too far.",
			},
			reward = { GOLD = 2500, UNIT_XP = 600 },
		},
		{
			id = "errand_bob_2",
			after = "s10-10",
			text = "Reach wave 40",
			goal = { best = "BEST_WAVE", target = 40 },
			ask = {
				"From the back, you see everybody go by. But nobody ever saw what's behind wave forty.",
				"If you go that far, would you look what's in the back there? It could be my cousin.",
			},
			thanks = {
				"Somebody was waving, all the way in the back? With a sandwich? That's him!",
				"He's called Bob, too. It saves time.",
			},
			reward = { GOLD = 2500, UNIT_XP = 600, GEAR_ORE = 60 },
		},
		{
			id = "errand_bob_3",
			after = "s10-10",
			text = "Win Stage 10-9, The Big Splash Page, with a 15-hit chain",
			goal = { win = { stage = "s10-09", combo = 15 }, target = 1 },
			ask = {
				"The picture of the town is nearly finished. It only needs one big splash in the middle.",
				"Get everybody in there and jump in together. Fifteen hits! I'll hold the brush.",
				{ "LEAD", "Are you coming with us?" },
				"Can I? In the FRONT?",
			},
			thanks = {
				"Look! All of us, on one page. Doc, Pip, the whole queue, even the sandwich.",
				"And I'm in the front. You're right next to me. I drew you a bit bigger, because it's true.",
				"I've still got the back to look after. But I know now that somebody turns around.",
			},
			reward = { GOLD = 3000, UNIT_XP = 700, AWAKEN_MAT = 20 },
		},
	},
	title = {
		id = "title_town_bob",
		name = "In The Front",
		text = "A pencil-gray nameplate, colored in at the edges.",
		color = { 200, 205, 212 },
	},
}
