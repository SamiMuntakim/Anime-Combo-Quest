--!strict
-- The enemies of The Blank Page and their moves: what lies on a drawing table, and
-- the one who sits at it. The Editor goes through four drafts; each brings back
-- a few of the older worlds. Design page: docs/worlds/blankpage.md.

local Crew = require("../Crew")
local Types = require("../../BattleSim/Types")

local crew = Crew("blank", "The Blank Page")

local mobs: { Crew.MobDef } = {
	crew("sketch", "Doodle", "Unfinished Sketch", "WIND", 600, 310, 45, nil, {
		id = "blank_sketch_trick",
		name = "Ink Me In!",
		text = "Only pencil lines. On every 3rd turn it gets inked: a Shield and much more ATK.",
		onTurns = {
			every = 3,
			effects = {
				{ op = "SHIELD", scale = "MAX_HP", mult = 0.2 },
				{ op = "STATUS", status = "ATTACK_UP", amount = 0.6 },
			},
		},
	}),
	crew("eraser", "Scrub", "Eraser", "LIGHT", 860, 340, 80),
	crew("border", "Gutter", "Panel Border", "WATER", 880, 300, 105, nil, {
		id = "blank_border_trick",
		name = "Inside The Lines",
		text = "Every 2nd turn, draws a frame around its team: a Shield for everyone.",
		onTurns = {
			every = 2,
			effects = { { op = "SHIELD", scale = "MAX_HP", mult = 0.12, scope = "ALLIES" } },
		},
	}),
	crew("bubble", "Hush", "Empty Speech Bubble", "WATER", 580, 350, 45),
	crew("ruler", "Angle", "Ruler", "FIRE", 660, 370, 70, nil, {
		id = "blank_ruler_trick",
		name = "Measured Exactly",
		text = "No move takes more than a tenth of its HP. Every chase counts by itself: chain it!",
		damageCap = 0.1,
	}),
	crew("extra", "Bob", "Person In The Background", "WIND", 560, 330, 45, nil, {
		id = "blank_extra_trick",
		name = "Just Passing By",
		text = "Nobody notices Bob, so nothing hits him while a friend stands. Beat them first!",
		immuneWhile = {},
	}),
	crew("tracer", "Tracy", "Tracing Paper", "LIGHT", 640, 300, 60, nil, {
		id = "blank_tracer_trick",
		name = "Traced Again",
		text = "Once, traces a fallen friend, who gets back up. Beat Tracy first!",
		reviveAlly = { hp = 0.4 },
	}),
	crew("blot", "Splot", "Spilled Ink", "DARK", 560, 350, 40, nil, {
		id = "blank_blot_trick",
		name = "Spreading Stain",
		text = "Heals each round its ink poisons somebody. Beat it early, or Cleanse!",
		onInflict = {
			status = "POISON",
			oncePerRound = true,
			effects = { { op = "HEAL", scale = "MAX_HP", mult = 0.1 } },
		},
	}),

	crew("redpen", "Red Pen", "Elite Corrector", "FIRE", 1200, 370, 80, { "SKILL", "ULT" }, {
		id = "blank_redpen_trick",
		name = "See Me After Class",
		text = "Whoever ends a chain of 2 on it hits softer. From half HP on, its Skill hits everyone.",
		onChained = {
			chases = 2,
			effects = { { op = "STATUS", status = "ATTACK_DOWN", amount = 0.2 } },
		},
		phases = {
			{
				below = 0.5,
				name = "Corrections, Page Two!",
				effects = {
					{ op = "CLEANSE", count = 2 },
					{ op = "SHIELD", scale = "MAX_HP", mult = 0.12 },
				},
				moves = { SKILL = "blank_redpen_skill2" },
			},
		},
	}),
	crew("editor", "The Editor", "Elite Author", "LIGHT", 1300, 370, 90, { "SKILL", "ULT" }, {
		id = "blank_editor_trick",
		name = "Four Drafts",
		text = "New draft at 75%, 50% and 30% HP: a Shield and a new Skill. The last one is the finale!",
		phases = {
			{
				below = 0.75,
				name = "Second Draft!",
				effects = { { op = "SHIELD", scale = "MAX_HP", mult = 0.1 } },
				moves = { SKILL = "blank_editor_skill2" },
			},
			{
				below = 0.5,
				name = "Third Draft!",
				effects = {
					{ op = "CLEANSE", count = 2 },
					{ op = "SHIELD", scale = "MAX_HP", mult = 0.12, scope = "ALLIES" },
				},
				moves = { SKILL = "blank_editor_skill3" },
			},
			{
				below = 0.3,
				name = "The Final Draft!",
				holds = true,
				effects = {
					{ op = "CLEANSE", count = 3 },
					{ op = "SHIELD", scale = "MAX_HP", mult = 0.1 },
				},
				moves = { SKILL = "blank_editor_skill4", ULT = "blank_editor_ult2" },
			},
		},
	}),
}

