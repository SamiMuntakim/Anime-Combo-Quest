--!strict
-- The enemies of Eclipse Keep and their moves: gloomy knights who are bad at being
-- gloomy. They wear a team down, so nearly every trick is about lasting longer.
-- Who does what, and why: docs/worlds/eclipsekeep.md.

local Crew = require("../Crew")
local Types = require("../../BattleSim/Types")

local crew = Crew("eclipse", "Eclipse Knights")

local mobs: { Crew.MobDef } = {
	crew("squire", "Gloam", "Gloomy Squire", "DARK", 580, 350, 50, nil, {
		id = "eclipse_squire_trick",
		name = "Now I'm Really Sad",
		text = "Hits harder for a while when a friend falls.",
		onAllyDefeated = { { op = "STATUS", status = "ATTACK_UP", amount = 0.2, duration = 3 } },
	}),
	crew("bones", "Drafty", "Chilly Skeleton", "WATER", 560, 360, 45, nil, {
		id = "eclipse_bones_trick",
		name = "Some Assembly Required",
		text = "Once, falls to pieces and puts himself back together.",
		lastStand = { { op = "HEAL", scale = "MAX_HP", mult = 0.25 } },
	}),
	crew("armor", "Clank", "Empty Armor", "WIND", 840, 330, 90, nil, {
		id = "eclipse_armor_trick",
		name = "Spare Plates",
		text = "Starts behind a Shield and bolts on a new one every 3rd turn.",
		onBattleStart = { { op = "SHIELD", scale = "MAX_HP", mult = 0.22 } },
		onTurns = { every = 3, effects = { { op = "SHIELD", scale = "MAX_HP", mult = 0.15 } } },
	}),
	crew("crow", "Mope", "Crow Keeper", "DARK", 560, 370, 45),
	crew("archer", "Smolder", "Torch Archer", "FIRE", 560, 360, 40),
	crew("knight", "Sir Sulk", "Sulking Knight", "WATER", 860, 350, 80, nil, {
		id = "eclipse_knight_trick",
		name = "Leave Me Alone!",
		text = "The more HP he has lost, the harder he hits. Finish him fast!",
		damagePerMissingHp = { step = 0.1, bonus = 0.06, max = 0.5 },
	}),
	crew("candle", "Taper", "Candle Keeper", "LIGHT", 640, 240, 60, nil, {
		id = "eclipse_candle_trick",
		name = "One More Match",
		text = "Once, lights up a fallen friend again. Beat Taper first!",
		reviveAlly = { hp = 0.4 },
	}),
	crew("minstrel", "Dirge", "Sleepy Minstrel", "WIND", 580, 350, 45),

	-- He gets weaker armour and stronger arms with every plate he loses.
	crew("rust", "Sir Rust", "Elite Door Guard", "FIRE", 1150, 360, 110, { "SKILL" }, {
		id = "eclipse_rust_trick",
		name = "Older Than The Door",
		text = "Armor falls off at 65% and 30% HP: he hits harder, but takes more damage.",
		onBattleStart = { { op = "SHIELD", scale = "MAX_HP", mult = 0.2 } },
		phases = {
			{
				below = 0.65,
				name = "Clonk! My Helmet!",
				moves = { SKILL = "eclipse_rust_skill2" },
				effects = {
					{ op = "CLEANSE", count = 2 },
					{ op = "STATUS", status = "DEFENSE_DOWN", scope = "SELF", amount = 0.25, duration = 9 },
					{ op = "STATUS", status = "ATTACK_UP", amount = 0.15, duration = 9 },
				},
			},
			{
				below = 0.3,
				name = "Oh No, My Breastplate!",
				moves = { ATTACK = "eclipse_rust_attack2" },
				effects = {
					{ op = "STATUS", status = "DEFENSE_DOWN", scope = "SELF", amount = 0.5, duration = 9 },
					{ op = "SKILL_CHARGE", count = 3 },
				},
			},
		},
	}),
	-- Beat his knights in an order that makes the one he calls back worth little.
	crew("king", "The Last King", "Elite Ruler", "DARK", 1250, 360, 90, { "SKILL", "CHASE" }, {
		id = "eclipse_king_trick",
		name = "An Unfinished Story",
		text = "Once, calls a fallen knight back. At half HP: Shields for his side, 2 boosts off yours.",
		reviveAlly = { hp = 0.45 },
		phases = {
			{
				below = 0.5,
				name = "The Sun Goes Dark!",
				moves = { SKILL = "eclipse_king_skill2" },
				effects = {
					{ op = "DISPEL", count = 2, scope = "ENEMIES" },
					{ op = "SHIELD", scale = "MAX_HP", mult = 0.12, scope = "ALLIES" },
				},
			},
			{
				below = 0.25,
				name = "It Can't End Here!",
				holds = true,
				effects = {
					{ op = "CLEANSE", count = 3 },
					{ op = "HEAL", scale = "MAX_HP", mult = 0.12, scope = "ALLIES" },
				},
			},
		},
	}),
}

