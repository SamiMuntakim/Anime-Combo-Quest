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
}

return list
