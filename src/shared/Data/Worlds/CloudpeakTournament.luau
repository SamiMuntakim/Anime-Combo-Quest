--!strict
-- The enemies of Cloudpeak Tournament and their moves. The mountain's idea: power
-- that is announced first. Fighters charge up for everyone to see, so the player can
-- Stun them, chain them out of it, shield, or win before it comes.
--
-- Both bosses count in threes: a warm-up (Skill, only Attack Up on themselves), a
-- blast (Ult), an Attack. The blast is weak without the warm-up, and Attack Up
-- lasts just long enough for the very next turn, so a lost turn wastes it. That is
-- why the cooldowns below are what they are: keep a Skill one turn ahead of its Ult.

local Crew = require("../Crew")
local Types = require("../../BattleSim/Types")

local crew = Crew("cloudpeak", "Cloudpeak Fighters")

-- What Ping has, Pong has.
local function upYouGet(key: string, other: string): Types.PassiveDef
	return {
		id = `cloudpeak_{key}_trick`,
		name = "Up You Get",
		text = `Once, pulls {other} back into the ring. Beat both twins close together!`,
		reviveAlly = { hp = 0.4 },
	}
end

local mobs: { Crew.MobDef } = {
	crew("charger", "Hum", "Very Long Charger", "WIND", 640, 330, 50, nil, {
		id = "cloudpeak_charger_trick",
		name = "Huuuuuge Shout",
		text = "Charges, then shouts at everyone every 3rd turn. Win first, or Stun to delay it!",
		onTurns = { every = 3, effects = { { op = "DAMAGE", mult = 0.9, scope = "ENEMIES" } } },
	}),
	crew("pusher", "Bump", "Ring Pusher", "WATER", 860, 320, 100, nil, {
		id = "cloudpeak_pusher_trick",
		name = "Ring Out",
		text = "Goes for the weakest and hits much harder under 40% HP. Keep everyone healthy!",
		damageVsLowHp = { below = 0.4, bonus = 0.6 },
	}),
	crew("ping", "Ping", "Tag-Team Twin", "FIRE", 620, 360, 50, nil, upYouGet("ping", "Pong")),
	crew("pong", "Pong", "Tag-Team Twin", "WATER", 620, 360, 50, nil, upYouGet("pong", "Ping")),
	crew("granny", "Granny Plum", "Retired Champion", "DARK", 700, 340, 60, nil, {
		id = "cloudpeak_granny_trick",
		name = "Back In My Day",
		text = "Every 2nd turn, tells a long story. Somebody falls asleep.",
		onTurns = { every = 2, effects = { { op = "STATUS", status = "SLEEP", scope = "RANDOM_ENEMY" } } },
	}),
	crew("mascot", "Fluffo", "Tournament Mascot", "LIGHT", 900, 310, 80, nil, {
		id = "cloudpeak_mascot_trick",
		name = "Extra Fluffy",
		text = "No move takes more than a tenth of its HP. Every chase counts by itself: chain it!",
		damageCap = 0.1,
	}),
	crew("caller", "Lou", "Loud Commentator", "WIND", 560, 260, 50, nil, {
		id = "cloudpeak_caller_trick",
		name = "Don't Hit The Host",
		text = "Can't be hurt while a fighter stands, and cheers them on. Beat the others first!",
		immuneWhile = {},
	}),
	crew("flick", "Flick", "Nearly Golden", "FIRE", 640, 370, 50, nil, {
		id = "cloudpeak_flick_trick",
		name = "Any Second Now",
		text = "At half HP the hair goes up: heals a bit and gets a stronger Attack.",
		phases = {
			{
				below = 0.5,
				name = "The Hair Goes Up!",
				moves = { ATTACK = "cloudpeak_flick_attack2" },
				effects = { { op = "HEAL", scale = "MAX_HP", mult = 0.15 } },
			},
		},
	}),

	crew("comet", "Comet", "Elite Fast Talker", "FIRE", 1150, 360, 75, { "SKILL", "ULT", "CHASE" }, {
		id = "cloudpeak_comet_trick",
		name = "Out Of Breath",
		text = "A long speech, then a huge punch. Chase Comet right after the speech to waste it!",
		onChained = { chases = 1, effects = { { op = "STATUS", status = "STUN", scope = "SELF" } } },
		phases = {
			{
				below = 0.5,
				name = "No More Talking!",
				moves = { SKILL = "cloudpeak_comet_skill2" },
				effects = {
					{ op = "CLEANSE", count = 2 },
					{ op = "SHIELD", scale = "MAX_HP", mult = 0.1 },
				},
			},
		},
	}),
	crew("master", "Master Zenith", "Elite Noodle Master", "LIGHT", 1250, 360, 85, { "SKILL", "ULT" }, {
		id = "cloudpeak_master_trick",
		name = "Mind My Soup",
		text = "Silly warm-up, then a blast, bigger each time. A chain of 2 in between spoils it!",
		onChained = { chases = 2, effects = { { op = "STATUS", status = "STUN", scope = "SELF" } } },
		phases = {
			{
				below = 0.55,
				name = "Now With My Toe!",
				moves = { SKILL = "cloudpeak_master_skill2", ULT = "cloudpeak_master_ult2" },
				effects = { { op = "CLEANSE", count = 2 }, { op = "SHIELD", scale = "MAX_HP", mult = 0.08 } },
			},
			{
				below = 0.27,
				name = "The Soup Is Finished!",
				holds = true,
				moves = { SKILL = "cloudpeak_master_skill3", ULT = "cloudpeak_master_ult3" },
				effects = { { op = "CLEANSE", count = 2 }, { op = "SHIELD", scale = "MAX_HP", mult = 0.08 } },
			},
		},
	}),
}

