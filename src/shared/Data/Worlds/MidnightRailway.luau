--!strict
-- The enemies of Midnight Railway and their moves: night creatures, train staff and
-- hunters who fell asleep on the job. Sleep is their theme (docs/worlds/midnightrailway.md).

local Crew = require("../Crew")
local Types = require("../../BattleSim/Types")

local crew = Crew("railway", "Night Crew")

local mobs: { Crew.MobDef } = {
	crew("passenger", "Dozy", "Sleepy Passenger", "WIND", 600, 340, 50, nil, {
		id = "railway_passenger_trick",
		name = "Who Woke Me Up",
		text = "Gets grumpy and hits harder for a while when a friend falls.",
		onAllyDefeated = { { op = "STATUS", status = "ATTACK_UP", amount = 0.2 } },
	}),
	crew("waiter", "Crumpet", "Dining Car Waiter", "LIGHT", 640, 240, 60, nil, {
		id = "railway_waiter_trick",
		name = "Strong Coffee",
		text = "Once, gets a fallen friend back up. Beat the waiter first!",
		reviveAlly = { hp = 0.35 },
	}),
	-- The harm he does to himself needs its scope, or the tests take it for a mistake.
	crew("hunter", "Snooze", "Sleeping Hunter", "WIND", 700, 430, 60, nil, {
		id = "railway_hunter_trick",
		name = "Five More Minutes",
		text = "Sleeps for 3 turns unless you hit him. Strong when awake: save him for last!",
		onBattleStart = { { op = "STATUS", status = "SLEEP", duration = 3, scope = "SELF" } },
	}),
	crew("frost", "Rime", "Window Froster", "WATER", 580, 350, 45),
	crew("trunk", "Portly", "Luggage Guard", "WATER", 920, 330, 100, nil, {
		id = "railway_trunk_trick",
		name = "Handle With Care",
		text = "Takes a third of the damage aimed at friends, unless stunned, frozen or asleep.",
		protects = { share = 0.33 },
	}),
	crew("lamp", "Flint", "Lamp Carrier", "FIRE", 560, 360, 40),
	crew("bat", "Nibs", "Night Nibbler", "DARK", 600, 370, 45, nil, {
		id = "railway_bat_trick",
		name = "Midnight Snack",
		text = "Every bite heals Nibs. Burn or Poison spoils the taste: no healing!",
		noHealingWith = { "BURN", "POISON" },
	}),
	crew("lullaby", "Hushabel", "Lullaby Singer", "LIGHT", 580, 350, 45),
	crew("stoker", "Soot", "Elite Engine Stoker", "FIRE", 1150, 360, 80, { "SKILL" }, {
		id = "railway_stoker_trick",
		name = "More Coal",
		text = "Attack and Shield grow every turn. A chain of 2 chases on him, or Freeze, cools him down.",
		onTurns = {
			every = 1,
			effects = {
				{ op = "STATUS", status = "ATTACK_UP", amount = 0.2 },
				{ op = "SHIELD", scale = "MAX_HP", mult = 0.05, adds = true },
			},
		},
		onChained = { chases = 2, effects = { { op = "DISPEL", count = 2, scope = "SELF" } } },
		onStatusReceived = {
			statuses = { "FREEZE" },
			effects = { { op = "DISPEL", count = 2, scope = "SELF" } },
		},
		phases = {
			{ below = 0.5, name = "Full Steam", moves = { SKILL = "railway_stoker_steam" } },
		},
	}),
	-- Each phase is a carriage: dinner first, then the sleeper, then the engine.
	crew("conductor", "Madam Midnight", "Elite Conductor", "DARK", 1250, 370, 90, { "SKILL", "CHASE" }, {
		id = "railway_conductor_trick",
		name = "Three Carriages",
		text = "At 60% and 30% HP she moves to the next carriage and gets a new Skill.",
		phases = {
			{
				below = 0.6,
				name = "Next: The Sleeper",
				moves = { SKILL = "railway_conductor_lullaby" },
				effects = {
					{ op = "CLEANSE", count = 3 },
					{ op = "SHIELD", scale = "MAX_HP", mult = 0.1 },
				},
			},
			{
				below = 0.3,
				name = "Last Car: The Engine",
				holds = true,
				moves = { SKILL = "railway_conductor_whistle" },
				effects = { { op = "SHIELD", scale = "MAX_HP", mult = 0.08, scope = "ALLIES" } },
			},
		},
	}),
}