local moves: { Types.MoveDef } = {
	{
		id = "blank_sketch_attack",
		name = "Scribble",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "FRONT",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.7 } },
	},
	{
		id = "blank_eraser_attack",
		name = "Rub It Out",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		template = "GROUND_SLAM_SHOCKWAVE",
		effects = { { op = "DISPEL", count = 2 }, { op = "DAMAGE", mult = 0.85 } },
	},
	{
		id = "blank_border_attack",
		name = "Hard Edge",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "FRONT",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.75 }, { op = "COMBO", state = "KNOCKBACK" } },
	},
	{
		id = "blank_bubble_attack",
		name = "Dot Dot Dot",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		template = "PROJECTILE_VOLLEY",
		effects = { { op = "DAMAGE", mult = 0.65 }, { op = "STATUS", status = "SLEEP", chance = 0.35, duration = 1 } },
	},
	{
		id = "blank_ruler_attack",
		name = "Straight Line",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "BACK",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.7 } },
	},
	{
		id = "blank_extra_attack",
		name = "Oops, Sorry",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.75 } },
	},
	{
		id = "blank_tracer_attack",
		name = "Go Over It Twice",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 2,
		template = "PROJECTILE_VOLLEY",
		effects = {
			{ op = "DAMAGE", mult = 0.7 },
			{ op = "HEAL", scale = "MAX_HP", mult = 0.06, scope = "LOWEST_HP_ALLY" },
		},
	},
	{
		id = "blank_blot_attack",
		name = "Splat",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.7 }, { op = "STATUS", status = "POISON" } },
	},

	{
		id = "blank_redpen_attack",
		name = "Strike Through",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		effects = { { op = "DISPEL", count = 1 }, { op = "DAMAGE", mult = 0.95 } },
	},
	-- Lasts 2 so that it covers the target's next turn.
	{
		id = "blank_redpen_skill",
		name = "Say That Again, Properly",
		slot = "SKILL",
		target = "SINGLE_ENEMY",
		hits = 2,
		cooldown = 3,
		effects = { { op = "DAMAGE", mult = 1.3 }, { op = "STATUS", status = "SILENCE", duration = 2 } },
	},
	{
		id = "blank_redpen_skill2",
		name = "Everything Is Wrong",
		slot = "SKILL",
		target = "AOE_ENEMY",
		hits = 3,
		cooldown = 3,
		effects = {
			{ op = "DAMAGE", mult = 0.65 },
			{ op = "STATUS", status = "DEFENSE_DOWN", amount = 0.2 },
		},
	},
	{
		id = "blank_redpen_ult",
		name = "Zero Out Of Ten",
		slot = "ULT",
		target = "SINGLE_ENEMY",
		aim = "LOWEST_HP",
		hits = 4,
		template = "BLINK_SLASHES",
		effects = { { op = "DAMAGE", mult = 1.6 } },
	},

	{
		id = "blank_editor_attack",
		name = "Cross Out",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		effects = { { op = "DISPEL", count = 1 }, { op = "DAMAGE", mult = 0.9 } },
	},
	-- First draft: a wave from Redwake Harbor and the smoke of Duskveil.
	{
		id = "blank_editor_skill",
		name = "High Tide, Low Smoke",
		slot = "SKILL",
		target = "AOE_ENEMY",
		hits = 2,
		cooldown = 3,
		effects = { { op = "DAMAGE", mult = 0.55 }, { op = "STATUS", status = "DODGE", scope = "SELF" } },
	},
	-- Second draft: the court files somebody, the train is late, the name is crossed out.
	{
		id = "blank_editor_skill2",
		name = "Filed, Late, Crossed Out",
		slot = "SKILL",
		target = "SINGLE_ENEMY",
		hits = 3,
		cooldown = 3,
		effects = {
			{ op = "DAMAGE", mult = 1.2 },
			{ op = "STATUS", status = "SILENCE", duration = 2 },
		},
	},
	-- Third draft: something steps over the wall, and no hero is quick enough.
	{
		id = "blank_editor_skill3",
		name = "Over The Wall It Steps",
		slot = "SKILL",
		target = "SPLASH_ENEMY",
		aim = "FRONT",
		hits = 2,
		cooldown = 3,
		effects = {
			{ op = "DAMAGE", mult = 1.1, scope = "PRIMARY" },
			{ op = "DAMAGE", mult = 0.6, scope = "OTHERS" },
			{ op = "STATUS", status = "DEFENSE_DOWN", amount = 0.25 },
		},
	},
	-- Final draft: the tournament's last round under a black sun.
	{
		id = "blank_editor_skill4",
		name = "Last Round, Black Sun",
		slot = "SKILL",
		target = "AOE_ENEMY",
		hits = 4,
		cooldown = 3,
		effects = { { op = "DAMAGE", mult = 0.6 }, { op = "STATUS", status = "BURN" } },
	},
	{
		id = "blank_editor_ult",
		name = "Please Turn The Page",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 3,
		template = "BLINK_STORM",
		effects = { { op = "DAMAGE", mult = 0.7 } },
	},
	-- Ready two turns after the final draft began, so there is time to Shield up.
	{
		id = "blank_editor_ult2",
		name = "The End",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 5,
		initialCooldown = 2,
		template = "BLACK_FLAME",
		effects = { { op = "DAMAGE", mult = 1 } },
	},
}

return { mobs = mobs, moves = moves }
