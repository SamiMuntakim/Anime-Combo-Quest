--!strict
-- Moves of the raid bosses (Raids.luau). Part of the Moves table; look moves up
-- there. They are drawn and staged like the hero's move in the same slot. A boss
-- fights alone, so its combo states are only for show.

local Types = require("../BattleSim/Types")

local list: { Types.MoveDef } = {
	----------------------------------------------------------- Limitless Frost
	{
		id = "raid_limitless_frost_attack",
		name = "Infinity Barrage",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 3,
		effects = { { op = "DAMAGE", mult = 1 }, { op = "COMBO", state = "LOW_FLOAT" } },
	},
	-- Shields follow ATK and not HP: the HP belongs to the whole party.
	{
		id = "raid_limitless_frost_skill",
		name = "Azure Collapse",
		slot = "SKILL",
		target = "SINGLE_ENEMY",
		hits = 2,
		cooldown = 2,
		effects = {
			{ op = "DISPEL", count = 1 },
			{ op = "DAMAGE", mult = 1.2 },
			{ op = "SHIELD", mult = 2.6, duration = 3, scope = "SELF" },
		},
	},
	{
		id = "raid_limitless_frost_ult",
		name = "Infinite Void",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 1,
		initialCooldown = 4,
		cooldown = 5,
		effects = {
			{ op = "DAMAGE", mult = 0.8 },
			{ op = "STATUS", status = "SILENCE", duration = 1 },
			{ op = "COMBO", state = "KNOCKDOWN" },
		},
	},
	---------------------------------------------------------------- Black Wolf
	{
		id = "raid_black_wolf_attack",
		name = "Iron Horizon",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		aim = "FRONT",
		hits = 1,
		effects = { { op = "DAMAGE", mult = 1 } },
	},
	{
		id = "raid_awakened_wolf_attack",
		name = "Iron Horizon",
		slot = "ATTACK",
		target = "AOE_ENEMY",
		hits = 1,
		effects = {
			{ op = "DAMAGE", mult = 0.9, scope = "PRIMARY" },
			{ op = "DAMAGE", mult = 0.35, scope = "OTHERS" },
		},
	},
	{
		id = "raid_black_wolf_skill",
		name = "Break the Sky",
		slot = "SKILL",
		target = "SINGLE_ENEMY",
		aim = "FRONT",
		hits = 1,
		cooldown = 3,
		effects = {
			{ op = "STATUS", status = "BRACE", duration = 1, scope = "SELF" },
			{ op = "DAMAGE", mult = 1.4 },
			{ op = "COMBO", state = "HIGH_FLOAT" },
		},
	},
	{
		id = "raid_black_wolf_ult",
		name = "Sun Eater",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 1,
		initialCooldown = 3,
		cooldown = 99,
		effects = {
			{ op = "TRANSFORM", duration = 99, note = "Becomes the wolf: his Attack hits everyone" },
			{ op = "DAMAGE", mult = 1, scope = "PRIMARY" },
			{ op = "DAMAGE", mult = 0.6, scope = "OTHERS" },
			{ op = "COMBO", state = "KNOCKDOWN" },
		},
	},
	---------------------------------------------------------------- Light Hawk
	{
		id = "raid_light_hawk_attack",
		name = "Silver Needle",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 2,
		effects = { { op = "DAMAGE", mult = 1 } },
	},
	{
		id = "raid_awakened_hawk_attack",
		name = "Silver Needle",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 2,
		effects = { { op = "DAMAGE", mult = 1.1 } },
	},
	{
		id = "raid_light_hawk_skill",
		name = "Feather Guard",
		slot = "SKILL",
		target = "SELF",
		hits = 0,
		cooldown = 3,
		effects = { { op = "STATUS", status = "DODGE", duration = 2 } },
	},
	-- His fifth turn; the helm and the Attack Up stay until the battle ends.
	{
		id = "raid_light_hawk_ult",
		name = "Thousand Feathers",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 4,
		initialCooldown = 5,
		cooldown = 99,
		effects = {
			{ op = "TRANSFORM", duration = 99, note = "Puts on the hawk helm" },
			{ op = "DAMAGE", mult = 1.2, scope = "PRIMARY" },
			{ op = "DAMAGE", mult = 0.5, scope = "OTHERS" },
			{ op = "STATUS", status = "ATTACK_UP", amount = 1, duration = 99, scope = "SELF" },
		},
	},
}

return list
