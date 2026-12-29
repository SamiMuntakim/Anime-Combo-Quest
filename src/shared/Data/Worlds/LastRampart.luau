--!strict
-- The enemies of The Last Rampart and their moves: the people who guard the wall, and
-- the giants who keep leaning on it. Few enemies, big ones; docs/worlds/lastrampart.md
-- says what each of them teaches.

local Crew = require("../Crew")
local Types = require("../../BattleSim/Types")

local guard = Crew("rampart", "Wall Watch")
local giant = Crew("rampart", "Giants Next Door")

local mobs: { Crew.MobDef } = {
	guard("scout", "Swoop", "Rope Scout", "WIND", 620, 360, 50, nil, {
		id = "rampart_scout_passive",
		name = "On A Rope",
		text = "Hangs on a rope and can't be launched into the air. Knock Swoop down or back!",
		immuneComboStates = { "HIGH_FLOAT", "LOW_FLOAT" },
	}),
	guard("gunner", "Fuse", "Cannoneer", "FIRE", 580, 360, 40),
	guard("drummer", "Tumtum", "Wall Drummer", "FIRE", 800, 320, 60, nil, {
		id = "rampart_drummer_passive",
		name = "Boom Boom Boom",
		text = "Every 2nd turn, his drum makes his whole team hit harder.",
		onTurns = {
			every = 2,
			effects = { { op = "STATUS", status = "ATTACK_UP", amount = 0.15, scope = "ALLIES" } },
		},
	}),
	guard("cook", "Grandpa Ladle", "Wall Cook", "LIGHT", 640, 240, 60, nil, {
		id = "rampart_cook_passive",
		name = "Smells Like Dinner",
		text = "Once, the smell of soup gets a beaten friend back up. Beat him first!",
		reviveAlly = { hp = 0.35 },
	}),
	guard("brick", "Wally", "Piece of the Wall", "DARK", 980, 270, 100, nil, {
		id = "rampart_brick_passive",
		name = "I Am A Wall",
		text = "Takes 30% of every hit aimed at his friends. Walls do that.",
		protects = { share = 0.3 },
	}),
	guard("kettle", "Puff", "Steam Keeper", "WATER", 620, 330, 50),
	-- The giants fight alone: they fill their side of the arena (client Battle/Stage).
	giant("stomper", "Tiny", "Smallest Giant", "WIND", 3600, 420, 70, nil, {
		id = "rampart_stomper_passive",
		name = "Bigger Than A House",
		text = "No hit takes over a tenth of his HP, and Poison does nothing. Chain him!",
		damageCap = 0.1,
		immuneStatuses = { "POISON" },
	}),
	giant("peeper", "Peeka", "Giant Who Peeks", "LIGHT", 3600, 530, 60, nil, {
		id = "rampart_peeper_passive",
		name = "I Saw That",
		text = "Whoever ends a chain of 2 on her gets a Mark and a hard poke. Poison does nothing.",
		onChained = { chases = 2, effects = { { op = "STATUS", status = "MARK" } } },
		damageVsStatus = { MARK = 0.5 },
		immuneStatuses = { "POISON" },
	}),
	giant("breaker", "Doorstep", "Elite Giant Visitor", "WATER", 4200, 420, 80, { "SKILL" }, {
		id = "rampart_breaker_passive",
		name = "Wobbly Knees",
		text = "Three chases in a chain cost him a turn. No hit takes over 8% of his HP. Poison-proof.",
		onChained = { chases = 3, effects = { { op = "STATUS", status = "STUN", scope = "SELF" } } },
		damageCap = 0.08,
		immuneStatuses = { "POISON" },
		phases = {
			{
				below = 0.6,
				name = "Is Nobody Home?",
				moves = { SKILL = "rampart_breaker_skill2" },
				effects = { { op = "SHIELD", scale = "MAX_HP", mult = 0.1 }, { op = "CLEANSE", count = 3 } },
			},
			-- He has never tried the handle. It opens on him, too.
			{
				below = 0.3,
				name = "Oh! It's A Pull Door",
				effects = {
					{ op = "STATUS", status = "ATTACK_UP", amount = 0.2 },
					{ op = "STATUS", status = "DEFENSE_DOWN", amount = 0.3, scope = "SELF" },
				},
			},
		},
	}),
	-- He holds the line: for his friends, then for the wall, then on one last HP.
	guard("commander", "Commander Holdfast", "Elite Gatekeeper", "LIGHT", 1350, 360, 100, { "SKILL", "ULT" }, {
		id = "rampart_commander_passive",
		name = "The Last Line",
		text = "Takes 30% of his friends' hits, and gets up once from any blow. Save a chain!",
		protects = { share = 0.3 },
		phases = {
			{
				below = 0.6,
				name = "Hold The Line",
				effects = { { op = "SHIELD", scale = "MAX_HP", mult = 0.12, scope = "ALLIES" } },
			},
			{
				below = 0.3,
				name = "Nobody Leaves",
				moves = { SKILL = "rampart_commander_skill2" },
				effects = { { op = "CLEANSE", count = 3 }, { op = "SKILL_CHARGE" } },
			},
		},
		lastStand = { { op = "SHIELD", scale = "MAX_HP", mult = 0.12 } },
	}),
}

