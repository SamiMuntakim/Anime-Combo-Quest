--!strict
return {
	unit = "duskveil_trainee",
	name = "Pip",
	role = "Guards a gate that isn't there",
	after = "s2-10",
	idle = {
		"Halt! Papers, please! ...Oh, it's you. You may pass. You may ALWAYS pass.",
		"All quiet at the gate. There's no gate. So it's REALLY quiet.",
		"I practiced my serious face. Look. Can you tell, under the mask?",
	},
	talks = {
		{
			after = "s2-10",
			lines = {
				"Halt! Show me your papers!",
				{ "LEAD", "We live here, Pip." },
				"Oh, good! Me too, since this morning. Lord Umbra says that every town needs a guard.",
				"I'll guard the gate. I just have to find it first.",
			},
		},
		{
			after = "s3-10",
			lines = {
				"Forty-Three HAS papers! Forty-three of them! All stamped! I nearly cried!",
				{ "palebell_spirit", "I have the pink ones, too, if you'd like to see." },
				{ "duskveil_trainee", "There are PINK ones?", "WHISPER" },
			},
		},
		{
			after = "s4-10",
			lines = {
				"I have a case! Somebody ate Snooze's sandwich, and he was right next to it!",
				{ "railway_hunter", "I was watching it the whole time. With my eyes closed." },
				"I have three suspects. One of them is the clock.",
			},
		},
		{
			after = "s5-10",
			lines = {
				"The sandwich is gone AGAIN. I found a crumb. I put it in a bag. I wrote CRUMB on it.",
				"Then somebody ate the crumb.",
			},
		},
		{
			after = "s6-10",
			lines = {
				"Grandpa Ladle gave me a real piece of the Last Rampart. A gate! A real one!",
				{ "rampart_cook", "It's the bit with the hinge. Nobody was using it." },
				"I decided to leave it open. I asked everybody first. All of them said open.",
			},
		},
		{
			after = "s7-10",
			lines = {
				"I counted everybody who came through my gate today. Twelve.",
				{ "capeline_wallflower", "Thirteen." },
				{ "duskveil_trainee", "Who SAID that?", "SHAKE" },
			},
		},
		{
			after = "s8-10",
			lines = {
				"I hid behind the clock all night to catch the sandwich thief.",
				"Snooze sat up, still asleep. He ate his own sandwich. He said yum. He lay down again.",
				"I haven't told him. He's so proud of the hunt.",
			},
		},
		{
			after = "s9-10",
			lines = {
				"The gate stays open day and night now. In case a small paper somebody comes back.",
				"I don't need to see any papers. I'd know those corners anywhere.",
			},
		},
		{
			after = "s10-10",
			lines = {
				"The Editor came by. I said: halt, papers, please!",
				"The Editor gave me a blank one, and a pencil. And said: draw anything you like.",
				"I drew a gate. It's open. It's the best paper I've ever seen.",
			},
		},
	},
	errands = {
		{
			id = "errand_pip_1",
			after = "s2-10",
			text = "Win Stage 2-1, Forest Gate",
			goal = { win = { stage = "s2-01" }, target = 1 },
			ask = {
				"I need a gate to guard. The village has a spare one. Behind the other trainees.",
				"You'd have to ask them first. With kicks. They only understand kicks before lunch.",
			},
			thanks = {
				"They said no? But politely? That's all right. I'll guard the idea of a gate.",
				"It's lighter to carry.",
			},
			reward = { GOLD = 400, UNIT_XP = 100 },
		},
		{
			id = "errand_pip_2",
			after = "s3-04",
			text = "Win 2 battles where Crimson Crow chases after Orange Fox Ninja",
			goal = { win = { link = { "orange_fox_ninja", "crimson_crow" } }, target = 2 },
			ask = {
				"I'm learning to jump in at the right moment. I always jump in at lunch.",
				"The Fox's clones lift people up a little, and then Crimson Crow goes WHOOSH.",
				"Can you do that one twice? Slowly? I'll draw little arrows.",
			},
			thanks = {
				"I got it all down! First here, then here, then WHOOSH. Then I fell off the bench.",
				"Old Cleaver says the falling is part of it.",
			},
			reward = { GOLD = 600, UNIT_XP = 150 },
		},
		{
			id = "errand_pip_3",
			after = "s4-10",
			text = "Win 5 battles within 5 rounds",
			goal = { count = "QUICK_WINS", target = 5 },
			ask = {
				"To catch a sandwich thief you have to be FAST. Faster than a sandwich!",
				"Show me fast. Five quick fights. I'll time you with the train clock.",
				{ "LEAD", "The train clock always says midnight." },
				{ "duskveil_trainee", "So you'll be VERY fast!" },
			},
			thanks = {
				"Zero minutes! All five times! That has to be a record!",
				"I'm hot on the trail now. There's mustard on it.",
			},
			reward = { GOLD = 900, UNIT_XP = 200, GEAR_ORE = 20 },
		},
		{
			id = "errand_pip_4",
			after = "s6-10",
			text = "Win Hard Mode 2-1, Forest Gate",
			goal = { win = { stage = "h2-01" }, target = 1 },
			flag = "HARD_MODE",
			ask = {
				"I wrote to the other trainees that I have a REAL gate now. They don't believe me.",
				"Go there once more, on their very best day, and bring them the news. Loudly!",
			},
			thanks = {
				"They want to come and see it! All of them! I have to polish the hinge!",
				{ "rampart_cook", "I'll put on a bigger pot, then." },
			},
			reward = { GOLD = 1300, UNIT_XP = 300, GEAR_ORE = 30 },
		},
		{
			id = "errand_pip_5",
			after = "s8-10",
			text = "Win Stage 2-10, Lord Umbra, with a FIRE hero",
			goal = { win = { stage = "s2-10", element = "FIRE" }, target = 1 },
			ask = {
				"Today I ask Lord Umbra if I'm still a trainee. But I'm so nervous that I squeak.",
				"Could you go in first and cheer him up? Bring somebody with FIRE. He likes it bright now.",
			},
			thanks = {
				"He said that a guard who leaves the gate open has understood everything.",
				"He took the TRAINEE badge off. I'm just Pip now. Gatekeeper Pip!",
				"I had a second badge made. For whoever helped me. Halt! It's you!",
			},
			reward = { GOLD = 1700, UNIT_XP = 400, AWAKEN_MAT = 10 },
		},
	},
	title = {
		id = "title_town_pip",
		name = "May Always Pass",
		text = "A bamboo-green nameplate with an open gate. Papers? Not you!",
		color = { 130, 205, 130 },
	},
}
