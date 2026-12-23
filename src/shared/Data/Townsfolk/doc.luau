--!strict
return {
	unit = "redwake_surgeon",
	name = "Doc Brine",
	role = "Harbor doctor, big on water",
	after = "s1-10",
	idle = {
		"Drink some water. Doctor's orders!",
		"Say aaah. Louder. The captain can say it so that the windows shake.",
		"No running on the plaza. I only brought one barrel of bandages.",
	},
	talks = {
		{
			after = "s1-10",
			lines = {
				"Captain Rosa sent me. She says a town without a doctor is just a crowd.",
				"I brought a boat, too. It won't float here, but it's nice to sit in.",
				{ "LEAD", "Is that whole barrel full of medicine?" },
				"It's water. That IS the medicine.",
			},
		},
		{
			after = "s2-10",
			lines = {
				"Pip asked me for my papers. I handed over a doctor's note.",
				"It says: this person needs a snack and a day off. It was about Pip.",
				{ "duskveil_trainee", "I read it twice. It was very fair." },
			},
		},
		{
			after = "s3-10",
			lines = {
				"I tried to take Forty-Three's pulse. There isn't one. Healthiest patient in town!",
				{ "palebell_spirit", "I do feel a bit see-through on Mondays." },
				"Everybody does. Drink some water.",
			},
		},
		{
			after = "s4-10",
			lines = {
				"Snooze sleeps nineteen hours a day. I looked it up in my big book.",
				{ "LEAD", "And what does the book say?" },
				"It says: jealous?",
			},
		},
		{
			after = "s5-10",
			lines = {
				"Pemberton is made of ink. INK! And I told the poor thing to drink more water.",
				{ "cursebound_smudge", "I went a bit gray. I got better." },
				"So I wrote a new rule. Water for everyone. Except ink and cranes.",
			},
		},
		{
			after = "s6-10",
			lines = {
				"You look tired. All of you. You lost something out there, didn't you?",
				"There's no bandage for that. Sit in my boat for a bit. That's what it's for.",
			},
		},
		{
			after = "s7-10",
			lines = {
				"Number One came for a checkup. Nine years without sitting down!",
				"I wrote: one chair, three times a day, after meals.",
			},
		},
		{
			after = "s8-10",
			lines = {
				"Lou lost that big voice for a whole hour. The town was so quiet, I got worried.",
				{ "cloudpeak_caller", "AND THE VOICE IS... wait for it... BACK!", "SHOUT" },
				"I take it back. I wasn't worried. I was happy.",
			},
		},
		{
			after = "s9-10",
			lines = {
				"The lamp is empty. I keep one dry corner under my boat, just in case.",
				"Paper gets tired as well, you know. It just needs a while to unfold.",
			},
		},
		{
			after = "s10-10",
			lines = {
				"The bird sat on my barrel today. On the BARREL. The lid was on, but still!",
				"I've been a doctor for thirty years. That's the bravest thing I ever saw.",
			},
		},
	},
	errands = {
		{
			id = "errand_doc_1",
			after = "s1-10",
			text = "Win Stage 1-7, Doctor's Orders, with nobody knocked out",
			goal = { win = { stage = "s1-07", flawless = true }, target = 1 },
			ask = {
				"My old first-aid tent is still on the pier. New crew, no clue. They pour tea on bruises.",
				"Go and show them how it's done. Everybody walks in, everybody walks out!",
			},
			thanks = {
				"Not one of you fell over? Splendid. Boring for me, but splendid.",
				"The crew wrote it all down. They still like the tea idea.",
			},
			reward = { GOLD = 400, UNIT_XP = 100 },
		},
		{
			id = "errand_doc_2",
			after = "s2-03",
			text = "Win 3 battles with Lotus Sage in your team",
			goal = { win = { unit = "lotus_sage" }, target = 3 },
			ask = {
				"I hear that your Lotus Sage heals people with flowers. FLOWERS! No water at all!",
				"Take the sage along three times. I'll stand at the back with a notebook.",
			},
			thanks = {
				"I tried it myself. I put a lotus on Pip's head. Pip felt much better.",
				"I don't know why it works. I don't think Pip was ill.",
			},
			reward = { GOLD = 500, UNIT_XP = 100 },
		},
		{
			id = "errand_doc_3",
			after = "s3-06",
			text = "Win 6 battles with nobody knocked out",
			goal = { count = "FLAWLESS_WINS", target = 6 },
			ask = {
				"I ran out of bandages. A sailor's knot does the job, but people squeak.",
				"Could your team try not to fall over for six fights? The new boxes come on Friday.",
			},
			thanks = {
				"Six! And the new boxes are here. They're full of tiny flags. Wrong boxes.",
				"Oh well. The town looks very cheerful now.",
			},
			reward = { GOLD = 800, UNIT_XP = 200, GEAR_ORE = 20 },
		},
		{
			id = "errand_doc_4",
			after = "s5-04",
			text = "Raise your units' levels 5 times",
			goal = { count = "UNITS_LEVELED", target = 5 },
			ask = {
				"Your heroes skip their exercises. I can tell. Heroes always look at their shoes.",
				"Five levels, please, any hero you like. Growing is good for the bones.",
			},
			thanks = {
				"Taller! Or did I get shorter? No, no. Taller.",
				"Now sit. Resting is also an exercise. It's the one that nobody practices.",
			},
			reward = { GOLD = 1000, UNIT_XP = 300 },
		},
		{
			id = "errand_doc_5",
			after = "s7-10",
			text = "Win Stage 1-10, Captain Rosa, within 4 rounds",
			goal = { win = { stage = "s1-10", rounds = 4 }, target = 1 },
			ask = {
				"Rosa's birthday! She only ever wants one thing: a proper fight with old friends.",
				"Make it a quick one. The cake is made of ice, and I left it in the sun.",
			},
			thanks = {
				"She laughed so loud that the seagulls left. And then she sang. All nine verses!",
				"She made you part of the crew. Here. She even spelled it right.",
			},
			reward = { GOLD = 1500, UNIT_XP = 350, AWAKEN_MAT = 10 },
		},
	},
	title = {
		id = "title_town_doc",
		name = "Doctor's Orders",
		text = "A sea-blue nameplate. Drink some water!",
		color = { 110, 200, 235 },
	},
}
