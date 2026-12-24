--!strict
-- Moves of the raid bosses (Raids.luau). Part of the Moves table; look moves up
-- there. A boss fights alone, so its combo states are only for show.

local Types = require("../BattleSim/Types")

local list: { Types.MoveDef } = {
	---------------------------------------------------------------- King Basalt
	{
		id = "raid_basalt_attack",
		name = "Magma Fist",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "FRONT",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 1 }, { op = "COMBO", state = "KNOCKBACK" } },
	},
	-- Its shield follows ATK and not HP: the HP belongs to the whole party.
	{
		id = "raid_basalt_skill",
		name = "Mountain Skin",
		slot = "SKILL",
		target = "AOE_ENEMY",
		hits = 1,
		cooldown = 2,
		effects = {
			{ op = "DAMAGE", mult = 0.45 },
			{ op = "SHIELD", mult = 3.2, duration = 3, scope = "SELF" },
		},
	},
	-------------------------------------------------------------- Lady Wildroot
	{
		id = "raid_wildroot_attack",
		name = "Thorn Whip",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		template = "PROJECTILE_VOLLEY",
		effects = { { op = "DAMAGE", mult = 0.9 }, { op = "HEAL", mult = 0.45, scope = "SELF" } },
	},
	{
		id = "raid_wildroot_skill",
		name = "Full Bloom",
		slot = "SKILL",
		target = "AOE_ENEMY",
		hits = 1,
		cooldown = 3,
		effects = { { op = "DAMAGE", mult = 0.55 }, { op = "HEAL", mult = 0.8, scope = "SELF" } },
	},
	--------------------------------------------------------------- Lord Redmoon
	{
		id = "raid_redmoon_attack",
		name = "Crescent Cut",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 1 }, { op = "COMBO", state = "KNOCKDOWN" } },
	},
	{
		id = "raid_redmoon_skill",
		name = "Night Harvest",
		slot = "SKILL",
		target = "SPLASH_ENEMY",
		aim = "FRONT",
		hits = 1,
		cooldown = 3,
		effects = {
			{ op = "DAMAGE", mult = 1.1, scope = "PRIMARY" },
			{ op = "DAMAGE", mult = 0.5, scope = "OTHERS" },
		},
	},
	-- Its fifth turn; the Attack Up stays until the battle ends.
	{
		id = "raid_redmoon_ult",
		name = "Red Moon",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 1,
		initialCooldown = 5,
		cooldown = 99,
		effects = {
			{ op = "DAMAGE", mult = 0.6 },
			{ op = "STATUS", status = "ATTACK_UP", amount = 1, duration = 99, scope = "SELF" },
		},
	},
	--------------------------------------------------------------- Grandpa Brrr
	{
		id = "raid_brrr_attack",
		name = "Snowball Fight",
		slot = "ATTACK",
		target = "SPLASH_ENEMY",
		hits = 1,
		effects = {
			{ op = "DAMAGE", mult = 0.8, scope = "PRIMARY" },
			{ op = "DAMAGE", mult = 0.35, scope = "OTHERS" },
			{ op = "STATUS", status = "MARK", duration = 2 },
		},
	},
	{
		id = "raid_brrr_skill",
		name = "ACHOO!",
		slot = "SKILL",
		target = "AOE_ENEMY",
		hits = 1,
		initialCooldown = 2,
		cooldown = 2,
		effects = {
			{ op = "DAMAGE", mult = 0.45 },
			{ op = "STATUS", status = "FREEZE", chance = 0, sureVs = "MARK" },
		},
	},
	------------------------------------------------------------- Duke Fairshare
	{
		id = "raid_fairshare_attack",
		name = "Penalty Kick",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 1 }, { op = "COMBO", state = "KNOCKBACK" } },
	},
	{
		id = "raid_fairshare_skill",
		name = "Yellow Card",
		slot = "SKILL",
		target = "AOE_ENEMY",
		hits = 1,
		cooldown = 3,
		effects = { { op = "DAMAGE", mult = 0.6 }, { op = "STATUS", status = "DEFENSE_DOWN", amount = 0.25 } },
	},
	--------------------------------------------------------------- Lady Lullaby
	{
		id = "raid_lullaby_attack",
		name = "High Note",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		template = "PROJECTILE_VOLLEY",
		effects = { { op = "DAMAGE", mult = 0.9 } },
	},
	{
		id = "raid_lullaby_skill",
		name = "Drum Solo",
		slot = "SKILL",
		target = "AOE_ENEMY",
		hits = 1,
		initialCooldown = 2,
		cooldown = 3,
		effects = { { op = "DAMAGE", mult = 0.65 } },
	},
	{
		id = "raid_lullaby_echo_attack",
		name = "La La La",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		template = "PROJECTILE_VOLLEY",
		effects = { { op = "DAMAGE", mult = 0.8 } },
	},
	{
		id = "raid_lullaby_echo_skill",
		name = "Bedtime Song",
		slot = "SKILL",
		target = "SINGLE_ENEMY",
		hits = 1,
		cooldown = 2,
		template = "PROJECTILE_VOLLEY",
		effects = { { op = "DAMAGE", mult = 0.4 }, { op = "STATUS", status = "SLEEP" } },
	},
	------------------------------------------------------------ Baron Boomerang
	{
		id = "raid_boomerang_attack",
		name = "There and Back",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 2,
		effects = { { op = "DAMAGE", mult = 0.95 }, { op = "COMBO", state = "LOW_FLOAT" } },
	},
	{
		id = "raid_boomerang_skill",
		name = "Big Throw",
		slot = "SKILL",
		target = "SPLASH_ENEMY",
		hits = 1,
		cooldown = 3,
		effects = {
			{ op = "DAMAGE", mult = 1, scope = "PRIMARY" },
			{ op = "DAMAGE", mult = 0.5, scope = "OTHERS" },
		},
	},
	{
		id = "raid_boomerang_skill2",
		name = "Even Bigger Throw",
		slot = "SKILL",
		target = "AOE_ENEMY",
		hits = 2,
		cooldown = 3,
		effects = { { op = "DAMAGE", mult = 0.75 } },
	},
}

return list
