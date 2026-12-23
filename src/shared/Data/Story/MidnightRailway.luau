--!strict
-- Chapter 4: a night train without a last stop. Sleep is its theme, and the dawn its
-- answer (docs/worlds/midnightrailway.md). Read by Data/Stages, like the others.

return {
	name = "Midnight Railway",
	repeats = { GOLD = 250, UNIT_XP = 115 },
	intro = {
		{ who = "CREASE", text = "Judge Vesper's ticket says: Midnight Railway, to... and then nothing. Nothing!" },
		{ who = "CREASE", text = "Listen, a steam engine! Steam is just water that wants to surprise me." },
	},
	stages = {
		{
			name = "All Aboard",
			text = "Four sleepy passengers, four pillows. Wake one and the rest get grumpy!",
			tint = { 205, 215, 240 },
			enemies = {
				{ id = "railway_passenger", hp = 0.85 },
				"railway_passenger",
				"railway_passenger",
				{ id = "railway_passenger", hp = 1.15 },
			},
			level = 35,
			hp = 1.1,
			atk = 2,
			power = 4250,
			star = { kind = "ROUNDS", value = 4 },
			firstClear = { resources = { GOLD = 400, UNIT_XP = 200 } },
			scenes = {
				before = {
					{ who = "railway_passenger", text = "Shh! Some of us are trying to sleep here." },
					{ who = "CREASE", text = "Sorry! We only want to know the next stop." },
					{
						who = "railway_passenger",
						text = "The next stop? Nobody ever asks that. Hush now. Everybody, pillows ready!",
					},
				},
			},
		},
		{
			name = "The Dining Car",
			text = "Crumpet serves hot soup, and coffee so strong that it gets fallen friends up again.",
			tint = { 255, 230, 200 },
			enemies = { "railway_passenger", "railway_waiter", "railway_passenger", "railway_waiter" },
			level = 35,
			hp = 1,
			atk = 2.2,
			power = 4300,
			star = { kind = "ROUNDS", value = 4 },
			firstClear = { resources = { GOLD = 400, UNIT_XP = 200, GEAR_ORE = 20 } },
		},
		{
			name = "Let Them Sleep",
			text = "Two night hunters are fast asleep. They hit very hard, so don't wake them yet!",
			tint = { 210, 205, 245 },
			enemies = { "railway_bat", "railway_hunter", "railway_hunter" },
			level = 36,
			hp = 2,
			atk = 1.6,
			power = 4350,
			star = { kind = "CHASES", value = 8 },
			firstClear = { resources = { GOLD = 400, UNIT_XP = 200, AWAKEN_MAT = 10 } },
			scenes = {
				after = {
					{ who = "railway_hunter", text = "Zzz... huh? Is it morning? Did I catch the monsters?" },
					{
						who = "CREASE",
						text = "You were asleep. You're a hunter on a night train, and you were asleep!",
					},
					{
						who = "railway_hunter",
						text = "Somebody sang. I closed my eyes for one minute. Why is my sandwich blue?",
					},
					{ who = "CREASE", text = "I think it was a very long minute.", mood = "WHISPER" },
				},
			},
		},
		{
			name = "Frost Flowers",
			text = "Pretty flowers grow on the windows. Stand still too long and they grow on you!",
			tint = { 205, 235, 255 },
			enemies = { "railway_trunk", { id = "railway_frost", hp = 0.65 }, { id = "railway_frost", hp = 0.65 } },
			level = 36,
			hp = 1.1,
			atk = 3.75,
			power = 4400,
			star = { kind = "CHASES", value = 3 },
			firstClear = { resources = { GOLD = 400, UNIT_XP = 200, GEAR_ORE = 20 }, pets = { "ticket_crab" } },
		},
		{
			name = "Soot",
			text = "He gets hotter every turn. Freeze him, or chase him twice in a chain, to cool him down!",
			tint = { 255, 205, 185 },
			enemies = { "railway_stoker", "railway_lamp", "railway_passenger" },
			boss = 1,
			level = 37,
			hp = 1.25,
			atk = 1.3,
			power = 4550,
			star = { kind = "ROUNDS", value = 5 },
			firstClear = {
				resources = { GOLD = 1300, FREE_GEMS = 50, AWAKEN_MAT = 20 },
				gear = { { defId = "charm_hp_masterwork", secondary = "ATK" } },
			},
			scenes = {
				before = {
					{
						who = "railway_stoker",
						text = "Can't talk! If the fire goes out, the train stops. And there's nowhere to stop!",
					},
					{
						who = "CREASE",
						text = "That is a lot of fire. I'll be behind you. Very far behind you.",
						mood = "SHAKE",
					},
					{ who = "railway_stoker", text = "More coal! Hotter! MORE!", mood = "SHOUT" },
				},
				after = {
					{ who = "railway_stoker", text = "Phew. That's the first cool breeze I've had in years." },
					{
						who = "railway_stoker",
						text = "We just go round. Same mountain, same moon. Our last page got torn out.",
					},
					{
						who = "CREASE",
						text = "Let me see. Nobody tore this. It's cut. With scissors! Very, very neat ones.",
					},
					{
						who = "railway_stoker",
						text = "Madam Midnight knows. She sings, so nobody looks out of the window.",
					},
				},
			},
		},
		{
			name = "Midnight Snack",
			text = "Something with small teeth lives in the luggage rack. Burn or Poison stops its healing.",
			tint = { 235, 205, 230 },
			enemies = { "railway_bat", "railway_lamp", "railway_bat" },
			level = 38,
			hp = 1.15,
			atk = 2.75,
			power = 4600,
			star = { kind = "CHASES", value = 3 },
			firstClear = { resources = { GOLD = 550, UNIT_XP = 250, GEAR_ORE = 25 } },
		},
		{
			name = "The Quiet Car",
			text = "Three hunters snore and Hushabel sings. Every hit wakes somebody up. Shh!",
			tint = { 195, 205, 250 },
			enemies = { "railway_hunter", "railway_lullaby", "railway_hunter", "railway_hunter" },
			level = 38,
			hp = 1.4,
			atk = 1.8,
			power = 4650,
			star = { kind = "COMBO", value = 13 },
			firstClear = {
				resources = { GOLD = 550, UNIT_XP = 250 },
				gear = { { defId = "charm_hp_masterwork", secondary = "DEF" } },
			},
			field = {
				id = "railway_tunnel",
				name = "Long Tunnel",
				text = "Every 3rd round it gets so dark that someone on each side falls asleep.",
				pulses = {
					{
						every = 3,
						on = "RANDOM_EACH",
						name = "Into the Tunnel",
						effects = { { op = "STATUS", status = "SLEEP", duration = 1 } },
					},
				},
			},
			scenes = {
				after = {
					{ who = "railway_lullaby", text = "Oh dear. You're all still awake. Was I off key?" },
					{
						who = "CREASE",
						text = "It was lovely! I only yawned nine times. I didn't know cranes could yawn.",
					},
					{
						who = "railway_lullaby",
						text = "Madam taught me that song. She cried the first time. She said it was the smoke.",
					},
				},
			},
		},
		{
			name = "On the Roof",
			text = "Snow, stars, and one very low bridge after another. Duck!",
			tint = { 200, 220, 255 },
			enemies = {
				{ id = "railway_trunk", hp = 1.5 },
				{ id = "railway_bat", hp = 0.65 },
				{ id = "railway_frost", hp = 0.75 },
				"railway_lamp",
			},
			level = 39,
			hp = 0.9,
			atk = 2.25,
			power = 4750,
			star = { kind = "CHASES", value = 4 },
			firstClear = { resources = { GOLD = 550, UNIT_XP = 250, AWAKEN_MAT = 15 }, pets = { "loaf_cat" } },
			field = {
				id = "railway_bridge",
				name = "Low Bridges",
				text = "Every 2nd round a low bridge bumps everyone in the back row, on both sides.",
				pulses = {
					{
						every = 2,
						on = "BACK",
						name = "Duck",
						effects = { { op = "DAMAGE", scale = "MAX_HP", mult = 0.06 } },
					},
				},
			},
		},
		{
			name = "The Darkest Hour",
			text = "The night crew is at its strongest right before sunrise. Hold on until round 5!",
			tint = { 185, 185, 235 },
			enemies = { { id = "railway_bat", hp = 0.8 }, "railway_lullaby", "railway_hunter", "railway_waiter" },
			level = 39,
			hp = 1.3,
			atk = 1.65,
			power = 4800,
			star = { kind = "ROUNDS", value = 6 },
			firstClear = { resources = { GOLD = 550, UNIT_XP = 250, GEAR_ORE = 25 } },
			-- Shown to the player before the boss brings it back in 4-10.
			field = {
				id = "railway_dawn",
				name = "Dawn Is Near",
				text = "Enemies hit harder at night. In round 5, dawn wakes your team and tires them.",
				stats = { { side = "B", atk = 0.1 } },
				pulses = {
					{
						from = 5,
						every = 30,
						on = "B",
						name = "Good Morning",
						effects = { { op = "STATUS", status = "ATTACK_DOWN", amount = 0.3, duration = 30 } },
					},
					{
						from = 5,
						every = 30,
						on = "A",
						name = "Rise and Shine",
						effects = { { op = "CLEANSE", count = 3 } },
					},
				},
			},
		},
		{
			name = "Madam Midnight",
			text = "She sings the whole train to sleep, one carriage after another. Bring the dawn!",
			tint = { 225, 195, 245 },
			enemies = { "railway_trunk", { id = "railway_conductor", hp = 0.85 }, "railway_lullaby", "railway_bat" },
			boss = 2,
			level = 40,
			hp = 0.7,
			atk = 1.9,
			power = 4950,
			star = { kind = "CHASES", value = 4 },
			firstClear = {
				resources = { GOLD = 2100, FREE_GEMS = 100, AWAKEN_MAT = 30 },
				gear = { { defId = "weapon_masterwork", secondary = "CRIT_RATE" } },
			},
			-- Shown to the player before the boss brings it back in 4-10.
			field = {
				id = "railway_dawn",
				name = "Dawn Is Near",
				text = "Enemies hit harder at night. In round 5, dawn wakes your team and tires them.",
				stats = { { side = "B", atk = 0.1 } },
				pulses = {
					{
						from = 5,
						every = 30,
						on = "B",
						name = "Good Morning",
						effects = { { op = "STATUS", status = "ATTACK_DOWN", amount = 0.3, duration = 30 } },
					},
					{
						from = 5,
						every = 30,
						on = "A",
						name = "Rise and Shine",
						effects = { { op = "CLEANSE", count = 3 } },
					},
				},
			},
			scenes = {
				music = "tense",
				before = {
					{
						who = "railway_conductor",
						text = "Tickets, please. Ah. Yours has no last stop either. Nobody's does.",
					},
					{
						who = "railway_conductor",
						text = "If my passengers knew, they would be so afraid. So I let them sleep.",
					},
					{ who = "CREASE", text = "But they're missing everything! Even breakfast!" },
					{ who = "LEAD", text = "Nobody has to be afraid alone. Wake them up. We'll stay right here." },
					{
						who = "railway_conductor",
						text = "Hush now! Close your eyes! Good night, everybody!",
						mood = "SHOUT",
					},
				},
				after = {
					{
						who = "railway_conductor",
						text = "Is that light on the mountain? I had forgotten that morning is pink.",
					},
					{
						who = "railway_conductor",
						text = "They're waking up, and nobody is crying. They want pancakes.",
					},
					{
						who = "railway_conductor",
						text = "Take the Link. If our last page is gone, we'll draw a station ourselves.",
					},
					{ who = "CREASE", text = "One suitcase is left. It belongs to a pupil of the Cursebound Academy." },
					{
						who = "CREASE",
						text = "There was a name on the tag. Somebody crossed it out.",
						mood = "WHISPER",
					},
				},
			},
		},
	},
	chests = {
		{ stars = 10, reward = { resources = { GOLD = 600, UNIT_XP = 300, GEAR_ORE = 30, AWAKEN_MAT = 15 } } },
		{
			stars = 20,
			reward = {
				resources = { GOLD = 1000, UNIT_XP = 450, GEAR_ORE = 50, AWAKEN_MAT = 20 },
				cosmetics = { "frame_midnight_railway" },
			},
		},
		{
			stars = 27,
			reward = {
				resources = { GOLD = 1500, UNIT_XP = 700, GEAR_ORE = 80, AWAKEN_MAT = 35 },
				cosmetics = { "title_midnight_railway", "skin_lightning_avenger_midnight_railway" },
			},
		},
	},
	hard = {
		repeats = { GOLD = 320, UNIT_XP = 150, GEAR_ORE = 8, AWAKEN_MAT = 2 },
		stages = {
			{ level = 42, hp = 1, atk = 2.2, power = 5300, star = { kind = "ROUNDS", value = 4 } },
			{ level = 43, hp = 1, atk = 2.55, power = 5350, star = { kind = "ROUNDS", value = 5 } },
			{ level = 43, hp = 1.1, atk = 3, power = 5400, star = { kind = "CHASES", value = 4 } },
			{ level = 44, hp = 1.45, atk = 3.05, power = 5450, star = { kind = "CHASES", value = 4 } },
			{
				level = 44,
				hp = 1.05,
				atk = 1.6,
				power = 5550,
				star = { kind = "ROUNDS", value = 6 },
				gear = { { defId = "weapon_drum_masterwork", secondary = "CRIT_DMG" } },
			},
			{ level = 45, hp = 1.15, atk = 2.95, power = 5600, star = { kind = "CHASES", value = 3 } },
			{ level = 45, hp = 0.75, atk = 2.75, power = 5650, star = { kind = "COMBO", value = 10 } },
			{ level = 45, hp = 0.8, atk = 2.4, power = 5700, star = { kind = "CHASES", value = 3 } },
			{ level = 46, hp = 1.1, atk = 1.9, power = 5800, star = { kind = "ROUNDS", value = 6 } },
			{
				level = 47,
				hp = 0.7,
				atk = 1.8,
				power = 5900,
				star = { kind = "CHASES", value = 4 },
				gear = { { defId = "charm_drum_masterwork", secondary = "HP" } },
			},
		},
		first = { GOLD = 650, UNIT_XP = 300, GEAR_ORE = 20, AWAKEN_MAT = 10 },
		boss = { GOLD = 2700, GEAR_ORE = 80, AWAKEN_MAT = 40 },
		chests = {
			{ stars = 10, reward = { resources = { GOLD = 1600, GEAR_ORE = 50, AWAKEN_MAT = 20 } } },
			{ stars = 20, reward = { resources = { GOLD = 2550, GEAR_ORE = 70, AWAKEN_MAT = 30 } } },
			{ stars = 27, reward = { resources = { GOLD = 3850, GEAR_ORE = 100, AWAKEN_MAT = 50 } } },
		},
	},
}
