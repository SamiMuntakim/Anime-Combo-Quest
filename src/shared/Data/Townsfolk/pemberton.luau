--!strict
return {
	unit = "cursebound_smudge",
	name = "Pemberton",
	role = "Wizard. Nearly",
	after = "s5-10",
	idle = {
		"Abra... um. Cada... no. Hocus... soup?",
		"Don't stand there! That's where the spell lands. Or there. Or on me.",
		"PEMBERTON. It's on my suitcase, my hat and my left sock. I'm not losing it again.",
	},
	talks = {
		{
			after = "s5-10",
			lines = {
				"I've got my name back, my suitcase, and one hat! I'm going to be a wizard after all!",
				"The snack machine came along, too. It walked here by itself. That wasn't me. I think.",
				{ "LEAD", "There's tape over button E4." },
				{ "cursebound_smudge", "Leave the tape where it is.", "WHISPER" },
			},
		},
		{
			after = "s6-10",
			lines = {
				"I tried to magic the lost Link back. I got soup.",
				{ "rampart_cook", "It was good soup, though." },
				"I'll keep trying. Maybe soup is the first step.",
			},
		},
		{
			after = "s7-10",
			lines = {
				"I made somebody invisible! I said the words, and there was nobody there!",
				{ "capeline_wallflower", "I was like that before." },
				"Oh. Well, you did it very well.",
			},
		},
		{
			after = "s8-10",
			lines = {
				"Granny Plum's twins asked for a card trick. I turned all the cards into biscuits.",
				"They clapped for ten minutes. Nobody has ever clapped for me on purpose before!",
			},
		},
		{
			after = "s9-10",
			lines = {
				"Sir Rust found me a spell book in his library. The first page only says: sit down.",
				{ "eclipse_rust", "The second page says: have some tea. It is a wise book." },
			},
		},
		{
			after = "s10-10",
			lines = {
				"I asked the Editor to draw me taller. The Editor said I wasn't the wrong size.",
				"Then I got my name written on a card. In INK. The neat kind. No line through it!",
			},
		},
	},
	errands = {
		{
			id = "errand_pemberton_1",
			after = "s5-10",
			text = "Win Stage 5-6, Button E4",
			goal = { win = { stage = "s5-06" }, target = 1 },
			ask = {
				"The snack machine is homesick. It hums the school song at night. In F, for FRIES.",
				"Could you go to its old corner and tell Clunk that it's doing fine?",
			},
			thanks = {
				"It stopped humming! And it gave me a free toffee. And then forty more. HELP.",
				"No, no, it's fine. It's happy. I'm just very sticky.",
			},
			reward = { GOLD = 1100, UNIT_XP = 250 },
		},
		{
			id = "errand_pemberton_2",
			after = "s6-04",
			text = "Win 3 battles with a DARK hero in your team",
			goal = { win = { element = "DARK" }, target = 3 },
			ask = {
				"Real wizards wear black and look mysterious. I wore black, and I looked like a puddle.",
				"Take somebody DARK into three fights and tell me how they stand. Do they lean?",
			},
			thanks = {
				"They don't lean? They just stand there and like themselves? That's the trick?",
				"I tried it for a whole minute. It's harder than fire!",
			},
			reward = { GOLD = 1300, UNIT_XP = 300 },
		},
		{
			id = "errand_pemberton_3",
			after = "s7-07",
			text = "Awaken a unit once",
			goal = { count = "UNITS_AWAKENED", target = 1 },
			ask = {
				"I read that heroes can wake up. Not in the morning. INSIDE. With shards and lots of light.",
				"Would you do it once, while I take notes? I promise not to touch anything. Again.",
			},
			thanks = {
				"There was a glow, and then a hum, and then my hat flew off! That's REAL magic!",
				"And nobody even said any words. I wrote that down twice.",
			},
			reward = { GOLD = 1500, UNIT_XP = 350, GEAR_ORE = 40 },
		},
		{
			id = "errand_pemberton_4",
			after = "s9-02",
			text = "Win Stage 5-9, The Name Cellar, with nobody knocked out",
			goal = { win = { stage = "s5-09", flawless = true }, target = 1 },
			ask = {
				"The cellar where our names were locked up is empty. But I still dream about it.",
				"I want to go back once. And this time, everybody who goes in comes out again. Everybody!",
			},
			thanks = {
				"I shouted my name into the cellar, and it shouted back! PEMBERTON! Twice!",
				"I did one real spell today. I said the words, and I wasn't scared any more.",
				"Here. This is for my very first apprentice. That's you!",
			},
			reward = { GOLD = 2000, UNIT_XP = 500, AWAKEN_MAT = 10 },
		},
	},
	title = {
		id = "title_town_pemberton",
		name = "Wizard. Nearly",
		text = "An inky violet nameplate with a crooked star.",
		color = { 176, 130, 235 },
	},
}