local moves: { Types.MoveDef } = {
	{
		id = "rampart_scout_attack",
		name = "Rope Swing",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "BACK",
		hits = 1,
		template = "PROJECTILE_VOLLEY",
		effects = { { op = "DAMAGE", mult = 0.85 }, { op = "COMBO", state = "KNOCKBACK" } },
	},
	{
		id = "rampart_gunner_attack",
		name = "Cannonball",
		slot = "ATTACK",
		target = "SPLASH_ENEMY",
		hits = 1,
		template = "PROJECTILE_VOLLEY",
		effects = {
			{ op = "DAMAGE", mult = 0.8, scope = "PRIMARY" },
			{ op = "DAMAGE", mult = 0.4, scope = "OTHERS" },
		},
	},
	{
		id = "rampart_drummer_attack",
		name = "Drum Solo",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "FRONT",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.7 } },
	},
	{
		id = "rampart_cook_attack",
		name = "Hot Soup",
		slot = "ATTACK",
		target = "LOWEST_HP_ALLY",
		hits = 0,
		template = "SUPPORT_AURA_PULSE",
		effects = { { op = "SHIELD", scale = "MAX_HP", mult = 0.1 } },
	},
	{
		id = "rampart_brick_attack",
		name = "Loose Brick",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "FRONT",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.65 } },
	},
	{
		id = "rampart_kettle_attack",
		name = "Warm Steam",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "BACK",
		hits = 1,
		template = "PROJECTILE_VOLLEY",
		effects = { { op = "DAMAGE", mult = 0.75 }, { op = "STATUS", status = "SLEEP", chance = 0.5 } },
	},
	{
		id = "rampart_stomper_attack",
		name = "Sorry, Didn't See You",
		slot = "ATTACK",
		target = "SPLASH_ENEMY",
		aim = "FRONT",
		hits = 1,
		effects = {
			{ op = "DAMAGE", mult = 0.8, scope = "PRIMARY" },
			{ op = "DAMAGE", mult = 0.5, scope = "OTHERS" },
			{ op = "COMBO", state = "KNOCKDOWN" },
		},
	},
	{
		id = "rampart_peeper_attack",
		name = "Curious Poke",
		slot = "ATTACK",
		target = "SPLASH_ENEMY",
		aim = "MARKED",
		hits = 1,
		template = "PROJECTILE_VOLLEY",
		effects = {
			{ op = "DAMAGE", mult = 0.7, scope = "PRIMARY" },
			{ op = "DAMAGE", mult = 0.5, scope = "OTHERS" },
			{ op = "STATUS", status = "DEFENSE_DOWN", amount = 0.2, scope = "PRIMARY" },
		},
	},
	{
		id = "rampart_breaker_attack",
		name = "Polite Knock",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "FRONT",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 1.05 }, { op = "COMBO", state = "KNOCKBACK" } },
	},
	{
		id = "rampart_breaker_skill",
		name = "Wipe Your Feet",
		slot = "SKILL",
		target = "SPLASH_ENEMY",
		aim = "FRONT",
		hits = 1,
		cooldown = 3,
		effects = {
			{ op = "DAMAGE", mult = 1.2, scope = "PRIMARY" },
			{ op = "DAMAGE", mult = 0.55, scope = "OTHERS" },
			{ op = "COMBO", state = "KNOCKDOWN" },
		},
	},
	-- From half HP on: the whole street hears it.
	{
		id = "rampart_breaker_skill2",
		name = "KNOCK KNOCK KNOCK",
		slot = "SKILL",
		target = "AOE_ENEMY",
		hits = 3,
		cooldown = 3,
		effects = { { op = "DAMAGE", mult = 0.7 }, { op = "STATUS", status = "DEFENSE_DOWN", amount = 0.2 } },
	},
	{
		id = "rampart_commander_attack",
		name = "Not One Step",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "FRONT",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.95 }, { op = "STATUS", status = "ATTACK_DOWN", amount = 0.15 } },
	},
	{
		id = "rampart_commander_skill",
		name = "Shoulder To Shoulder",
		slot = "SKILL",
		target = "AOE_ALLY",
		hits = 0,
		cooldown = 4,
		template = "SUPPORT_AURA_PULSE",
		effects = {
			{ op = "SHIELD", scale = "MAX_HP", mult = 0.1 },
			{ op = "STATUS", status = "DEFENSE_UP", amount = 0.2 },
		},
	},
	-- Below 30% HP he stops shielding and starts swinging.
	{
		id = "rampart_commander_skill2",
		name = "Hold It Alone",
		slot = "SKILL",
		target = "SPLASH_ENEMY",
		aim = "FRONT",
		hits = 1,
		cooldown = 3,
		effects = {
			{ op = "DAMAGE", mult = 1.25, scope = "PRIMARY" },
			{ op = "DAMAGE", mult = 0.6, scope = "OTHERS" },
			{ op = "COMBO", state = "KNOCKBACK" },
		},
	},
	{
		id = "rampart_commander_ult",
		name = "Close The Gate",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 2,
		initialCooldown = 2,
		effects = { { op = "DAMAGE", mult = 0.85 }, { op = "COMBO", state = "KNOCKDOWN" } },
	},
}

return { mobs = mobs, moves = moves }
