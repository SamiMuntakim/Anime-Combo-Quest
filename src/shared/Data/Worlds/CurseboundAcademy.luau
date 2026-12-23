--!strict
-- The enemies of Cursebound Academy and their moves. Curses that jump, copy and
-- go off, and a school that has a rule for everything. Tuned with
-- `lune run tools/stage_check`; the design is in docs/worlds/curseboundacademy.md.

local Crew = require("../Crew")
local Types = require("../../BattleSim/Types")

local pupil = Crew("cursebound", "Cursebound Academy")

local mobs: { Crew.MobDef } = {
	pupil("pupil", "Nodd", "Tired Pupil", "WATER", 600, 340, 50),
	pupil("smudge", "Smudge", "Grumpy Curse", "DARK", 580, 330, 40, nil, {
		id = "cursebound_smudge_trick",
		name = "Runny Ink",
		text = "Once a round, its Poison also jumps to somebody else on your team.",
		onInflict = {
			status = "POISON",
			oncePerRound = true,
			effects = { { op = "STATUS", status = "POISON", scope = "RANDOM_ENEMY" } },
		},
	}),
	pupil("locker", "Rattle", "Locker Haunt", "WIND", 560, 380, 40, nil, {
		id = "cursebound_locker_trick",
		name = "Nobody In Here",
		text = "Hides in a locker: can't be hurt while a friend stands. Beat them first!",
		immuneWhile = {},
	}),
	pupil("note", "Nib", "Note Passer", "FIRE", 560, 340, 45),
	pupil("copycat", "Carbon", "Copy Monitor", "LIGHT", 620, 350, 50, nil, {
		id = "cursebound_copycat_trick",
		name = "Right Back At You",
		text = "Once a round, a debuff on Carbon wipes two off and lowers your Attack.",
		onStatusReceived = {
			effects = {
				{ op = "CLEANSE", scope = "SELF", count = 2 },
				{ op = "STATUS", status = "ATTACK_DOWN", amount = 0.25 },
			},
		},
	}),
	pupil("vending", "Clunk", "Machine Guard", "WATER", 900, 320, 100, nil, {
		id = "cursebound_vending_trick",
		name = "Stuck Snack",
		text = "One hit takes at most a tenth of its HP. Keep shaking: chain it!",
		damageCap = 0.1,
	}),
	pupil("janitor", "Mop", "Night Cleaner", "WIND", 640, 330, 55, nil, {
		id = "cursebound_janitor_trick",
		name = "Good As New",
		text = "Once, mops a fallen friend back into shape. Beat Mop first!",
		reviveAlly = { hp = 0.4 },
	}),
	pupil("coach", "Coach Huff", "Gym Teacher", "FIRE", 760, 380, 60, nil, {
		id = "cursebound_coach_trick",
		name = "One More Lap!",
		text = "Once, stays up at 1 HP for a last lap. Save a small hit for it!",
		lastStand = { { op = "STATUS", status = "ATTACK_UP", amount = 0.2 } },
	}),
	pupil("prefect", "Prefect Nix", "Elite Rule Keeper", "LIGHT", 1200, 370, 85, { "SKILL" }, {
		id = "cursebound_prefect_trick",
		name = "Detention!",
		text = "End a chain of 2 on Nix and that hero gets Silence. New rules at 60% and 30% HP.",
		onChained = { chases = 2, effects = { { op = "STATUS", status = "SILENCE", duration = 2 } } },
		phases = {
			{
				below = 0.6,
				name = "Rule 2: No Running!",
				effects = { { op = "SHIELD", scale = "MAX_HP", mult = 0.12, scope = "ALLIES" } },
				moves = { ATTACK = "cursebound_prefect_attack2" },
			},
			{
				below = 0.3,
				name = "Rule 99: No Winning!",
				holds = true,
				effects = { { op = "CLEANSE", count = 3 }, { op = "SHIELD", scale = "MAX_HP", mult = 0.12 } },
				moves = { SKILL = "cursebound_prefect_skill2" },
			},
		},
	}),
	-- Hitting the curses is the way through to Blot: half of it lands on the Headmaster.
	pupil("headmaster", "Headmaster Blot", "Elite Name Keeper", "DARK", 1300, 370, 90, { "SKILL", "ULT" }, {
		id = "cursebound_headmaster_trick",
		name = "Keeper Of Names",
		text = "Takes half of all hits on the Smudges. New room rules at 60% and 30% HP.",
		protects = { ally = "cursebound_smudge", share = 0.5 },
		phases = {
			{
				below = 0.6,
				name = "Rule: No Talking!",
				effects = {
					{ op = "SHIELD", scale = "MAX_HP", mult = 0.1 },
					{ op = "STATUS", status = "SILENCE", duration = 2, scope = "RANDOM_ENEMY" },
				},
				moves = { SKILL = "cursebound_headmaster_skill2" },
			},
			{
				below = 0.3,
				name = "Rule: Nobody Leaves!",
				holds = true,
				effects = {
					{ op = "CLEANSE", count = 3 },
					{ op = "SHIELD", scale = "MAX_HP", mult = 0.12, scope = "ALLIES" },
				},
				moves = { SKILL = "cursebound_headmaster_skill3" },
			},
		},
	}),
}

