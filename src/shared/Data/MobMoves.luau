--!strict
-- Moves of story enemies (Mobs.luau), from the crews' guides in assets/mobs/.
-- Part of the Moves table; look moves up there.

local Types = require("../BattleSim/Types")

type MoveDef = Types.MoveDef

local list: { MoveDef } = {
	----------------------------------------------------------- Redwake Pirates
	{
		id = "redwake_deckhand_attack",
		name = "Deck Check",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "FRONT",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.7 } },
	},
	{
		id = "redwake_corsair_attack",
		name = "Crosswind",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.95 }, { op = "COMBO", state = "LOW_FLOAT" } },
	},
	{
		id = "redwake_viper_attack",
		name = "Green Fang",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "LOWEST_HP",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.65 }, { op = "STATUS", status = "POISON" } },
	},
	{
		id = "redwake_marksman_attack",
		name = "Long Shot",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "BACK",
		hits = 1,
		template = "PROJECTILE_VOLLEY",
		effects = { { op = "DAMAGE", mult = 0.9 } },
	},
	-- The guide lowers Speed, which this game doesn't have (turn order is by slot).
	{
		id = "redwake_tempest_attack",
		name = "Squall",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		template = "PROJECTILE_VOLLEY",
		effects = { { op = "DAMAGE", mult = 0.8 }, { op = "STATUS", status = "ATTACK_DOWN", amount = 0.15 } },
	},
	{
		id = "redwake_surgeon_attack",
		name = "Sea Tonic",
		slot = "ATTACK",
		target = "LOWEST_HP_ALLY",
		hits = 0,
		template = "SUPPORT_AURA_PULSE",
		effects = { { op = "HEAL", scale = "MAX_HP", mult = 0.15 } },
	},
	{
		id = "redwake_brute_attack",
		name = "Iron Fist",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 1.05 }, { op = "COMBO", state = "KNOCKBACK" } },
	},
	{
		id = "redwake_guard_attack",
		name = "Hull Bash",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		-- Lasts 2 so that it covers the target's next turn.
		effects = { { op = "DAMAGE", mult = 0.6 }, { op = "STATUS", status = "PROVOKE", duration = 2 } },
	},
	{
		id = "redwake_headsman_attack",
		name = "Keel Splitter",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 1.1 } },
	},
	{
		id = "redwake_headsman_skill",
		name = "Breakwater",
		slot = "SKILL",
		target = "SPLASH_ENEMY",
		aim = "FRONT",
		hits = 1,
		cooldown = 3,
		effects = {
			{ op = "DAMAGE", mult = 1.5, scope = "PRIMARY" },
			{ op = "DAMAGE", mult = 0.65, scope = "OTHERS" },
			{ op = "COMBO", state = "KNOCKDOWN" },
		},
	},
	{
		id = "redwake_captain_attack",
		name = "Royal Writ",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 0.95 }, { op = "STATUS", status = "DEFENSE_DOWN", amount = 0.15 } },
	},
	{
		id = "redwake_captain_skill",
		name = "All Hands",
		slot = "SKILL",
		target = "AOE_ALLY",
		hits = 0,
		cooldown = 4,
		template = "SUPPORT_AURA_PULSE",
		effects = {
			{ op = "STATUS", status = "ATTACK_UP", amount = 0.2 },
			{ op = "SHIELD", scale = "MAX_HP", mult = 0.12 },
		},
	},
}

return table.freeze(list)
