--!strict
-- The enemies of Palebell Court and their moves: the officers and guests of a court
-- that files everything that ends. A stamp is a Mark, and a sword "wakes up" when
-- its owner is below half HP. What each stage teaches: docs/worlds/palebellcourt.md.

local Crew = require("../Crew")
local Types = require("../../BattleSim/Types")

local court = Crew("palebell", "Palebell Court")

local mobs: { Crew.MobDef } = {
	court("spirit", "Forty-Three", "Spirit in the Queue", "WATER", 560, 340, 45, nil, {
		id = "palebell_spirit_queue",
		name = "Everybody Moves Up",
		text = "When someone leaves the queue, the others move up and heal.",
		onAllyDefeated = { { op = "HEAL", scale = "MAX_HP", mult = 0.2 } },
	}),
	court("stamper", "Tamp", "Stamp Officer", "FIRE", 580, 350, 50),
	court("inspector", "Rook", "Stamp Inspector", "DARK", 580, 370, 45, nil, {
		id = "palebell_inspector_check",
		name = "Everything In Order?",
		text = "Goes after whoever is stamped, and hits them much harder.",
		damageVsStatus = { MARK = 0.4 },
	}),
	court("officer", "Lark", "Sword Officer", "WIND", 660, 360, 60, nil, {
		id = "palebell_officer_sword",
		name = "The Sword Has A Name",
		text = "Below half HP, the sword wakes up: it hits the neighbors too and knocks back.",
		phases = {
			{ below = 0.5, name = "Wake Up, Whistle", moves = { ATTACK = "palebell_officer_release" } },
		},
	}),
	court("ringer", "Toll", "Bell Ringer", "LIGHT", 800, 350, 70, nil, {
		id = "palebell_ringer_bell",
		name = "On The Hour",
		text = "Every 2nd turn, rings a bell: the whole court gets a Shield.",
		onTurns = {
			every = 2,
			effects = { { op = "SHIELD", scale = "MAX_HP", mult = 0.08, scope = "ALLIES" } },
		},
	}),
	court("porter", "Hutch", "Drawer Keeper", "WATER", 900, 330, 100, nil, {
		id = "palebell_porter_drawer",
		name = "Top Drawer",
		text = "Holds up a drawer: takes a third of the damage aimed at the others.",
		protects = { share = 0.35 },
	}),
	court("archivist", "Folio", "Archivist", "DARK", 600, 240, 55, nil, {
		id = "palebell_archivist_reopen",
		name = "Case Reopened",
		text = "Once, brings back a friend you beat. Beat Folio first!",
		reviveAlly = { hp = 0.35 },
	}),
	court("lamplighter", "Glim", "Lamplighter", "FIRE", 560, 340, 45),
	court("clerk", "Clerk Moth", "Elite Head of Forms", "WIND", 1150, 360, 80, { "SKILL" }, {
		id = "palebell_clerk_paperwork",
		name = "Buried In Paperwork",
		text = "Every 2nd turn, piles up a Shield of paper. From half HP on, the Skill hits everyone.",
		onBattleStart = { { op = "SHIELD", scale = "MAX_HP", mult = 0.12 } },
		onTurns = { every = 2, effects = { { op = "SHIELD", scale = "MAX_HP", mult = 0.1 } } },
		phases = {
			{
				below = 0.5,
				name = "Overtime",
				moves = { SKILL = "palebell_clerk_overtime" },
				effects = { { op = "CLEANSE", count = 2 } },
			},
		},
	}),
	court("judge", "Judge Vesper", "Elite Judge", "LIGHT", 1250, 370, 90, { "SKILL", "CHASE" }, {
		id = "palebell_judge_release",
		name = "Sword In Three Steps",
		text = "The Skill hits one hero, from 65% HP on the neighbors too, and from 30% on everyone.",
		phases = {
			{
				below = 0.65,
				name = "Open, Verdict",
				moves = { SKILL = "palebell_judge_open" },
				effects = { { op = "SHIELD", scale = "MAX_HP", mult = 0.1 } },
			},
			{
				below = 0.3,
				name = "Ring, Verdict",
				holds = true,
				moves = { SKILL = "palebell_judge_ring" },
				effects = {
					{ op = "CLEANSE", count = 3 },
					{ op = "STATUS", status = "MARK", scope = "ENEMIES" },
				},
			},
		},
	}),
}