local moves: { Types.MoveDef } = {
	{
		id = "cloudpeak_charger_attack",
		name = "Still Charging",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "FRONT",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.45 } },
	},
	{
		id = "cloudpeak_pusher_attack",
		name = "Belly Bump",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "LOWEST_HP",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.75 }, { op = "COMBO", state = "KNOCKBACK" } },
	},
	{
		id = "cloudpeak_ping_attack",
		name = "Ping Smash",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "FRONT",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.8 } },
	},
	{
		id = "cloudpeak_pong_attack",
		name = "Pong Return",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "BACK",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.8 } },
	},
	{
		id = "cloudpeak_granny_attack",
		name = "Flying Spoon",
		slot = "ATTACK",
		target = "SPLASH_ENEMY",
		hits = 1,
		template = "PROJECTILE_VOLLEY",
		effects = {
			{ op = "DAMAGE", mult = 0.5, scope = "PRIMARY" },
			{ op = "DAMAGE", mult = 0.25, scope = "OTHERS" },
		},
	},
	{
		id = "cloudpeak_mascot_attack",
		name = "Foam Shield Bonk",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "FRONT",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.8 }, { op = "COMBO", state = "KNOCKDOWN" } },
	},
	{
		id = "cloudpeak_caller_attack",
		name = "What A Fight!",
		slot = "ATTACK",
		target = "AOE_ALLY",
		hits = 0,
		template = "SUPPORT_AURA_PULSE",
		effects = { { op = "STATUS", status = "ATTACK_UP", amount = 0.15 } },
	},
	{
		id = "cloudpeak_flick_attack",
		name = "Practice Kick",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "BACK",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.7 } },
	},
	{
		id = "cloudpeak_flick_attack2",
		name = "Golden Kick",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "FRONT",
		hits = 2,
		effects = { { op = "DAMAGE", mult = 0.85 }, { op = "COMBO", state = "KNOCKBACK" } },
	},

	-- Comet. The Chase picks up whoever Bump or a Quick Jab pushes away.
	{
		id = "cloudpeak_comet_attack",
		name = "Quick Jabs",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 3,
		effects = { { op = "DAMAGE", mult = 0.85 } },
	},
	{
		id = "cloudpeak_comet_skill",
		name = "Very Long Speech",
		slot = "SKILL",
		target = "SELF",
		hits = 0,
		cooldown = 3,
		initialCooldown = 1,
		template = "SUPPORT_AURA_PULSE",
		effects = { { op = "STATUS", status = "ATTACK_UP", amount = 0.6 } },
	},
	{
		id = "cloudpeak_comet_skill2",
		name = "Hundred-ish Punches",
		slot = "SKILL",
		target = "AOE_ENEMY",
		hits = 6,
		cooldown = 3,
		template = "AOE_DOMAIN_BURST",
		effects = { { op = "DAMAGE", mult = 0.6 } },
	},
	{
		id = "cloudpeak_comet_ult",
		name = "And Now, The Punch",
		slot = "ULT",
		target = "SPLASH_ENEMY",
		aim = "FRONT",
		hits = 1,
		cooldown = 3,
		initialCooldown = 2,
		effects = {
			{ op = "DAMAGE", mult = 1.3, scope = "PRIMARY" },
			{ op = "DAMAGE", mult = 0.65, scope = "OTHERS" },
			{ op = "COMBO", state = "KNOCKBACK" },
		},
	},
	{
		id = "cloudpeak_comet_chase",
		name = "Did You See That?",
		slot = "CHASE",
		hits = 2,
		triggers = { "KNOCKBACK" },
		effects = { { op = "DAMAGE", mult = 0.55 } },
	},

	-- Master Zenith: three warm-ups, three blasts, each truly bigger than the last.
	{
		id = "cloudpeak_master_attack",
		name = "Chopstick Tap",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.9 }, { op = "COMBO", state = "KNOCKBACK" } },
	},
	{
		id = "cloudpeak_master_skill",
		name = "Slurps Some Noodles",
		slot = "SKILL",
		target = "SELF",
		hits = 0,
		cooldown = 3,
		initialCooldown = 1,
		template = "SUPPORT_AURA_PULSE",
		effects = { { op = "STATUS", status = "ATTACK_UP", amount = 0.6 } },
	},
	{
		id = "cloudpeak_master_ult",
		name = "Noodle Beam",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 2,
		cooldown = 3,
		initialCooldown = 2,
		template = "BEAM_WAVE_FINISHER",
		effects = { { op = "DAMAGE", mult = 0.6 } },
	},
	{
		id = "cloudpeak_master_skill2",
		name = "Stretches One Toe",
		slot = "SKILL",
		target = "SELF",
		hits = 0,
		cooldown = 3,
		initialCooldown = 1,
		template = "SUPPORT_AURA_PULSE",
		effects = { { op = "STATUS", status = "ATTACK_UP", amount = 0.6 } },
	},
	{
		id = "cloudpeak_master_ult2",
		name = "Big Toe Beam",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 3,
		cooldown = 3,
		initialCooldown = 2,
		template = "BEAM_WAVE_FINISHER",
		effects = { { op = "DAMAGE", mult = 0.75 }, { op = "STATUS", status = "DEFENSE_DOWN", amount = 0.2 } },
	},
	{
		id = "cloudpeak_master_skill3",
		name = "Wobbly Chicken Dance",
		slot = "SKILL",
		target = "SELF",
		hits = 0,
		cooldown = 3,
		initialCooldown = 1,
		template = "SUPPORT_AURA_PULSE",
		effects = { { op = "STATUS", status = "ATTACK_UP", amount = 0.6 } },
	},
	{
		id = "cloudpeak_master_ult3",
		name = "The Actually Big One",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 5,
		cooldown = 3,
		initialCooldown = 2,
		template = "BEAM_WAVE_FINISHER",
		effects = { { op = "DAMAGE", mult = 0.95 } },
	},
}

return { mobs = mobs, moves = moves }
