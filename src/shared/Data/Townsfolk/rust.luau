--!strict
return {
	unit = "eclipse_rust",
	name = "Sir Rust",
	role = "Knight, now with a library",
	after = "s9-10",
	idle = {
		"Welcome. You may borrow three books and one candle.",
		"I am on page forty. Do not tell me how it ends. I have waited three hundred years.",
		"Creak. Pardon me. That was the knee, not the floor.",
	},
	talks = {
		{
			after = "s9-10",
			lines = {
				"I guarded a door for three hundred years, and behind it were BOOKS.",
				"So I have put my books where no door is. Anybody may come in. There is no in.",
				{ "LEAD", "Did you bring all of them?" },
				"Only the good ones. I have been back eleven times. They are all good ones.",
			},
		},
		{
			after = "s10-10",
			lines = {
				"The Last King sent a book. He wrote it himself, with a black crayon.",
				"It has a second half now. I read it standing up, so that I would not cry in my armor.",
				"One rusts, you see.",
			},
		},
	},
	errands = {
		{
			id = "errand_rust_1",
			after = "s9-10",
			text = "Win Stage 9-8, The King's Library",
			goal = { win = { stage = "s9-08" }, target = 1 },
			ask = {
				"I have forgotten a bookmark. It is in a very large book, on a very high shelf.",
				"The crows think that it is theirs. Kindly explain it to them. With a team.",
			},
			thanks = {
				"My bookmark! It is a pressed flower. I picked it on my first day at the door.",
				"I thought I would be there for a week.",
			},
			reward = { GOLD = 2000, UNIT_XP = 500 },
		},
		{
			id = "errand_rust_2",
			after = "s9-10",
			text = "Upgrade your gear 5 times",
			goal = { count = "GEAR_UPGRADED", target = 5 },
			ask = {
				"My armor falls off when I sneeze. I have been told that one can look after such things.",
				"Would you show me, on yours? Five times. I am a slow learner, but a patient one.",
			},
			thanks = {
				"With OIL? One puts oil on it? In three hundred years, nobody has mentioned oil!",
				"I moved my left arm this morning, and no birds flew up!",
			},
			reward = { GOLD = 2000, UNIT_XP = 500, GEAR_ORE = 60 },
		},
		{
			id = "errand_rust_3",
			after = "s10-10",
			text = "Win Stage 9-10, The Last King, with a LIGHT hero",
			goal = { win = { stage = "s9-10", element = "LIGHT" }, target = 1 },
			ask = {
				"His Majesty would like some visitors who are not sad. He has written to me. Twice!",
				"Take a friend of LIGHT along, and fight him properly. He has a next page now. He likes it.",
			},
			thanks = {
				"He writes that it was the best evening since the sun went out. He underlined it!",
				"I have guarded many things. A door, mostly. I would like to guard this town.",
				"And I dub you... one moment, the knee... I dub you Friend of the Library.",
			},
			reward = { GOLD = 2500, UNIT_XP = 600, AWAKEN_MAT = 15 },
		},
	},
	title = {
		id = "title_town_rust",
		name = "Friend of the Library",
		text = "A rust-red nameplate with a pressed flower between the pages.",
		color = { 214, 120, 84 },
	},
}
