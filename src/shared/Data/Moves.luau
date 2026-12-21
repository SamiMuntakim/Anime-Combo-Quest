--!strict
-- Move definitions. These five kits are the original example units from
-- GAME_DESIGN.md §5.10, used to build and test the combat engine. Multipliers
-- are starting points (Attack 1.0, Skill ~1.8, AoE Ult ~1.6, Chase 1.0).

local Types = require("../BattleSim/Types")

type MoveDef = Types.MoveDef

local list: { MoveDef } = {
	---------------------------------------------------------------- Gale Ronin
	{
		id = "gale_ronin_attack",
		name = "Rising Slash",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 2,
		template = "MELEE_DASH_STRIKE",
		effects = {
			{ op = "DAMAGE", mult = 1.0 },
			{ op = "COMBO", state = "HIGH_FLOAT" },
		},
	},
	{
		id = "gale_ronin_skill",
		name = "Crosswind",
		slot = "SKILL",
		target = "SINGLE_ENEMY",
		hits = 4,
		template = "MELEE_DASH_STRIKE",
		effects = {
			{ op = "DAMAGE", mult = 1.8 },
			{ op = "COMBO", state = "KNOCKBACK" },
		},
	},
	{
		id = "gale_ronin_ult",
		name = "Tempest Draw",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 8,
		template = "AOE_DOMAIN_BURST",
		effects = {
			{ op = "DAMAGE", mult = 1.6 },
			{ op = "COMBO", state = "HIGH_FLOAT" },
		},
	},
	{
		id = "gale_ronin_chase",
		name = "Spinning Uppercut",
		slot = "CHASE",
		hits = 3,
		triggers = { "LOW_FLOAT" },
		template = "AIR_INTERCEPT_JUGGLE",
		effects = {
			{ op = "DAMAGE", mult = 1.0 },
			{ op = "COMBO", state = "HIGH_FLOAT" },
		},
	},

	---------------------------------------------------------------- Flame Fist
	{
		id = "flame_fist_attack",
		name = "Jab Combo",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 3,
		template = "MELEE_DASH_STRIKE",
		effects = {
			{ op = "DAMAGE", mult = 1.0 },
			{ op = "STATUS", status = "BURN" },
		},
	},
	{
		id = "flame_fist_skill",
		name = "Blazing Combo",
		slot = "SKILL",
		target = "SINGLE_ENEMY",
		hits = 5,
		template = "MELEE_DASH_STRIKE",
		effects = {
			{ op = "DAMAGE", mult = 1.8 },
			{ op = "STATUS", status = "BURN" },
			{ op = "COMBO", state = "KNOCKDOWN" },
		},
	},
	{
		id = "flame_fist_ult",
		name = "Inferno Rush",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 10,
		template = "AOE_DOMAIN_BURST",
		effects = {
			{ op = "DAMAGE", mult = 1.6 },
			{ op = "STATUS", status = "BURN" },
			{ op = "COMBO", state = "HIGH_FLOAT" },
		},
	},
	{
		id = "flame_fist_chase",
		name = "Meteor Spike",
		slot = "CHASE",
		hits = 6,
		triggers = { "HIGH_FLOAT" },
		template = "AIR_INTERCEPT_JUGGLE",
		effects = {
			{ op = "DAMAGE", mult = 1.0 },
			{ op = "COMBO", state = "KNOCKDOWN" },
		},
	},

	---------------------------------------------------------------- Iron Monk
	{
		id = "iron_monk_attack",
		name = "Palm Strike",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		template = "MELEE_DASH_STRIKE",
		effects = {
			{ op = "DAMAGE", mult = 1.0 },
		},
	},
	{
		id = "iron_monk_skill",
		name = "Stone Vow",
		slot = "SKILL",
		target = "SELF",
		hits = 0,
		template = "SUPPORT_AURA_PULSE",
		effects = {
			{ op = "TAUNT", duration = 2 },
			{ op = "SHIELD", scale = "MAX_HP", mult = 0.2, scope = "SELF" },
		},
	},
	{
		id = "iron_monk_ult",
		name = "Tidal Wall",
		slot = "ULT",
		target = "AOE_ALLY",
		hits = 0,
		template = "SUPPORT_AURA_PULSE",
		effects = {
			{ op = "SHIELD", scale = "MAX_HP", mult = 0.15 },
		},
	},
	{
		id = "iron_monk_chase",
		name = "Ground Shockwave",
		slot = "CHASE",
		hits = 3,
		triggers = { "KNOCKDOWN" },
		template = "GROUND_SLAM_SHOCKWAVE",
		effects = {
			{ op = "DAMAGE", mult = 1.0 },
			{ op = "COMBO", state = "KNOCKBACK" },
		},
	},

	---------------------------------------------------------------- Venom Shade
	{
		id = "venom_shade_attack",
		name = "Needle",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 2,
		template = "PROJECTILE_VOLLEY",
		effects = {
			{ op = "DAMAGE", mult = 1.0 },
			{ op = "STATUS", status = "POISON" },
		},
	},
	{
		id = "venom_shade_skill",
		name = "Hush",
		slot = "SKILL",
		target = "SINGLE_ENEMY",
		hits = 1,
		template = "PROJECTILE_VOLLEY",
		effects = {
			{ op = "DAMAGE", mult = 0.8 },
			{ op = "STATUS", status = "SILENCE", duration = 2 },
		},
	},
	{
		id = "venom_shade_ult",
		name = "Nightfall",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 6,
		template = "AOE_DOMAIN_BURST",
		effects = {
			{ op = "DAMAGE", mult = 1.4 },
			{ op = "STATUS", status = "POISON" },
			{ op = "STATUS", status = "STUN", scope = "PRIMARY" },
		},
	},
	{
		id = "venom_shade_chase",
		name = "Kunai Flurry",
		slot = "CHASE",
		hits = 2,
		triggers = { "KNOCKBACK" },
		template = "BEHIND_TELEPORT_KICK",
		effects = {
			{ op = "DAMAGE", mult = 1.0 },
			{ op = "STATUS", status = "POISON" },
			{ op = "COMBO", state = "LOW_FLOAT" },
		},
	},

	---------------------------------------------------------------- Lotus Sage
	{
		id = "lotus_sage_attack",
		name = "Spirit Palm",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		template = "MELEE_DASH_STRIKE",
		effects = {
			{ op = "DAMAGE", mult = 1.0 },
		},
	},
	{
		id = "lotus_sage_skill",
		name = "Bloom",
		slot = "SKILL",
		target = "LOWEST_HP_ALLY",
		hits = 0,
		template = "SUPPORT_AURA_PULSE",
		effects = {
			{ op = "HEAL", scale = "ATK", mult = 2.0 },
			{ op = "CLEANSE", count = 1 },
		},
	},
	{
		id = "lotus_sage_ult",
		name = "Sacred Garden",
		slot = "ULT",
		target = "AOE_ALLY",
		hits = 0,
		template = "SUPPORT_AURA_PULSE",
		effects = {
			{ op = "HEAL", scale = "ATK", mult = 1.5 },
			{ op = "SHIELD", scale = "ATK", mult = 1.0 },
		},
	},
	{
		id = "lotus_sage_chase",
		name = "Spirit Burst",
		slot = "CHASE",
		hits = 2,
		triggers = { "KNOCKDOWN" },
		template = "GROUND_SLAM_SHOCKWAVE",
		effects = {
			{ op = "DAMAGE", mult = 0.8 },
			{ op = "HEAL", scale = "ATK", mult = 0.6, scope = "LOWEST_HP_ALLY" },
		},
	},
}

local Moves: { [string]: MoveDef } = {}
for _, move in list do
	assert(Moves[move.id] == nil, `duplicate move id {move.id}`)
	Moves[move.id] = move
end

return table.freeze(Moves)
