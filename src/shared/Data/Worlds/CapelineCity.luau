--!strict
-- The enemies of Capeline City and their moves. Every one has a small, odd power that
-- is only good next to somebody else's: the question of each fight is whom to beat first.

local Crew = require("../Crew")
local Types = require("../../BattleSim/Types")

local crew = Crew("capeline", "Capeline Heroes")

local mobs: { Crew.MobDef } = {
	crew("tagalong", "Tagalong", "Sidekick", "WATER", 820, 300, 90, nil, {
		id = "capeline_tagalong_trick",
		name = "I'll Take That!",
		text = "Jumps in front of friends and takes a third of their damage.",
		protects = { share = 0.35 },
	}),
	crew("zip", "Zip", "Express Hero", "WIND", 560, 370, 45, nil, {
		id = "capeline_zip_trick",
		name = "Follow The Dot",
		text = "Runs to whoever is Marked and hits them half again as hard.",
		damageVsStatus = { MARK = 0.5 },
	}),
	crew("doover", "Do-Over", "Second-Chance Hero", "WATER", 580, 330, 50, nil, {
		id = "capeline_doover_trick",
		name = "That Didn't Count!",
		text = "Once, helps a fallen friend back up. Beat her first!",
		reviveAlly = { hp = 0.4 },
	}),
	crew("pinpoint", "Pinpoint", "Pointing Hero", "FIRE", 560, 350, 45),
	crew("coach", "Coach Pep", "Cheer Coach", "LIGHT", 620, 260, 60),
	crew("boing", "Boing", "Springboard Hero", "WIND", 600, 350, 50),
	crew("kettle", "Kettle", "Steam Hero", "FIRE", 780, 360, 60, nil, {
		id = "capeline_kettle_trick",
		name = "Boiling Over",
		text = "Gets hotter and hits harder each time a friend falls.",
		onAllyDefeated = { { op = "STATUS", status = "ATTACK_UP", amount = 0.25, duration = 3 } },
	}),
	crew("wallflower", "Wallflower", "Invisible Hero", "DARK", 560, 350, 45, nil, {
		id = "capeline_wallflower_trick",
		name = "Nobody Here",
		text = "Can't be hurt while a friend stands. Then everybody looks.",
		immuneWhile = {},
	}),

	-- What she prints comes true: a new front page, and a new Skill, in every phase.
	crew("headline", "Headline", "Elite Newsmaker", "DARK", 1150, 360, 80, { "SKILL", "CHASE" }, {
		id = "capeline_headline_trick",
		name = "Stop The Presses!",
		text = "What she prints comes true. New front page at 65% and 30% HP.",
		phases = {
			{
				below = 0.65,
				name = "EXTRA! It's Nap Day!",
				moves = { SKILL = "capeline_headline_skill2" },
				effects = {
					{ op = "SHIELD", scale = "MAX_HP", mult = 0.08 },
					{ op = "STATUS", status = "SLEEP", scope = "RANDOM_ENEMY", duration = 1 },
				},
			},
			{
				below = 0.3,
				name = "EXTRA! Comeback!",
				moves = { SKILL = "capeline_headline_skill3" },
				effects = {
					{ op = "HEAL", scale = "MAX_HP", mult = 0.12, scope = "ALLIES" },
					{ op = "CLEANSE", count = 1, scope = "ALLIES" },
				},
			},
		},
	}),
	-- Strongest while the crowd cheers, and open once too tired to hold up the guard.
	crew("first", "Number One", "Elite Top Hero", "LIGHT", 1250, 360, 90, { "SKILL", "ULT", "CHASE" }, {
		id = "capeline_first_trick",
		name = "Everybody's Watching",
		text = "Cheers make every 2nd turn stronger. At 30% HP, too tired to block.",
		onTurns = {
			every = 2,
			effects = {
				{ op = "STATUS", status = "ATTACK_UP", amount = 0.2, duration = 1 },
				{ op = "SHIELD", scale = "MAX_HP", mult = 0.05 },
			},
		},
		phases = {
			{
				below = 0.6,
				name = "Keep Smiling!",
				effects = {
					{ op = "CLEANSE", count = 3 },
					{ op = "SHIELD", scale = "MAX_HP", mult = 0.1, scope = "ALLIES" },
				},
			},
			{
				below = 0.3,
				name = "I Can't... Stop...",
				holds = true,
				moves = { SKILL = "capeline_first_skill2" },
				effects = {
					{ op = "STATUS", status = "DEFENSE_DOWN", amount = 0.3, duration = 3, scope = "SELF" },
				},
			},
		},
	}),
}

