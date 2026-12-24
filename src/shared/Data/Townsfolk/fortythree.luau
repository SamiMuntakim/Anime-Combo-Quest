--!strict
return {
	unit = "palebell_spirit",
	name = "Forty-Three",
	role = "First in a queue for something",
	after = "s3-10",
	idle = {
		"Now serving: number six. It's been six for a while. Six must be having a lovely time.",
		"No hurry. Waiting is just standing with a plan.",
		"You can go ahead of me, if you like. I've done this before.",
	},
	talks = {
		{
			after = "s3-10",
			lines = {
				"What a nice town. It had everything but a queue. So I started one.",
				{ "LEAD", "A queue for what?" },
				"We'll know when we get to the front. That's the fun part!",
			},
		},
		{
			after = "s4-10",
			lines = {
				"The queue is growing! Snooze is in it. He doesn't know yet. He's asleep.",
				"I move him along a little every hour. It's what friends do.",
			},
		},
		{
			after = "s5-10",
			lines = {
				"Pemberton asked me what it says on my ticket. It says forty-three.",
				{ "cursebound_smudge", "I forgot my name, and Forty-Three just never had one!" },
				"I have a very good one. It's a number, but I'm the only one who has it.",
			},
		},
		{
			after = "s6-10",
			lines = {
				"Ladle carries soup along the queue now. People come for the soup and stay for the queue.",
				{ "rampart_cook", "There's more soup at the pot. You don't have to stand in line." },
				{ "palebell_spirit", "But then what would we do with the line?" },
			},
		},
		{
			after = "s8-10",
			lines = {
				{ "cloudpeak_caller", "THE QUEUE MOVES! ONE WHOLE STEP! WHAT A DAY FOR WAITING!", "SHOUT" },
				"Lou shouts for us every afternoon. I've never been cheered on for standing still.",
			},
		},
		{
			after = "s9-10",
			lines = {
				"I kept a place in the queue for the bird. Right behind me, out of the wind.",
				"Nobody minds. That's the good thing about a queue. There's always room for one more.",
			},
		},
		{
			after = "s10-10",
			lines = {
				"I got to the front! After all this time! And do you know what was there?",
				"The other end. We made it all the way around the plaza. It's a circle!",
				"So everybody is first now. And everybody has someone to say well done to.",
			},
		},
	},
	errands = {
		{
			id = "errand_fortythree_1",
			after = "s3-10",
			text = "Win Stage 3-1, Take A Number",
			goal = { win = { stage = "s3-01" }, target = 1 },
			ask = {
				"I left in such a hurry that I forgot to say goodbye to my queue. Well. To the chairs.",
				"Would you wave at them from me? They'll think you're cutting in. They always do.",
			},
			thanks = {
				"Did they say hey, no cutting in? Oh, I miss that.",
				"Here, I saved this for a special day. It's been forty-three special days so far.",
			},
			reward = { GOLD = 700, UNIT_XP = 150 },
		},
		{
			id = "errand_fortythree_2",
			after = "s4-05",
			text = "Clear 10 waves",
			goal = { count = "WAVES_CLEARED", target = 10 },
			ask = {
				"Have you seen the Infinite Waves? One after another, and never an end! It's beautiful!",
				"That's a queue that comes to YOU. Please clear ten, and tell me who was next.",
			},
			thanks = {
				"And after the tenth came the eleventh? In the right order? How lovely.",
				"Somebody over there knows what they're doing.",
			},
			reward = { GOLD = 900, UNIT_XP = 200, GEAR_ORE = 30 },
		},
		{
			id = "errand_fortythree_3",
			after = "s6-05",
			text = "Win 4 battles without a single chase",
			goal = { count = "NON_CHAIN_WINS", target = 4 },
			ask = {
				"Your heroes all jump in at once. Kick, kick, whoosh. Very pretty. But so rude!",
				"Could they take turns? Just four times? One after the other, nobody chases.",
				{ "LEAD", "That's going to feel very strange." },
			},
			thanks = {
				"So orderly! I'd like to frame it. You may go back to jumping in now.",
				"I think I get it, by the way. It's a queue too. It's just a very fast one.",
			},
			reward = { GOLD = 1300, UNIT_XP = 300, GEAR_ORE = 30 },
		},
		{
			id = "errand_fortythree_4",
			after = "s8-05",
			text = "Win Stage 3-8, Now Serving, with a WATER hero",
			goal = { win = { stage = "s3-08", element = "WATER" }, target = 1 },
			ask = {
				"It's cocoa day at the court! They call your number, say well done, and you get a cup.",
				"I'd like to bring some back for the whole queue. Take a WATER hero, it has to be stirred.",
			},
			thanks = {
				"Forty cups! And not one spilled! Well done. Oh! I said it! I'm the one who SAID it!",
				"That's what was at the front of the queue. I should have guessed.",
			},
			reward = { GOLD = 1700, UNIT_XP = 400, AWAKEN_MAT = 10 },
		},
	},
	title = {
		id = "title_town_fortythree",
		name = "Next, Please",
		text = "A moon-pale nameplate with a number on it. Take your time.",
		color = { 196, 214, 240 },
	},
}
