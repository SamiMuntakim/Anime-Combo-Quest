--!strict
return {
	unit = "CREASE",
	name = "Crease",
	role = "Paper crane, town guide",
	after = "s1-03",
	away = { from = "s9-09", to = "s10-10" },
	idle = {
		"I'm not hiding from the wind. I'm just very interested in this lamp.",
		"If you see scissors, whistle twice. If you see rain, whistle louder.",
		"I counted my corners again. Still all there!",
	},
	talks = {
		{
			after = "s1-03",
			lines = {
				"This is the plaza! People can live here again, once their worlds are joined up.",
				"Right now it's mostly you, me and this lamp. I like the lamp.",
				"Help people, and the town will fill up. Just come and tap anyone who waves.",
			},
		},
		{
			after = "s1-10",
			lines = {
				"Look, the first one moved in! Doc Brine! With a barrel! Full of... oh. Water.",
				"I'll wave from up here. It's a very nice view, and it's very dry.",
			},
		},
		{
			after = "s2-10",
			lines = {
				"Pip asked for my papers again. I pointed at all of me. Pip wrote down: fine.",
				{ "duskveil_trainee", "It's a very good system!" },
			},
		},
		{
			after = "s3-10",
			lines = {
				"Forty-Three is standing in a queue down there. I looked. There's nothing at the front.",
				"I almost joined it. It looked so organized.",
			},
		},
		{
			after = "s4-10",
			lines = {
				"There's a train clock in town now. It always says midnight. It's right once a day!",
				"Shh, though. Snooze is on guard. You can tell by the snoring.",
			},
		},
		{
			after = "s5-10",
			lines = {
				"The Editor talked to us. Politely! I don't like it when scary people say please.",
				"I sat very still all night. Then I noticed I was guarding the wrong end of the lamp.",
			},
		},
		{
			after = "s6-10",
			lines = {
				{ "CREASE", "I keep thinking about the Link we lost. I counted them again. Five.", "WHISPER" },
				"Ladle put a bowl of steam next to me. For company. I went curly. It was nice.",
			},
		},
		{
			after = "s7-10",
			lines = {
				"Seven Links! Seven! I flew a loop! I hit the lamp, but I flew a loop!",
				"Somebody clapped, and I can't find out who. There was nobody there.",
				{ "capeline_wallflower", "That was me. Hi." },
			},
		},
		{
			after = "s8-10",
			lines = {
				"Lou shouted my landing score to the whole town. Two out of ten. Two!",
				"My oldest fold itches again. It started when Zenith said that the Editor used to draw.",
			},
		},
		{
			after = "s10-10",
			lines = {
				"I'm back! Did the lamp miss me? Did YOU miss me?",
				"I'm a letter, you know. I always thought that letters had to go somewhere.",
				"But it turns out that a letter can also just come home.",
			},
		},
	},
	errands = {
		{
			id = "errand_crease_1",
			after = "s1-03",
			text = "Trigger 15 chases",
			goal = { count = "CHASES_TRIGGERED", target = 15 },
			ask = {
				"Do you want to see the town's heart beat? It beats every time one hero follows another!",
				"Could you make a few chases? Fifteen would be lovely. I'll count on my wings.",
				{ "LEAD", "You have two wings." },
			},
			thanks = {
				"Fifteen! I ran out of wings and used the bricks.",
				"See how the lanterns got brighter? That was you.",
			},
			reward = { GOLD = 200, UNIT_XP = 50 },
		},
		{
			id = "errand_crease_2",
			after = "s1-06",
			text = "Win 2 battles where Orange Fox Ninja chases after Tidebreaker",
			goal = { win = { link = { "tidebreaker", "orange_fox_ninja" } }, target = 2 },
			ask = {
				"Here's a secret. Tidebreaker's Attack knocks people BACK. Orange Fox Ninja loves that!",
				"Put the two of them in one team and throw a punch. Then watch who comes flying after it!",
			},
			thanks = {
				"Whoosh, and then whoosh again! Nobody even had to tell them.",
				"Every hero has a favorite moment to jump in. Finding it is the best game there is.",
			},
			reward = { GOLD = 300, UNIT_XP = 50, GEAR_ORE = 10 },
		},
		{
			id = "errand_crease_3",
			after = "s2-04",
			text = "Win 2 battles with a 12-hit chain",
			goal = { win = { combo = 12 }, target = 2 },
			ask = {
				"I want to fold a paper chain for the whole street. But I need to know how long it is.",
				"Could you show me a really long one? Twelve hits! Twice, in case I blink.",
			},
			thanks = {
				"I blinked. Both times. But I heard it, and it sounded LONG.",
				"I made you something. It's a title. It can't get wet, I checked.",
			},
			reward = { GOLD = 500, UNIT_XP = 100, AWAKEN_MAT = 5 },
		},
	},
	title = {
		id = "title_town_crease",
		name = "Friend of the Crane",
		text = "A paper-white nameplate with very neat corners.",
		color = { 236, 232, 214 },
	},
}