local moves: { Types.MoveDef } = {
	-- Yawns are catching.
	{
		id = "cursebound_pupil_attack",
		name = "Big Yawn",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "FRONT",
		hits = 1,
		effects = {
			{ op = "DAMAGE", mult = 0.75 },
			{ op = "STATUS", status = "SLEEP", duration = 1, chance = 0.35 },
		},
	},
	{
		id = "cursebound_smudge_attack",
		name = "Ink Splat",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "BACK",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.65 }, { op = "STATUS", status = "POISON" } },
	},
	{
		id = "cursebound_locker_attack",
		name = "Door Slam",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "BACK",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.8 } },
	},
	-- The first note marks, the second one goes off: a sure crit on whoever still has it.
	{
		id = "cursebound_note_attack",
		name = "Pass It On",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "MARKED",
		hits = 1,
		template = "PROJECTILE_VOLLEY",
		effects = {
			{ op = "DAMAGE", mult = 0.8, sureVs = "MARK" },
			{ op = "STATUS", status = "MARK", duration = 3 },
		},
	},
	{
		id = "cursebound_copycat_attack",
		name = "Same To You",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 2,
		effects = { { op = "DAMAGE", mult = 0.85 } },
	},
	{
		id = "cursebound_vending_attack",
		name = "Out Of Order",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "FRONT",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.85 } },
	},
	{
		id = "cursebound_janitor_attack",
		name = "Wet Floor",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.75 }, { op = "COMBO", state = "KNOCKDOWN" } },
	},
	{
		id = "cursebound_coach_attack",
		name = "Ten Push-Ups",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "FRONT",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.95 } },
	},
	{
		id = "cursebound_prefect_attack",
		name = "Written Warning",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.95 } },
	},
	{
		id = "cursebound_prefect_attack2",
		name = "Slow Down!",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.95 }, { op = "STATUS", status = "ATTACK_DOWN", amount = 0.2 } },
	},
	{
		id = "cursebound_prefect_skill",
		name = "Rule Number One",
		slot = "SKILL",
		target = "SPLASH_ENEMY",
		aim = "FRONT",
		hits = 2,
		cooldown = 3,
		effects = {
			{ op = "DAMAGE", mult = 1.2, scope = "PRIMARY" },
			{ op = "DAMAGE", mult = 0.6, scope = "OTHERS" },
			{ op = "STATUS", status = "DEFENSE_DOWN", amount = 0.25 },
		},
	},
	{
		id = "cursebound_prefect_skill2",
		name = "Write It 100 Times",
		slot = "SKILL",
		target = "AOE_ENEMY",
		hits = 4,
		cooldown = 3,
		effects = { { op = "DAMAGE", mult = 0.7 } },
	},
	{
		id = "cursebound_headmaster_attack",
		name = "Red Line",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.95 }, { op = "STATUS", status = "DEFENSE_DOWN", amount = 0.2 } },
	},
	{
		id = "cursebound_headmaster_skill",
		name = "Roll Call",
		slot = "SKILL",
		target = "AOE_ENEMY",
		hits = 2,
		cooldown = 3,
		effects = { { op = "DAMAGE", mult = 0.55 }, { op = "STATUS", status = "POISON", chance = 0.5 } },
	},
	{
		id = "cursebound_headmaster_skill2",
		name = "Quiet, Please",
		slot = "SKILL",
		target = "AOE_ENEMY",
		hits = 2,
		cooldown = 3,
		effects = {
			{ op = "DAMAGE", mult = 0.55 },
			{ op = "STATUS", status = "SILENCE", chance = 0.35, duration = 2 },
		},
	},
	{
		id = "cursebound_headmaster_skill3",
		name = "Doors Locked",
		slot = "SKILL",
		target = "AOE_ENEMY",
		hits = 3,
		cooldown = 2,
		effects = { { op = "DAMAGE", mult = 0.65 } },
	},
	{
		id = "cursebound_headmaster_ult",
		name = "Final Exam",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 3,
		initialCooldown = 3,
		effects = { { op = "DAMAGE", mult = 0.9 } },
	},
}

return { mobs = mobs, moves = moves }
