--!strict
return {
	unit = "capeline_wallflower",
	name = "Wallflower",
	role = "Invisible hero. Hi",
	after = "s7-10",
	idle = {
		"You found me! That's one for you, and two hundred for me.",
		"I'm standing right here. A bit to the left. There.",
		"Being invisible is great. You hear all the nice things people say about you.",
	},
	talks = {
		{
			after = "s7-10",
			lines = {
				"You waved at me again! That makes three times. I keep a list.",
				"I put up a washing line. Now people can tell that somebody lives here.",
				{ "duskveil_trainee", "Those capes are FLOATING!" },
				"I'm carrying them, Pip.",
			},
		},
		{
			after = "s8-10",
			lines = {
				"Lou can see me! Lou sees everybody! I got a whole minute of cheering, all for me.",
				{ "cloudpeak_caller", "AND THERE'S NOBODY LIKE THIS NOBODY!", "SHOUT" },
				"It's the nicest thing anyone ever shouted at me.",
			},
		},
		{
			after = "s9-10",
			lines = {
				"I sit under the lamp in the evening, so that it isn't so empty.",
				"Crease always looked twice for me. So now I look twice for Crease.",
			},
		},
		{
			after = "s10-10",
			lines = {
				"There's a man at the back of the plaza whom nobody ever notices. His name is Bob.",
				{ "blank_extra", "You SAW me?" },
				"I see everybody who isn't seen. We've started a club. It meets right behind you.",
			},
		},
	},
	errands = {
		{
			id = "errand_wallflower_1",
			after = "s7-10",
			text = "Win Stage 7-8, Class Photo",
			goal = { win = { stage = "s7-08" }, target = 1 },
			ask = {
				"We took the class photo again. I jumped, I waved, I held up a sign.",
				"Could you go and look if I'm on it this time? Look twice, please.",
			},
			thanks = {
				"There's a sign floating in the back row? And it says HELLO? That's me! That's ME!",
				"I'm going to send it to my mom.",
			},
			reward = { GOLD = 1500, UNIT_XP = 350 },
		},
		{
			id = "errand_wallflower_2",
			after = "s8-02",
			text = "Finish a Hero Story, all three episodes",
			goal = { best = "HERO_STORIES", target = 1 },
			flag = "HERO_STORIES",
			ask = {
				"Everybody knows what heroes do. Hardly anybody asks who they are.",
				"Every hero of yours has a small story of their own. Would you see one through to the end?",
			},
			thanks = {
				"See? Everyone has a part that nobody sees. I'd know.",
				"It's always the best part, too.",
			},
			reward = { GOLD = 1700, UNIT_XP = 400, GEAR_ORE = 40 },
		},
		{
			id = "errand_wallflower_3",
			after = "s10-03",
			text = "Win Stage 7-9, The Top Five, with nobody knocked out",
			goal = { win = { stage = "s7-09", flawless = true }, target = 1 },
			ask = {
				"When the lights go out, we hold hands. That was my idea. Nobody knows that it was mine.",
				"The Top Five still say that they don't need it. Show them a team that never lets go?",
			},
			thanks = {
				"They hold hands now! On the front page! And I'm in the picture. The gap, that's me.",
				"I think I'd like to be seen a little more. Only by friends. Let's start with you.",
			},
			reward = { GOLD = 2500, UNIT_XP = 600, AWAKEN_MAT = 15 },
		},
	},
	title = {
		id = "title_town_wallflower",
		name = "Looks Twice",
		text = "A pale rose nameplate that is a little see-through at the edges.",
		color = { 232, 170, 200 },
	},
}