local moves: { Types.MoveDef } = {
	{
		id = "eclipse_squire_attack",
		name = "Sad Little Bonk",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "FRONT",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.75 } },
	},
	{
		id = "eclipse_bones_attack",
		name = "Rattle Kick",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "BACK",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.8 }, { op = "COMBO", state = "KNOCKBACK" } },
	},
	{
		id = "eclipse_armor_attack",
		name = "Hollow Clang",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "FRONT",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.8 } },
	},
	-- Takes the best thing first: a Shield, then stances, then Attack Up.
	{
		id = "eclipse_crow_attack",
		name = "Ooh, Shiny!",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		effects = { { op = "DISPEL", count = 1 }, { op = "DAMAGE", mult = 0.8 } },
	},
	{
		id = "eclipse_archer_attack",
		name = "Candle Arrow",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "BACK",
		hits = 1,
		template = "PROJECTILE_VOLLEY",
		effects = { { op = "DAMAGE", mult = 0.65 }, { op = "STATUS", status = "BURN" } },
	},
	{
		id = "eclipse_knight_attack",
		name = "Go Away Slam",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "FRONT",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.8 }, { op = "COMBO", state = "KNOCKDOWN" } },
	},
	{
		id = "eclipse_candle_attack",
		name = "Cozy Light",
		slot = "ATTACK",
		target = "LOWEST_HP_ALLY",
		hits = 0,
		template = "SUPPORT_AURA_PULSE",
		effects = { { op = "HEAL", scale = "MAX_HP", mult = 0.12 } },
	},
	{
		id = "eclipse_minstrel_attack",
		name = "Song Number 400",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		template = "PROJECTILE_VOLLEY",
		effects = { { op = "DAMAGE", mult = 0.75 }, { op = "STATUS", status = "SLEEP", chance = 0.4 } },
	},

	{
		id = "eclipse_rust_attack",
		name = "Squeaky Swing",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "FRONT",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.95 } },
	},
	{
		id = "eclipse_rust_skill",
		name = "Nobody Gets In",
		slot = "SKILL",
		target = "SPLASH_ENEMY",
		aim = "FRONT",
		hits = 1,
		cooldown = 3,
		effects = {
			{ op = "DAMAGE", mult = 1.1, scope = "PRIMARY" },
			{ op = "DAMAGE", mult = 0.5, scope = "OTHERS" },
			{ op = "COMBO", state = "KNOCKBACK" },
		},
	},
	{
		id = "eclipse_rust_skill2",
		name = "Can't See A Thing!",
		slot = "SKILL",
		target = "AOE_ENEMY",
		hits = 2,
		cooldown = 3,
		effects = { { op = "DAMAGE", mult = 0.75 } },
	},
	{
		id = "eclipse_rust_attack2",
		name = "Light As A Feather",
		slot = "ATTACK",
		target = "SPLASH_ENEMY",
		hits = 2,
		effects = {
			{ op = "DAMAGE", mult = 0.95, scope = "PRIMARY" },
			{ op = "DAMAGE", mult = 0.45, scope = "OTHERS" },
		},
	},
	{
		id = "eclipse_king_attack",
		name = "Heavy Crown",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.95 }, { op = "STATUS", status = "DEFENSE_DOWN", amount = 0.2 } },
	},
	{
		id = "eclipse_king_skill",
		name = "Royal Sigh",
		slot = "SKILL",
		target = "AOE_ENEMY",
		hits = 2,
		cooldown = 4,
		effects = { { op = "DAMAGE", mult = 0.6 }, { op = "STATUS", status = "ATTACK_DOWN", amount = 0.2 } },
	},
	{
		id = "eclipse_king_skill2",
		name = "Total Eclipse",
		slot = "SKILL",
		target = "AOE_ENEMY",
		hits = 3,
		cooldown = 3,
		effects = { { op = "DAMAGE", mult = 0.75 }, { op = "STATUS", status = "BURN", chance = 0.5 } },
	},
	-- Picks up whoever Sir Sulk slams.
	{
		id = "eclipse_king_chase",
		name = "And Another Thing",
		slot = "CHASE",
		hits = 2,
		triggers = { "KNOCKDOWN" },
		effects = { { op = "DAMAGE", mult = 0.36 } },
	},
}

return { mobs = mobs, moves = moves }