local moves: { Types.MoveDef } = {
	{
		id = "palebell_spirit_attack",
		name = "No Cutting In",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "FRONT",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.7 } },
	},
	{
		id = "palebell_stamper_attack",
		name = "Received",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.75 }, { op = "STATUS", status = "MARK" } },
	},
	{
		id = "palebell_inspector_attack",
		name = "Spot Check",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "MARKED",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.85 } },
	},
	{
		id = "palebell_officer_attack",
		name = "Evening Patrol",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.85 } },
	},
	-- Lark's, once the sword is awake. The launch is what Judge Vesper chases.
	{
		id = "palebell_officer_release",
		name = "Whistle",
		slot = "ATTACK",
		target = "SPLASH_ENEMY",
		hits = 1,
		effects = {
			{ op = "DAMAGE", mult = 0.95, scope = "PRIMARY" },
			{ op = "DAMAGE", mult = 0.4, scope = "OTHERS" },
			{ op = "COMBO", state = "KNOCKBACK" },
		},
	},
	{
		id = "palebell_ringer_attack",
		name = "Quarter Past",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.9 } },
	},
	{
		id = "palebell_porter_attack",
		name = "Slam Shut",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "FRONT",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.8 } },
	},
	{
		id = "palebell_archivist_attack",
		name = "Missing Page",
		slot = "ATTACK",
		target = "LOWEST_HP_ALLY",
		hits = 0,
		template = "SUPPORT_AURA_PULSE",
		effects = { { op = "HEAL", scale = "MAX_HP", mult = 0.12 } },
	},
	{
		id = "palebell_lamplighter_attack",
		name = "Lights Low",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		template = "PROJECTILE_VOLLEY",
		effects = { { op = "DAMAGE", mult = 0.75 }, { op = "STATUS", status = "SLEEP", chance = 0.5 } },
	},
	{
		id = "palebell_clerk_attack",
		name = "Paper Cut",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "FRONT",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.95 } },
	},
	{
		id = "palebell_clerk_skill",
		name = "Stamp, Stamp, Stamp",
		slot = "SKILL",
		target = "SPLASH_ENEMY",
		aim = "FRONT",
		hits = 1,
		cooldown = 3,
		effects = {
			{ op = "DAMAGE", mult = 1.1, scope = "PRIMARY" },
			{ op = "DAMAGE", mult = 0.5, scope = "OTHERS" },
			{ op = "STATUS", status = "MARK" },
		},
	},
	{
		id = "palebell_clerk_overtime",
		name = "In Triplicate",
		slot = "SKILL",
		target = "AOE_ENEMY",
		hits = 3,
		cooldown = 3,
		effects = { { op = "DAMAGE", mult = 0.7 }, { op = "STATUS", status = "MARK" } },
	},
	{
		id = "palebell_judge_attack",
		name = "Small Print",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "MARKED",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 1 } },
	},
	-- Vesper's sword in three steps: one fighter, one and the neighbors, everybody.
	{
		id = "palebell_judge_skill",
		name = "Sealed Verdict",
		slot = "SKILL",
		target = "SINGLE_ENEMY",
		aim = "MARKED",
		hits = 1,
		cooldown = 3,
		effects = { { op = "DAMAGE", mult = 1.3 }, { op = "STATUS", status = "DEFENSE_DOWN", amount = 0.2 } },
	},
	{
		id = "palebell_judge_open",
		name = "Open Verdict",
		slot = "SKILL",
		target = "SPLASH_ENEMY",
		aim = "MARKED",
		hits = 2,
		cooldown = 3,
		effects = {
			{ op = "DAMAGE", mult = 1.4, scope = "PRIMARY" },
			{ op = "DAMAGE", mult = 0.6, scope = "OTHERS" },
			{ op = "STATUS", status = "DEFENSE_DOWN", amount = 0.2 },
		},
	},
	{
		id = "palebell_judge_ring",
		name = "The Last Bell",
		slot = "SKILL",
		target = "AOE_ENEMY",
		hits = 3,
		cooldown = 3,
		effects = { { op = "DAMAGE", mult = 0.9 }, { op = "STATUS", status = "ATTACK_DOWN", amount = 0.15 } },
	},
	{
		id = "palebell_judge_chase",
		name = "Filed Under Ouch",
		slot = "CHASE",
		hits = 1,
		triggers = { "KNOCKBACK" },
		template = "MELEE_DASH_STRIKE",
		effects = { { op = "DAMAGE", mult = 0.65 } },
	},
}

return { mobs = mobs, moves = moves }
