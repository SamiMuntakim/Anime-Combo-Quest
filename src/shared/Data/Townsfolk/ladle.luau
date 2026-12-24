--!strict
return {
	unit = "rampart_cook",
	name = "Grandpa Ladle",
	role = "Soup. For everybody",
	after = "s6-10",
	idle = {
		"Hungry? Of course you are. Sit, sit!",
		"The secret of good soup? One more bowl than you have people.",
		"Don't thank me. Bring back the spoon.",
	},
	talks = {
		{
			after = "s6-10",
			lines = {
				"The gate is shut up there, and it's quiet. A quiet kitchen is no good for me.",
				"So I took the biggest pot and walked. Everybody here looks like they need soup.",
				{ "LEAD", "We lost a Link, Grandpa." },
				"I know. That's what the big bowl is for.",
			},
		},
		{
			after = "s7-10",
			lines = {
				"Holdfast wrote to me! He says that the light in the sky is very handsome.",
				"He also says that he eats out of his helmet now. Somebody still has his bowl.",
				{ "LEAD", "We'll bring it back. We promised." },
			},
		},
		{
			after = "s8-10",
			lines = {
				{ "cloudpeak_caller", "HE STIRS TO THE LEFT! HE STIRS TO THE RIGHT! THE CROWD GOES WILD!", "SHOUT" },
				"Sixty years I've made soup, and it took a loud one like that to tell me it's a sport.",
			},
		},
		{
			after = "s9-10",
			lines = {
				"I made a bowl without steam. Cold, with a lid. For the bird.",
				"It's been standing on the ledge for three days. I make a fresh one every morning.",
			},
		},
		{
			after = "s10-10",
			lines = {
				"Holdfast has his bowl back! He came all the way here just to show me.",
				"I filled it. He ate it. He asked for more. Best day on any wall, ever.",
			},
		},
	},
	errands = {
		{
			id = "errand_ladle_1",
			after = "s6-10",
			text = "Win Stage 6-4, Soup O'Clock",
			goal = { win = { stage = "s6-04" }, target = 1 },
			ask = {
				"I left my second-best ladle hanging over the stove. The best one is me.",
				"Would you get it? Wally may stand in the way. He's a wall. He means well.",
			},
			thanks = {
				"There it is! Still warm! Did you eat up there?",
				{ "LEAD", "They made us." },
				"Good. They were raised right.",
			},
			reward = { GOLD = 1300, UNIT_XP = 300 },
		},
		{
			id = "errand_ladle_2",
			after = "s7-05",
			text = "Win 3 battles with a FIRE hero in your team",
			goal = { win = { element = "FIRE" }, target = 3 },
			ask = {
				"The pot went out. Soot from the train offered to help. The pot nearly took off.",
				"I need a nice, quiet flame. Go for a walk with somebody of FIRE and find out how.",
			},
			thanks = {
				"So the trick is to warm it, and not to win against it. That's good advice for people, too.",
				"Here, taste. No, with bread!",
			},
			reward = { GOLD = 1500, UNIT_XP = 350 },
		},
		{
			id = "errand_ladle_3",
			after = "s8-06",
			text = "Win Stage 8-6, Snack Break",
			goal = { win = { stage = "s8-06" }, target = 1 },
			ask = {
				"They sell dumplings on that mountain. With a FOLD in them. I have to know how it's done.",
				"Don't steal the recipe. Just win, say something nice, and look at their hands.",
			},
			thanks = {
				"Eighteen folds! In ONE dumpling! That bird of yours would faint!",
				"I made some. They look like socks. But they taste like dumplings.",
			},
			reward = { GOLD = 1700, UNIT_XP = 400, GEAR_ORE = 40 },
		},
		{
			id = "errand_ladle_4",
			after = "s10-06",
			text = "Win Stage 10-6, Lunch In The Margins, with nobody knocked out",
			goal = { win = { stage = "s10-06", flawless = true }, target = 1 },
			ask = {
				"The Editor hasn't had a warm meal in ten worlds. TEN. Sandwiches, standing up!",
				"There's a picnic at the edge of the page. Get everybody there safely. I'll bring the pot.",
			},
			thanks = {
				"Somebody left an empty bowl by my pot last night. And a note, very neat.",
				"It says: thank you, it was not too loud at all. I'm going to frame it.",
				"And this is yours. You carried more bowls than anyone.",
			},
			reward = { GOLD = 2500, UNIT_XP = 600, AWAKEN_MAT = 15 },
		},
	},
	title = {
		id = "title_town_ladle",
		name = "One More Bowl",
		text = "A warm orange nameplate. It smells a little of soup.",
		color = { 245, 160, 85 },
	},
}