local moves: { Types.MoveDef } = {
	{
		id = "railway_passenger_attack",
		name = "Pillow Fight",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "FRONT",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.75 } },
	},
	{
		id = "railway_waiter_attack",
		name = "Warm Soup",
		slot = "ATTACK",
		target = "LOWEST_HP_ALLY",
		hits = 0,
		template = "SUPPORT_AURA_PULSE",
		effects = { { op = "HEAL", scale = "MAX_HP", mult = 0.1 } },
	},
	{
		id = "railway_hunter_attack",
		name = "Dream Slash",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 1.1 }, { op = "COMBO", state = "KNOCKBACK" } },
	},
	{
		id = "railway_frost_attack",
		name = "Frost Flower",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "BACK",
		hits = 1,
		template = "PROJECTILE_VOLLEY",
		effects = { { op = "DAMAGE", mult = 0.8 }, { op = "STATUS", status = "FREEZE", chance = 0.4 } },
	},
	{
		id = "railway_trunk_attack",
		name = "Heavy Luggage",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "FRONT",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.8 }, { op = "COMBO", state = "KNOCKDOWN" } },
	},
	{
		id = "railway_lamp_attack",
		name = "Spilled Lamp Oil",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "BACK",
		hits = 1,
		template = "PROJECTILE_VOLLEY",
		effects = { { op = "DAMAGE", mult = 0.65 }, { op = "STATUS", status = "BURN" } },
	},
	{
		id = "railway_bat_attack",
		name = "Nibble",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "FRONT",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.85 }, { op = "HEAL", scale = "MAX_HP", mult = 0.12, scope = "SELF" } },
	},
	{
		id = "railway_lullaby_attack",
		name = "Hush Now",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		template = "PROJECTILE_VOLLEY",
		effects = { { op = "DAMAGE", mult = 0.7 }, { op = "STATUS", status = "SLEEP", chance = 0.5 } },
	},

	-- Soot
	{
		id = "railway_stoker_attack",
		name = "Coal Shovel",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.95 } },
	},
	{
		id = "railway_stoker_skill",
		name = "Open the Furnace",
		slot = "SKILL",
		target = "SPLASH_ENEMY",
		aim = "FRONT",
		hits = 1,
		cooldown = 3,
		effects = {
			{ op = "DAMAGE", mult = 1.2, scope = "PRIMARY" },
			{ op = "DAMAGE", mult = 0.55, scope = "OTHERS" },
			{ op = "STATUS", status = "BURN", scope = "PRIMARY" },
		},
	},
	{
		id = "railway_stoker_steam",
		name = "Boiler Blast",
		slot = "SKILL",
		target = "AOE_ENEMY",
		hits = 1,
		cooldown = 3,
		effects = { { op = "DAMAGE", mult = 0.75 }, { op = "STATUS", status = "BURN" } },
	},

	-- Madam Midnight, one Skill for each carriage
	{
		id = "railway_conductor_attack",
		name = "Ticket, Please",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.95 }, { op = "STATUS", status = "MARK" } },
	},
	{
		id = "railway_conductor_skill",
		name = "Dinner Is Served",
		slot = "SKILL",
		target = "AOE_ALLY",
		hits = 0,
		cooldown = 3,
		template = "SUPPORT_AURA_PULSE",
		effects = {
			{ op = "SHIELD", scale = "MAX_HP", mult = 0.12 },
			{ op = "STATUS", status = "DEFENSE_UP", amount = 0.2 },
		},
	},
	{
		id = "railway_conductor_lullaby",
		name = "Lights Out, Everyone",
		slot = "SKILL",
		target = "AOE_ENEMY",
		hits = 1,
		cooldown = 4,
		effects = { { op = "DAMAGE", mult = 0.55 }, { op = "STATUS", status = "SLEEP", chance = 0.4, duration = 1 } },
	},
	{
		id = "railway_conductor_whistle",
		name = "The Last Whistle",
		slot = "SKILL",
		target = "SPLASH_ENEMY",
		hits = 1,
		cooldown = 3,
		effects = {
			{ op = "DAMAGE", mult = 1.4, scope = "PRIMARY" },
			{ op = "DAMAGE", mult = 0.6, scope = "OTHERS" },
			{ op = "COMBO", state = "KNOCKBACK" },
		},
	},
	-- Follows whatever her crew launches: Portly's trunk and Snooze's slash.
	{
		id = "railway_conductor_chase",
		name = "Punched Twice",
		slot = "CHASE",
		hits = 2,
		triggers = { "KNOCKDOWN", "KNOCKBACK" },
		effects = { { op = "DAMAGE", mult = 0.36 } },
	},
}

return { mobs = mobs, moves = moves }