local moves: { Types.MoveDef } = {
	{
		id = "capeline_tagalong_attack",
		name = "Helpful Shove",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "FRONT",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.65 } },
	},
	{
		id = "capeline_zip_attack",
		name = "Same-Day Delivery",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "MARKED",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.75 } },
	},
	{
		id = "capeline_doover_attack",
		name = "Rewind",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		template = "PROJECTILE_VOLLEY",
		effects = { { op = "DAMAGE", mult = 0.75 } },
	},
	{
		id = "capeline_pinpoint_attack",
		name = "That One!",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "BACK",
		hits = 1,
		template = "PROJECTILE_VOLLEY",
		effects = { { op = "DAMAGE", mult = 0.65 }, { op = "STATUS", status = "MARK" } },
	},
	{
		id = "capeline_coach_attack",
		name = "Go Team!",
		slot = "ATTACK",
		target = "AOE_ALLY",
		hits = 0,
		template = "SUPPORT_AURA_PULSE",
		effects = {
			{ op = "HEAL", scale = "MAX_HP", mult = 0.04 },
			{ op = "STATUS", status = "ATTACK_UP", amount = 0.15 },
		},
	},
	{
		id = "capeline_boing_attack",
		name = "Up You Go",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.7 }, { op = "COMBO", state = "HIGH_FLOAT" } },
	},
	{
		id = "capeline_kettle_attack",
		name = "Hot Handshake",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "FRONT",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.85 } },
	},
	{
		id = "capeline_wallflower_attack",
		name = "Who Did That?",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "LOWEST_HP",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.75 } },
	},

	{
		id = "capeline_headline_attack",
		name = "Hot Scoop",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "FRONT",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.9 } },
	},
	{
		id = "capeline_headline_skill",
		name = "HEROES LOSE PUNCH!",
		slot = "SKILL",
		target = "AOE_ENEMY",
		hits = 1,
		cooldown = 3,
		initialCooldown = 2,
		template = "AOE_DOMAIN_BURST",
		effects = {
			{ op = "DAMAGE", mult = 0.4 },
			{ op = "STATUS", status = "ATTACK_DOWN", amount = 0.2 },
		},
	},
	{
		id = "capeline_headline_skill2",
		name = "CITY TAKES A NAP!",
		slot = "SKILL",
		target = "AOE_ENEMY",
		hits = 1,
		cooldown = 3,
		template = "AOE_DOMAIN_BURST",
		effects = {
			{ op = "DAMAGE", mult = 0.35 },
			{ op = "STATUS", status = "SLEEP", chance = 0.25, duration = 1 },
		},
	},
	{
		id = "capeline_headline_skill3",
		name = "VILLAINS WIN! (MAYBE)",
		slot = "SKILL",
		target = "AOE_ENEMY",
		hits = 2,
		cooldown = 3,
		template = "AOE_DOMAIN_BURST",
		effects = { { op = "DAMAGE", mult = 0.65 } },
	},
	-- Picks up whoever Boing throws in the air.
	{
		id = "capeline_headline_chase",
		name = "Photo Finish",
		slot = "CHASE",
		hits = 1,
		triggers = { "HIGH_FLOAT" },
		template = "AIR_INTERCEPT_JUGGLE",
		effects = { { op = "DAMAGE", mult = 0.24 } },
	},

	{
		id = "capeline_first_attack",
		name = "Quick Rescue",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 3,
		effects = { { op = "DAMAGE", mult = 0.95 } },
	},
	{
		id = "capeline_first_skill",
		name = "Everywhere At Once",
		slot = "SKILL",
		target = "AOE_ENEMY",
		hits = 3,
		cooldown = 3,
		effects = { { op = "DAMAGE", mult = 0.6 } },
	},
	-- The last bit of strength, and nothing left for the guard.
	{
		id = "capeline_first_skill2",
		name = "One More Save",
		slot = "SKILL",
		target = "SINGLE_ENEMY",
		hits = 3,
		cooldown = 3,
		effects = {
			{ op = "DAMAGE", mult = 1.35 },
			{ op = "STATUS", status = "DEFENSE_DOWN", amount = 0.3, duration = 3, scope = "SELF" },
		},
	},
	{
		id = "capeline_first_ult",
		name = "Poster Pose",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 3,
		template = "AOE_DOMAIN_BURST",
		effects = { { op = "DAMAGE", mult = 0.75 }, { op = "STATUS", status = "DEFENSE_DOWN", amount = 0.15 } },
	},
	-- Boing throws, Number One is already there.
	{
		id = "capeline_first_chase",
		name = "I've Got It!",
		slot = "CHASE",
		hits = 2,
		triggers = { "HIGH_FLOAT" },
		effects = { { op = "DAMAGE", mult = 0.36 } },
	},
}

return { mobs = mobs, moves = moves }
