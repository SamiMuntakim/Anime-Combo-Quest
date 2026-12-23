--!strict
return {
	unit = "railway_hunter",
	name = "Snooze",
	role = "Night watch, mostly asleep",
	after = "s4-10",
	idle = {
		"Zzz... I'm awake... zzz... I saw everything...",
		"Did I miss anything? Don't tell me. I'll dream about it.",
		"A good hunter never sleeps. A great hunter does it anyway.",
	},
	talks = {
		{
			after = "s4-10",
			lines = {
				"The train found its morning, so now it doesn't need a night hunter any more.",
				"I'll keep watch here. Nothing gets past this bench. Somebody put a clock next to it, too!",
				{ "railway_hunter", "Has anyone seen my sandwich?", "WHISPER" },
			},
		},
		{
			after = "s5-10",
			lines = {
				"Pemberton tried a wake-up spell on me. It worked!",
				{ "LEAD", "You look very asleep." },
				"The BENCH woke up. It walked to the lamp. I was still on it.",
			},
		},
		{
			after = "s6-10",
			lines = {
				"Ladle put me next to the pot because it's warm there. Best guard post I've ever had.",
				{ "rampart_cook", "He fell asleep in the soup. I called it a special." },
			},
		},
		{
			after = "s8-10",
			lines = {
				{ "cloudpeak_caller", "SNOOZE TURNS OVER! LEFT SIDE! OH, WHAT A MOVE!", "SHOUT" },
				"I got a medal for napping. I'm the champion of this whole plaza.",
				"I also dreamed about my sandwich. It was delicious. It felt so real.",
			},
		},
		{
			after = "s9-10",
			lines = {
				"I tried to stay up last night. In case a paper bird flies by in the dark.",
				"I managed eleven minutes. That's my new record. Tonight I'll try for twelve.",
			},
		},
		{
			after = "s10-10",
			lines = {
				"I solved it! The sandwich! I put flour on the bench, and there were footprints. Mine!",
				{ "duskveil_trainee", "You... you worked it out by yourself?" },
				"I was the monster all along! And I caught me! Best hunt of my life!",
			},
		},
	},
	errands = {
		{
			id = "errand_snooze_1",
			after = "s4-10",
			text = "Win Stage 4-3, Let Them Sleep",
			goal = { win = { stage = "s4-03" }, target = 1 },
			ask = {
				"I left my pillow on the train. The good one. With the ducks.",
				"The other hunters are napping on it. Be quiet, and... zzz... be careful of the...",
			},
			thanks = {
				"My pillow! With the ducks! Did anybody wake up?",
				{ "LEAD", "Everybody woke up." },
				"Sounds about right.",
			},
			reward = { GOLD = 900, UNIT_XP = 200 },
		},
		{
			id = "errand_snooze_2",
			after = "s5-05",
			text = "Win a Combo Trial",
			goal = { count = "TRIAL_WINS", target = 1 },
			flag = "COMBO_TRIALS",
			ask = {
				"I had a dream with a puzzle in it. Three heroes, one kick, and everybody has to join in.",
				"I woke up before the end. The Combo Trials have puzzles like that. Solve one for me?",
			},
			thanks = {
				"So THAT'S how it goes. The last one goes first! I can stop dreaming about it now.",
				"I had a new dream anyway. It's about ducks.",
			},
			reward = { GOLD = 1000, UNIT_XP = 250 },
		},
		{
			id = "errand_snooze_3",
			after = "s6-05",
			text = "Win Stage 1-9, Last Watch, within 3 rounds",
			goal = { win = { stage = "s1-09", rounds = 3 }, target = 1 },
			ask = {
				"Cinder keeps the last watch at the harbor. All night, standing up, eyes OPEN. How?",
				"Go and see how it's done. But be quick, or you'll fall asleep, too. I'd come, but... zzz.",
			},
			thanks = {
				"Practice? That's the whole secret? He practices being AWAKE?",
				"I'll try it. Tomorrow. Right after my nap.",
			},
			reward = { GOLD = 1300, UNIT_XP = 300, GEAR_ORE = 30 },
		},
		{
			id = "errand_snooze_4",
			after = "s9-05",
			text = "Win Stage 4-9, The Darkest Hour, with nobody knocked out",
			goal = { win = { stage = "s4-09", flawless = true }, target = 1 },
			ask = {
				"There's one night I never made it through. The darkest hour, just before the sun comes up.",
				"If you get everybody through it, all of you, I'll believe that I can do it, too.",
			},
			thanks = {
				"I did it! I stayed up and saw the sunrise! It's PINK! Has it always been pink?",
				"Then I ate my sandwich. Awake! It tastes even better when you're there for it.",
			},
			reward = { GOLD = 2000, UNIT_XP = 500, AWAKEN_MAT = 10 },
		},
	},
	title = {
		id = "title_town_snooze",
		name = "Champion Napper",
		text = "A midnight-blue nameplate with a small moon. Zzz.",
		color = { 140, 150, 225 },
	},
}
