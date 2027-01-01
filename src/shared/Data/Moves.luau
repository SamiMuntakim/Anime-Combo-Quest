--!strict
-- Move definitions. The first five kits are the original example units from
-- GAME_DESIGN.md §5.10, used to build and test the combat engine. Multipliers
-- are starting points (Attack 1.0, Skill ~1.8, AoE Ult ~1.6, Chase 0.45;
-- the example units still use Chase 1.0). Mob moves are in MobMoves.luau; this
-- table includes them.

local MobMoves = require("./MobMoves")
local RaidMoves = require("./RaidMoves")
local Types = require("../BattleSim/Types")
local Worlds = require("./Worlds")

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
			{ op = "DAMAGE", mult = 1.2 },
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
			{ op = "DAMAGE", mult = 2.2 },
			{ op = "BAR", amount = -0.2 },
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
			{ op = "DAMAGE", mult = 1.8 },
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
			{ op = "DAMAGE", mult = 0.66 },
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
			{ op = "DAMAGE", mult = 0.6 },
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
			{ op = "SHIELD", scale = "MAX_HP", mult = 0.2 },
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
			{ op = "DAMAGE", mult = 1.2 },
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
			{ op = "DAMAGE", mult = 1.3 },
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
			{ op = "DAMAGE", mult = 0.6 },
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
			{ op = "DAMAGE", mult = 1.25 },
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
			{ op = "HEAL", scale = "ATK", mult = 2.5 },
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
			{ op = "HEAL", scale = "ATK", mult = 2.0 },
			{ op = "SHIELD", scale = "ATK", mult = 1.8 },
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
			{ op = "DAMAGE", mult = 0.48 },
			{ op = "HEAL", scale = "ATK", mult = 0.8, scope = "LOWEST_HP_ALLY" },
		},
	},
	------------------------------------------------------ Cherry Blossom Medic
	{
		id = "cherry_blossom_medic_attack",
		name = "Petal Breaker",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 2,
		template = "POWER_PUNCH",
		effects = {
			{ op = "DAMAGE", mult = 1.0 },
			{ op = "COMBO", state = "HIGH_FLOAT" },
		},
	},
	{
		id = "cherry_blossom_medic_skill",
		name = "Mending Palm",
		slot = "SKILL",
		target = "LOWEST_HP_ALLY",
		hits = 0,
		template = "SUPPORT_AURA_PULSE",
		effects = {
			{ op = "HEAL", scale = "ATK", mult = 2.6 },
			{ op = "CLEANSE", count = 1 },
			-- She stores strength while healing: the next punch hits harder.
			{ op = "STATUS", status = "ATTACK_UP", scope = "SELF" },
		},
	},
	{
		id = "cherry_blossom_medic_ult",
		name = "Blossom Quake",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 3,
		template = "GROUND_QUAKE",
		effects = {
			{ op = "DAMAGE", mult = 1.5 },
			{ op = "STATUS", status = "REGEN", scope = "ALLIES" },
			{ op = "COMBO", state = "KNOCKDOWN" },
		},
	},
	{
		id = "cherry_blossom_medic_chase",
		name = "Sky Splitter",
		slot = "CHASE",
		hits = 2,
		triggers = { "LOW_FLOAT" },
		template = "POWER_PUNCH",
		effects = {
			{ op = "DAMAGE", mult = 0.27 },
			{ op = "COMBO", state = "HIGH_FLOAT" },
		},
	},

	--------------------------------------------------------------- Yellow Flash
	{
		id = "yellow_flash_attack",
		name = "Marked Knives",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 3,
		template = "KNIFE_THROW",
		effects = {
			{ op = "DAMAGE", mult = 1.0 },
			{ op = "STATUS", status = "DEFENSE_DOWN" },
		},
	},
	{
		id = "yellow_flash_skill",
		name = "Blink Waltz",
		slot = "SKILL",
		target = "SINGLE_ENEMY",
		hits = 5,
		template = "BLINK_SLASHES",
		effects = {
			{ op = "DAMAGE", mult = 1.9, sureVs = "DEFENSE_DOWN" },
			{ op = "BAR", amount = 0.25, scope = "SELF", vs = "DEFENSE_DOWN" },
			{ op = "COMBO", state = "KNOCKDOWN" },
		},
	},
	{
		id = "yellow_flash_ult",
		name = "Golden Afterglow",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 7,
		template = "BLINK_STORM",
		effects = {
			{ op = "DAMAGE", mult = 1.5 },
			{ op = "STATUS", status = "DEFENSE_DOWN" },
			{ op = "COMBO", state = "HIGH_FLOAT" },
		},
	},
	{
		id = "yellow_flash_chase",
		name = "Falling Star Orb",
		slot = "CHASE",
		hits = 4,
		triggers = { "HIGH_FLOAT", "LOW_FLOAT" },
		template = "ORB_DIVE",
		effects = {
			{ op = "DAMAGE", mult = 0.27 },
			{ op = "STATUS", status = "DEFENSE_DOWN" },
			{ op = "COMBO", state = "KNOCKDOWN" },
		},
	},

	--------------------------------------------------------- Lightning Avenger
	{
		id = "lightning_avenger_attack",
		name = "Arc Slash",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 3,
		template = "SWORD_SLASHES",
		effects = {
			{ op = "DAMAGE", mult = 1.1 },
		},
	},
	{
		id = "lightning_avenger_skill",
		name = "Storm Lance",
		slot = "SKILL",
		target = "SINGLE_ENEMY",
		hits = 4,
		template = "LIGHTNING_RUSH",
		effects = {
			{ op = "DAMAGE", mult = 1.8 },
			{ op = "STATUS", status = "STUN", chance = 0.5, sureVs = "BURN" },
			{ op = "COMBO", state = "KNOCKBACK" },
		},
	},
	{
		id = "lightning_avenger_ult",
		name = "Midnight Pyre",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 6,
		template = "BLACK_FLAME",
		effects = {
			{ op = "DAMAGE", mult = 1.5 },
			{ op = "STATUS", status = "BURN", duration = 3 },
			{ op = "COMBO", state = "KNOCKDOWN" },
		},
	},
	{
		id = "lightning_avenger_chase",
		name = "Thunder Rush",
		slot = "CHASE",
		hits = 4,
		triggers = { "KNOCKDOWN", "KNOCKBACK" },
		template = "LIGHTNING_RUSH",
		effects = {
			{ op = "DAMAGE", mult = 0.27 },
			{ op = "STATUS", status = "BURN" },
			{ op = "COMBO", state = "KNOCKBACK" },
		},
	},

	---------------------------------------------------------- Orange Fox Ninja
	{
		id = "orange_fox_ninja_attack",
		name = "Tag-Team Kick",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 3,
		template = "CLONE_BARRAGE",
		effects = {
			{ op = "DAMAGE", mult = 1.1 },
		},
	},
	{
		id = "orange_fox_ninja_skill",
		name = "Clone Stampede",
		slot = "SKILL",
		target = "SINGLE_ENEMY",
		hits = 8,
		template = "CLONE_BARRAGE",
		effects = {
			{ op = "DAMAGE", mult = 1.9 },
			{ op = "STATUS", status = "COUNTERATTACK", scope = "SELF" },
			{ op = "COMBO", state = "LOW_FLOAT" },
		},
	},
	{
		id = "orange_fox_ninja_ult",
		name = "Spiral Tempest",
		slot = "ULT",
		target = "SINGLE_ENEMY",
		hits = 10,
		template = "ORB_RUSH",
		-- A comeback move: weak at full HP, twice as strong at the brink.
		effects = {
			{ op = "DAMAGE", mult = 1.2, missingHpBonus = 1, ignoreDef = true },
			{ op = "COMBO", state = "KNOCKBACK" },
		},
	},
	{
		id = "orange_fox_ninja_chase",
		name = "Clone Launcher",
		slot = "CHASE",
		hits = 5,
		triggers = { "KNOCKBACK" },
		template = "CLONE_BARRAGE",
		effects = {
			{ op = "DAMAGE", mult = 0.33 },
			{ op = "COMBO", state = "LOW_FLOAT" },
		},
	},

	-------------------------------------------------------------- Crimson Crow
	{
		id = "crimson_crow_attack",
		name = "Kunai & Blade Flourish",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 2,
		template = "SWORD_SLASHES",
		effects = {
			{ op = "DAMAGE", mult = 1.1 },
			{ op = "ULT_CHARGE", count = 1 },
		},
	},
	{
		id = "crimson_crow_skill",
		name = "Crow Clone Switch",
		slot = "SKILL",
		target = "SELF",
		hits = 0,
		template = "SUPPORT_AURA_PULSE",
		effects = {
			{ op = "STATUS", status = "DODGE", duration = 2 },
		},
	},
	{
		id = "crimson_crow_ult",
		name = "Nightmare",
		slot = "ULT",
		target = "SINGLE_ENEMY",
		hits = 1,
		template = "BLACK_FLAME",
		effects = {
			{ op = "DAMAGE", mult = 3.0, ignoreDef = true },
			{ op = "STATUS", status = "STUN" },
			-- One turn longer than usual, because the stun uses up the first one.
			{ op = "STATUS", status = "ATTACK_DOWN", duration = 3 },
			{ op = "COMBO", state = "KNOCKDOWN" },
		},
	},
	{
		id = "crimson_crow_chase",
		name = "Ephemeral Drop",
		slot = "CHASE",
		hits = 1,
		triggers = { "HIGH_FLOAT", "LOW_FLOAT" },
		template = "AIR_INTERCEPT_JUGGLE",
		effects = {
			{ op = "DAMAGE", mult = 0.39 },
			{ op = "COMBO", state = "KNOCKDOWN" },
		},
	},

	----------------------------------------------------------- Limitless Frost
	{
		id = "limitless_frost_attack",
		name = "Infinity Barrage",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 3,
		template = "MELEE_DASH_STRIKE",
		effects = {
			{ op = "DAMAGE", mult = 0.9 },
			{ op = "COMBO", state = "LOW_FLOAT" },
		},
	},
	{
		id = "limitless_frost_skill",
		name = "Azure Collapse",
		slot = "SKILL",
		target = "SINGLE_ENEMY",
		hits = 2,
		template = "PROJECTILE_VOLLEY",
		effects = {
			{ op = "DISPEL", count = 1 },
			{ op = "DAMAGE", mult = 1.4 },
			{ op = "COMBO", state = "HIGH_FLOAT" },
		},
	},
	{
		id = "limitless_frost_ult",
		name = "Infinite Void",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 1,
		template = "AOE_DOMAIN_BURST",
		effects = {
			{ op = "DAMAGE", mult = 1.3 },
			{ op = "STATUS", status = "SILENCE", duration = 2 },
			{ op = "COMBO", state = "KNOCKDOWN" },
		},
	},
	{
		id = "limitless_frost_chase",
		name = "Crimson Reversal",
		slot = "CHASE",
		hits = 1,
		triggers = { "HIGH_FLOAT", "LOW_FLOAT" },
		template = "BEHIND_TELEPORT_KICK",
		effects = {
			{ op = "DAMAGE", mult = 0.24 },
			{ op = "COMBO", state = "KNOCKBACK" },
		},
	},

	------------------------------------------------------------- Shrine Tyrant
	{
		id = "shrine_tyrant_attack",
		name = "Invisible Rend",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 2,
		template = "SWORD_SLASHES",
		effects = {
			{ op = "DAMAGE", mult = 1.0 },
			{ op = "STATUS", status = "DEFENSE_DOWN", chance = 0.3 },
		},
	},
	{
		id = "shrine_tyrant_skill",
		name = "Infernal Arrow",
		slot = "SKILL",
		target = "SINGLE_ENEMY",
		hits = 3,
		template = "PROJECTILE_VOLLEY",
		effects = {
			{ op = "DAMAGE", mult = 1.8 },
			{ op = "STATUS", status = "BURN" },
			{ op = "COMBO", state = "KNOCKDOWN" },
		},
	},
	{
		id = "shrine_tyrant_ult",
		name = "Throne of Carnage",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 20,
		template = "AOE_DOMAIN_BURST",
		effects = {
			{ op = "DAMAGE", mult = 1.5 },
			{ op = "STATUS", status = "DEFENSE_DOWN", scope = "PRIMARY" },
			{ op = "COMBO", state = "HIGH_FLOAT" },
		},
	},
	{
		id = "shrine_tyrant_chase",
		name = "Thousand Cuts",
		slot = "CHASE",
		hits = 8,
		triggers = { "KNOCKDOWN", "HIGH_FLOAT" },
		template = "BEHIND_TELEPORT_KICK",
		effects = {
			{ op = "DAMAGE", mult = 0.33 },
			{ op = "COMBO", state = "KNOCKBACK" },
		},
	},

	--------------------------------------------------------------- Tidebreaker
	{
		id = "tidebreaker_attack",
		name = "Slingshot Straight",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		template = "MELEE_DASH_STRIKE",
		effects = {
			{ op = "DAMAGE", mult = 1.35 },
			{ op = "COMBO", state = "KNOCKBACK" },
		},
	},
	{
		id = "tidebreaker_skill",
		name = "Riptide Barrage",
		slot = "SKILL",
		target = "SINGLE_ENEMY",
		hits = 4,
		template = "MELEE_DASH_STRIKE",
		effects = {
			{ op = "DAMAGE", mult = 2.2 },
			{ op = "STATUS", status = "DEFENSE_UP", scope = "SELF" },
			{ op = "COMBO", state = "LOW_FLOAT" },
		},
	},
	{
		id = "tidebreaker_ult",
		name = "Breaker Cannon",
		slot = "ULT",
		target = "SINGLE_ENEMY",
		hits = 1,
		template = "POWER_PUNCH",
		effects = {
			-- Breaks through Shields and Guards before it lands.
			{ op = "DISPEL", count = 2 },
			{ op = "DAMAGE", mult = 3.4 },
			{ op = "COMBO", state = "KNOCKBACK" },
		},
	},
	{
		id = "tidebreaker_chase",
		name = "Keelhaul Uppercut",
		slot = "CHASE",
		hits = 2,
		triggers = { "HIGH_FLOAT", "LOW_FLOAT" },
		template = "AIR_INTERCEPT_JUGGLE",
		effects = {
			{ op = "DAMAGE", mult = 0.54 },
			-- Keeps the target up for the next High Float chaser.
			{ op = "COMBO", state = "HIGH_FLOAT" },
		},
	},

	-------------------------------------------------------------- Jade Empress
	{
		id = "jade_empress_attack",
		name = "Heartstring",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		template = "PROJECTILE_VOLLEY",
		effects = {
			{ op = "DAMAGE", mult = 0.9 },
			{ op = "STATUS", status = "CHARM", chance = 0.4 },
		},
	},
	{
		id = "jade_empress_skill",
		name = "Camellia Grace",
		slot = "SKILL",
		target = "AOE_ALLY",
		hits = 0,
		template = "SUPPORT_AURA_PULSE",
		effects = {
			{ op = "CLEANSE", count = 1 },
			{ op = "HEAL", scale = "CASTER_MAX_HP", mult = 0.2 },
		},
	},
	{
		id = "jade_empress_ult",
		name = "Sovereign Vow",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 0,
		template = "SUPPORT_AURA_PULSE",
		effects = {
			{ op = "STATUS", status = "CHARM", chance = 0.6 },
			{ op = "SHIELD", scale = "CASTER_MAX_HP", mult = 0.24, scope = "ALLIES" },
			{ op = "BAR", amount = 0.15, scope = "ALLIES" },
		},
	},
	{
		id = "jade_empress_chase",
		name = "Silk Reversal",
		slot = "CHASE",
		hits = 1,
		triggers = { "KNOCKBACK", "KNOCKDOWN" },
		template = "AIR_INTERCEPT_JUGGLE",
		effects = {
			{ op = "DAMAGE", mult = 0.3 },
			{ op = "HEAL", scale = "CASTER_MAX_HP", mult = 0.05, scope = "LOWEST_HP_ALLY" },
			{ op = "COMBO", state = "LOW_FLOAT" },
		},
	},

	---------------------------------------------------------------- Black Wolf
	{
		id = "black_wolf_attack",
		name = "Iron Horizon",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		template = "SWORD_SLASHES",
		effects = {
			{ op = "DAMAGE", mult = 1.0 },
		},
	},
	-- The same swing in wolf form goes through the whole enemy team, armor and all.
	{
		id = "awakened_wolf_attack",
		name = "Iron Horizon",
		slot = "ATTACK",
		target = "AOE_ENEMY",
		hits = 1,
		template = "SWORD_SLASHES",
		effects = {
			{ op = "DAMAGE", mult = 1.0, scope = "PRIMARY", ignoreDef = true },
			{ op = "DAMAGE", mult = 0.35, scope = "OTHERS", ignoreDef = true },
		},
	},
	{
		id = "black_wolf_skill",
		name = "Break the Sky",
		slot = "SKILL",
		target = "SINGLE_ENEMY",
		hits = 1,
		template = "SWORD_SLASHES",
		effects = {
			{ op = "STATUS", status = "BRACE", duration = 1, scope = "SELF" }, -- until his next turn
			{ op = "DAMAGE", mult = 1.8 },
			{ op = "COMBO", state = "HIGH_FLOAT" },
		},
	},
	{
		id = "black_wolf_ult",
		name = "Sun Eater",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 1,
		-- The 3 turns as a wolf, then the usual 5: it only starts to recharge once he is himself again.
		cooldown = 8,
		template = "GROUND_QUAKE",
		effects = {
			{ op = "TRANSFORM", duration = 3, note = "Becomes the wolf for 3 turns: his Attack hits everyone" },
			{ op = "DAMAGE", mult = 2.2, scope = "PRIMARY" },
			{ op = "DAMAGE", mult = 1.1, scope = "OTHERS" },
			{ op = "COMBO", state = "KNOCKDOWN" },
		},
	},
	{
		id = "black_wolf_chase",
		name = "Last Argument",
		slot = "CHASE",
		hits = 1,
		triggers = { "HIGH_FLOAT", "LOW_FLOAT" },
		template = "PROJECTILE_VOLLEY",
		effects = {
			{ op = "DAMAGE", mult = 0.27 },
			{ op = "COMBO", state = "KNOCKBACK" },
		},
	},

	---------------------------------------------------------------- Light Hawk
	{
		id = "light_hawk_attack",
		name = "Silver Needle",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 2,
		template = "SWORD_SLASHES",
		effects = {
			{ op = "DAMAGE", mult = 1.55 },
		},
	},
	-- The same thrusts under the helm. The Speed Up that comes with it is what makes them more.
	{
		id = "awakened_hawk_attack",
		name = "Silver Needle",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 2,
		template = "SWORD_SLASHES",
		effects = {
			{ op = "DAMAGE", mult = 1.55 },
			{ op = "COMBO", state = "KNOCKBACK" },
		},
	},
	{
		id = "light_hawk_skill",
		name = "Feather Guard",
		slot = "SKILL",
		target = "SELF",
		hits = 0,
		template = "SUPPORT_AURA_PULSE",
		effects = {
			{ op = "STATUS", status = "DODGE", duration = 2 },
			{ op = "STATUS", status = "ATTACK_UP", duration = 2 },
		},
	},
	{
		id = "light_hawk_ult",
		name = "Thousand Feathers",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 4,
		cooldown = 8, -- like Sun Eater: 3 turns under the helm, then the usual 5
		template = "SWORD_SLASHES",
		effects = {
			{
				op = "TRANSFORM",
				duration = 3,
				note = "Puts on the hawk helm for 3 turns",
			},
			{ op = "STATUS", status = "SPEED_UP", duration = 3, scope = "SELF" },
			{ op = "DAMAGE", mult = 3.5, scope = "PRIMARY" },
			{ op = "DAMAGE", mult = 0.66, scope = "OTHERS" },
			{ op = "COMBO", state = "KNOCKBACK" },
		},
	},
	{
		id = "light_hawk_chase",
		name = "Wing Dash",
		slot = "CHASE",
		hits = 2,
		triggers = { "KNOCKBACK", "LOW_FLOAT" },
		template = "MELEE_DASH_STRIKE",
		effects = {
			{ op = "DAMAGE", mult = 0.27 },
			{ op = "COMBO", state = "KNOCKDOWN" },
		},
	},

	---------------------------------------------------------------- Oath Keeper
	-- While the Bride is beside him (`oathbound_...`) she adds half of his damage to every blow.
	{
		id = "oath_keeper_attack",
		name = "Spirit Slash",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 2,
		template = "SWORD_SLASHES",
		effects = {
			{ op = "DAMAGE", mult = 1.1 },
		},
	},
	{
		id = "oathbound_keeper_attack",
		name = "Spirit Slash",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 3, -- his two cuts and her slam
		template = "SWORD_SLASHES",
		effects = {
			{ op = "DAMAGE", mult = 1.65 },
		},
	},
	{
		id = "oath_keeper_skill",
		name = "Spirit Echo",
		slot = "SKILL",
		target = "AOE_ENEMY",
		hits = 1,
		cooldown = 4,
		template = "AOE_DOMAIN_BURST",
		effects = {
			{ op = "DAMAGE", mult = 0.8 },
			{ op = "COMBO", state = "LOW_FLOAT" },
		},
	},
	-- Her uppercut throws the main target higher.
	{
		id = "oathbound_keeper_skill",
		name = "Spirit Echo",
		slot = "SKILL",
		target = "AOE_ENEMY",
		hits = 1,
		cooldown = 4,
		template = "AOE_DOMAIN_BURST",
		effects = {
			{ op = "DAMAGE", mult = 1.35, scope = "PRIMARY" },
			{ op = "DAMAGE", mult = 0.8, scope = "OTHERS" },
			{ op = "COMBO", state = "HIGH_FLOAT" },
		},
	},
	{
		id = "oath_keeper_ult",
		name = "Oathbound",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 1,
		cooldown = 7, -- this turn and 2 more with the Bride, then the usual 5; losing HP makes it shorter
		template = "SWORD_SLASHES",
		effects = {
			{
				op = "TRANSFORM",
				duration = 2,
				note = "Calls the Bride for 3 turns",
			},
			{ op = "DAMAGE", mult = 3, scope = "PRIMARY" },
			{ op = "DAMAGE", mult = 0.6, scope = "OTHERS" },
			{ op = "SHIELD", scale = "CASTER_MAX_HP", mult = 0.2, duration = 3, scope = "SELF" },
			{ op = "STATUS", status = "DEFENSE_UP", amount = 0.2, duration = 3, scope = "SELF" },
		},
	},
	{
		id = "oath_keeper_chase",
		name = "Thousand Vows",
		slot = "CHASE",
		hits = 1,
		triggers = { "HIGH_FLOAT", "LOW_FLOAT" },
		template = "MELEE_DASH_STRIKE",
		effects = {
			{ op = "DAMAGE", mult = 0.27 },
			{ op = "COMBO", state = "KNOCKDOWN" },
		},
	},

	---------------------------------------------------------------- Midnight Regent
	-- He controls and his team does the damage. The Skill and Ult never hurt anybody.
	{
		id = "midnight_regent_attack",
		name = "Opening Move",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		template = "PROJECTILE_VOLLEY",
		effects = {
			{ op = "DAMAGE", mult = 0.7 },
			{ op = "STATUS", status = "ATTACK_DOWN", duration = 2 },
		},
	},
	{
		id = "midnight_regent_skill",
		name = "Royal Fork",
		slot = "SKILL",
		target = "SPLASH_ENEMY",
		hits = 0,
		cooldown = 4,
		template = "SUPPORT_AURA_PULSE",
		effects = {
			{ op = "STATUS", status = "CHARM", scope = "PRIMARY" },
			{
				op = "STATUS",
				status = "SILENCE",
				duration = 2,
				scope = "OTHERS",
				note = "Silences the enemies next to it for their next turn",
			},
		},
	},
	{
		id = "midnight_regent_ult",
		name = "Checkmate",
		slot = "ULT",
		target = "SINGLE_ENEMY",
		hits = 0,
		template = "SUPPORT_AURA_PULSE",
		effects = {
			{ op = "BAR_STEAL", amount = 0.5 },
		},
	},
	{
		id = "midnight_regent_chase",
		name = "Pin",
		slot = "CHASE",
		hits = 1,
		triggers = { "LOW_FLOAT", "HIGH_FLOAT" },
		template = "MELEE_DASH_STRIKE",
		effects = {
			{ op = "DISPEL", count = 1 },
			{ op = "DAMAGE", mult = 0.3 },
			{ op = "COMBO", state = "KNOCKDOWN" },
		},
	},

	---------------------------------------------------------------- Blazing Fist
	-- His Burn is weaker than the usual one, but every new one adds a turn to it.
	{
		id = "blazing_fist_attack",
		name = "Cinder Tap",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 3,
		template = "PROJECTILE_VOLLEY",
		effects = {
			{ op = "DAMAGE", mult = 1.05 },
		},
	},
	{
		id = "blazing_fist_skill",
		name = "Fireflies",
		slot = "SKILL",
		target = "AOE_ENEMY",
		hits = 1,
		template = "PROJECTILE_VOLLEY",
		effects = {
			{ op = "DAMAGE", mult = 0.85 },
			{ op = "STATUS", status = "BURN", amount = 0.12, extends = true },
		},
	},
	{
		id = "blazing_fist_ult",
		name = "Afterburn",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 6,
		template = "PROJECTILE_VOLLEY",
		effects = {
			{ op = "DAMAGE", mult = 1.6 },
			{ op = "STATUS", status = "BURN", amount = 0.12, chance = 0.3, perHit = true, extends = true },
			{ op = "COMBO", state = "HIGH_FLOAT" },
		},
	},
	{
		id = "blazing_fist_chase",
		name = "Downpour",
		slot = "CHASE",
		hits = 3,
		triggers = { "KNOCKDOWN", "KNOCKBACK" },
		template = "PROJECTILE_VOLLEY",
		effects = {
			{ op = "DAMAGE", mult = 0.54 },
			{ op = "STATUS", status = "BURN", amount = 0.12, chance = 0.25, perHit = true, extends = true },
			{ op = "COMBO", state = "LOW_FLOAT" },
		},
	},

	---------------------------------------------------------------- Venom Sage
	-- Weakens everybody he touches, and his team feeds on the weak (his passive).
	{
		id = "venom_sage_attack",
		name = "Threefold Fang",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 3,
		template = "PROJECTILE_VOLLEY",
		effects = {
			{ op = "DAMAGE", mult = 1.2 },
			{ op = "STATUS", status = "ATTACK_DOWN", amount = 0.15 },
		},
	},
	{
		id = "venom_sage_skill",
		name = "Ivory Ward",
		slot = "SKILL",
		target = "SINGLE_ALLY",
		hits = 0,
		template = "SUPPORT_AURA_PULSE",
		effects = {
			{ op = "SHIELD", mult = 2.4, duration = 2, mend = { broken = 0.3, expired = 0.05, absorbed = 0.15 } },
		},
	},
	{
		id = "venom_sage_ult",
		name = "Pale Deluge",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 1,
		template = "BEAM_WAVE_FINISHER",
		effects = {
			{ op = "DAMAGE", mult = 1.4 },
			{ op = "STATUS", status = "ATTACK_DOWN", amount = 0.15 },
			{ op = "HEAL", mult = 1.5, scope = "ALLIES" },
		},
	},
	{
		id = "venom_sage_chase",
		name = "Undertow",
		slot = "CHASE",
		hits = 1,
		triggers = { "LOW_FLOAT" },
		template = "MELEE_DASH_STRIKE",
		effects = {
			{ op = "DAMAGE", mult = 0.6 },
			{ op = "STATUS", status = "ATTACK_DOWN", amount = 0.15 },
			{ op = "COMBO", state = "KNOCKDOWN" },
		},
	},

	---------------------------------------------------------------- Tide Surgeon
	{
		id = "tide_surgeon_attack",
		name = "Fine Incision",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		template = "SWORD_SLASHES",
		effects = {
			{ op = "DAMAGE", mult = 1 },
			{ op = "DISPEL", count = 1, during = "TIDE", note = "During Operating Tide: strips 1 buff" },
			{
				op = "SHIELD",
				mult = 0.6,
				scope = "LOWEST_HP_ALLY",
				during = "TIDE",
				onDispel = true,
				note = "and turns it into a 60% Shield for the weakest ally",
			},
		},
	},
	{
		id = "tide_surgeon_skill",
		name = "Operating Tide",
		slot = "SKILL",
		target = "SINGLE_ALLY",
		hits = 0,
		cooldown = 4,
		template = "SUPPORT_AURA_PULSE",
		effects = {
			{ op = "CLEANSE", count = 1 },
			{ op = "HEAL", mult = 1.9 },
			{
				op = "STATUS",
				status = "TIDE",
				stacks = 2,
				duration = 3,
				scope = "SELF",
				note = "2 stitches for 3 turns",
			},
		},
	},
	-- The Lifeline picks its patient before anybody is healed.
	{
		id = "tide_surgeon_ult",
		name = "Second Opinion",
		slot = "ULT",
		target = "AOE_ALLY",
		hits = 0,
		template = "SUPPORT_AURA_PULSE",
		effects = {
			{ op = "STATUS", status = "LIFELINE", duration = 2, scope = "LOWEST_HP_ALLY" },
			{ op = "HEAL", mult = 1.5 },
		},
	},
	{
		id = "tide_surgeon_chase",
		name = "Switchback",
		slot = "CHASE",
		hits = 1,
		triggers = { "KNOCKBACK", "KNOCKDOWN" },
		template = "AIR_INTERCEPT_JUGGLE",
		effects = {
			{ op = "DAMAGE", mult = 0.48 },
			{ op = "COMBO", state = "LOW_FLOAT" },
		},
	},

	------------------------------------------- Units still to be drawn (Units.luau, `later`)
	---------------------------------------------------------- Spiky Gold Warrior
	{
		id = "spiky_gold_warrior_attack",
		name = "Breakfast Rush",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 4,
		template = "MELEE_DASH_STRIKE",
		effects = {
			{ op = "DAMAGE", mult = 1.0 },
		},
	},
	{
		id = "spiky_gold_warrior_skill",
		name = "Comet Kick",
		slot = "SKILL",
		target = "SINGLE_ENEMY",
		hits = 3,
		template = "MELEE_DASH_STRIKE",
		effects = {
			-- Then he teleports behind the target and chases his own kick.
			{ op = "DAMAGE", mult = 1.5 },
			{ op = "COMBO", state = "KNOCKBACK" },
		},
	},
	{
		id = "spiky_gold_warrior_ult",
		name = "Sunrise Cannon",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 6,
		template = "BEAM_WAVE_FINISHER",
		effects = {
			{ op = "DAMAGE", mult = 1.35 },
			{ op = "COMBO", state = "KNOCKDOWN" },
		},
	},
	{
		id = "spiky_gold_warrior_chase",
		name = "Right Behind You",
		slot = "CHASE",
		hits = 3,
		triggers = { "KNOCKDOWN", "KNOCKBACK" },
		template = "BEHIND_TELEPORT_KICK",
		effects = {
			{ op = "DAMAGE", mult = 0.24 },
			{ op = "COMBO", state = "HIGH_FLOAT" },
		},
	},
	------------------------------------------------------------ Azure Slime King
	{
		id = "azure_slime_king_attack",
		name = "Jelly Jab",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 2,
		template = "MELEE_DASH_STRIKE",
		effects = {
			{ op = "DISPEL", count = 1 },
			{ op = "DAMAGE", mult = 1.0 },
		},
	},
	{
		id = "azure_slime_king_skill",
		name = "Room for Everyone",
		slot = "SKILL",
		target = "AOE_ALLY",
		hits = 0,
		template = "SUPPORT_AURA_PULSE",
		effects = {
			{ op = "CLEANSE", count = 1 },
			{ op = "SHIELD", scale = "CASTER_MAX_HP", mult = 0.12, adds = true },
		},
	},
	{
		id = "azure_slime_king_ult",
		name = "One Big Bite",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 3,
		template = "AOE_DOMAIN_BURST",
		effects = {
			{ op = "DISPEL", count = 2 },
			{ op = "DAMAGE", mult = 1.5 },
			{ op = "STATUS", status = "ATTACK_DOWN" },
			{ op = "COMBO", state = "LOW_FLOAT" },
		},
	},
	{
		id = "azure_slime_king_chase",
		name = "Trampoline",
		slot = "CHASE",
		hits = 2,
		triggers = { "HIGH_FLOAT", "KNOCKBACK" },
		template = "AIR_INTERCEPT_JUGGLE",
		effects = {
			{ op = "DAMAGE", mult = 0.27 },
			{ op = "COMBO", state = "LOW_FLOAT" },
		},
	},
	--------------------------------------------------------- Sand Gourd Guardian
	{
		id = "sand_gourd_guardian_attack",
		name = "Grain Lash",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 2,
		template = "PROJECTILE_VOLLEY",
		effects = {
			{ op = "DAMAGE", mult = 1.3 },
			{ op = "STATUS", status = "DEFENSE_DOWN", chance = 0.4 },
		},
	},
	{
		id = "sand_gourd_guardian_skill",
		name = "Drifting Rampart",
		slot = "SKILL",
		target = "SELF",
		hits = 0,
		template = "SUPPORT_AURA_PULSE",
		effects = {
			{ op = "GUARD", duration = 2 },
			{ op = "SHIELD", scale = "MAX_HP", mult = 0.25, scope = "SELF" },
		},
	},
	{
		id = "sand_gourd_guardian_ult",
		name = "Desert Lullaby",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 5,
		template = "GROUND_QUAKE",
		effects = {
			{ op = "DAMAGE", mult = 2.0 },
			{ op = "STATUS", status = "ATTACK_DOWN" },
			{ op = "COMBO", state = "KNOCKDOWN" },
		},
	},
	{
		id = "sand_gourd_guardian_chase",
		name = "Gritty Grip",
		slot = "CHASE",
		hits = 3,
		triggers = { "KNOCKBACK", "LOW_FLOAT" },
		template = "GROUND_SLAM_SHOCKWAVE",
		effects = {
			{ op = "DAMAGE", mult = 0.36 },
			{ op = "COMBO", state = "KNOCKDOWN" },
		},
	},
	------------------------------------------------------------ Shield Only Hero
	{
		id = "shield_only_hero_attack",
		name = "Grudge Bash",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		template = "MELEE_DASH_STRIKE",
		effects = {
			-- Also what he counters with, so whoever hits him catches fire.
			{ op = "DAMAGE", mult = 0.8 },
			{ op = "STATUS", status = "BURN" },
		},
	},
	{
		id = "shield_only_hero_skill",
		name = "Come at Me",
		slot = "SKILL",
		target = "SELF",
		hits = 0,
		template = "SUPPORT_AURA_PULSE",
		effects = {
			{ op = "TAUNT", duration = 2 },
			{ op = "STATUS", status = "COUNTERATTACK", duration = 2 },
			{ op = "SHIELD", scale = "MAX_HP", mult = 0.1 },
		},
	},
	{
		id = "shield_only_hero_ult",
		name = "Bonfire Bulwark",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 4,
		template = "AOE_DOMAIN_BURST",
		effects = {
			{ op = "DAMAGE", mult = 1.2 },
			{ op = "STATUS", status = "BURN" },
			{ op = "SHIELD", scale = "CASTER_MAX_HP", mult = 0.12, scope = "ALLIES" },
			{ op = "COMBO", state = "KNOCKBACK" },
		},
	},
	{
		id = "shield_only_hero_chase",
		name = "Boomerang Buckler",
		slot = "CHASE",
		hits = 2,
		triggers = { "KNOCKDOWN", "KNOCKBACK" },
		template = "PROJECTILE_VOLLEY",
		effects = {
			{ op = "DAMAGE", mult = 0.27 },
			{ op = "COMBO", state = "LOW_FLOAT" },
		},
	},
	------------------------------------------------------------- Drowsy Elf Mage
	{
		id = "drowsy_elf_mage_attack",
		name = "Everyday Zap",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 3,
		template = "PROJECTILE_VOLLEY",
		effects = {
			{ op = "DAMAGE", mult = 1.3 },
		},
	},
	{
		id = "drowsy_elf_mage_skill",
		name = "Five More Minutes",
		slot = "SKILL",
		target = "SINGLE_ENEMY",
		hits = 1,
		initialCooldown = 2, -- or every Ult of the team would be ready in round 1
		template = "BEAM_WAVE_FINISHER",
		effects = {
			{ op = "DAMAGE", mult = 2.0 },
			{ op = "STATUS", status = "SILENCE", duration = 2 },
			{ op = "COMBO", state = "LOW_FLOAT" },
		},
	},
	{
		id = "drowsy_elf_mage_ult",
		name = "Meadow Out of Nowhere",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 5,
		template = "AOE_DOMAIN_BURST",
		effects = {
			{ op = "DAMAGE", mult = 1.7 },
			{ op = "STATUS", status = "SILENCE", duration = 2, scope = "PRIMARY" },
			{ op = "COMBO", state = "HIGH_FLOAT" },
		},
	},
	{
		id = "drowsy_elf_mage_chase",
		name = "Lift and Drift",
		slot = "CHASE",
		hits = 2,
		triggers = { "KNOCKDOWN", "LOW_FLOAT" },
		template = "PROJECTILE_VOLLEY",
		effects = {
			{ op = "DAMAGE", mult = 0.36 },
			{ op = "COMBO", state = "HIGH_FLOAT" },
		},
	},
	------------------------------------------------------------ Bargain Day Hero
	{
		id = "bargain_day_hero_attack",
		name = "Polite Tap",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		template = "MELEE_DASH_STRIKE",
		effects = {
			{ op = "DAMAGE", mult = 1.2 },
		},
	},
	{
		id = "bargain_day_hero_skill",
		name = "Speedy Errand",
		slot = "SKILL",
		target = "SINGLE_ENEMY",
		hits = 12,
		template = "MELEE_DASH_STRIKE",
		effects = {
			{ op = "DAMAGE", mult = 1.8 },
			{ op = "COMBO", state = "KNOCKDOWN" },
		},
	},
	{
		id = "bargain_day_hero_ult",
		name = "Actually Trying",
		slot = "ULT",
		target = "SINGLE_ENEMY",
		hits = 1,
		template = "POWER_PUNCH",
		effects = {
			{ op = "DAMAGE", mult = 3.4 },
			{ op = "COMBO", state = "KNOCKBACK" },
		},
	},
	{
		id = "bargain_day_hero_chase",
		name = "Wait for Me",
		slot = "CHASE",
		hits = 1,
		triggers = { "KNOCKBACK", "LOW_FLOAT" },
		template = "BEHIND_TELEPORT_KICK",
		effects = {
			{ op = "DAMAGE", mult = 0.33 },
			-- Keeps the target flying for the next Knockback chaser.
			{ op = "COMBO", state = "KNOCKBACK" },
		},
	},
	--------------------------------------------------------- Butterfly Physician
	{
		id = "butterfly_physician_attack",
		name = "Wing Needle",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 2,
		template = "MELEE_DASH_STRIKE",
		effects = {
			{ op = "DAMAGE", mult = 0.9 },
			{ op = "STATUS", status = "POISON" },
		},
	},
	{
		id = "butterfly_physician_skill",
		name = "Bitter Medicine",
		slot = "SKILL",
		target = "SINGLE_ENEMY",
		hits = 3,
		template = "BLINK_SLASHES",
		effects = {
			{ op = "DAMAGE", mult = 1.2 },
			{ op = "STATUS", status = "POISON" },
			{ op = "HEAL", scale = "ATK", mult = 1.1, scope = "LOWEST_HP_ALLY" },
			{ op = "COMBO", state = "LOW_FLOAT" },
		},
	},
	{
		id = "butterfly_physician_ult",
		name = "Thousand Wing Waltz",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 8,
		template = "BLINK_STORM",
		effects = {
			{ op = "DAMAGE", mult = 1.0 },
			{ op = "STATUS", status = "POISON" },
			{ op = "HEAL", scale = "ATK", mult = 0.7, scope = "ALLIES" },
			{ op = "COMBO", state = "HIGH_FLOAT" },
		},
	},
	{
		id = "butterfly_physician_chase",
		name = "Flutter Step",
		slot = "CHASE",
		hits = 2,
		triggers = { "KNOCKDOWN" },
		template = "AIR_INTERCEPT_JUGGLE",
		effects = {
			{ op = "DAMAGE", mult = 0.27 },
			{ op = "STATUS", status = "POISON" },
			{ op = "COMBO", state = "LOW_FLOAT" },
		},
	},
	------------------------------------------------------------- Copy Eye Sensei
	{
		id = "copy_eye_sensei_attack",
		name = "Page Turner",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 2,
		template = "MELEE_DASH_STRIKE",
		effects = {
			{ op = "DAMAGE", mult = 1.1 },
			{ op = "STATUS", status = "ATTACK_DOWN", chance = 0.5 },
		},
	},
	{
		id = "copy_eye_sensei_skill",
		name = "Seen It Before",
		slot = "SKILL",
		target = "SINGLE_ENEMY",
		hits = 3,
		template = "MELEE_DASH_STRIKE",
		effects = {
			{ op = "DISPEL", count = 1 },
			{ op = "DAMAGE", mult = 1.7 },
			{ op = "STATUS", status = "DEFENSE_DOWN" },
			{ op = "COMBO", state = "HIGH_FLOAT" },
		},
	},
	{
		id = "copy_eye_sensei_ult",
		name = "Borrowed Thunder",
		slot = "ULT",
		target = "SINGLE_ENEMY",
		hits = 5,
		template = "LIGHTNING_RUSH",
		effects = {
			{ op = "DAMAGE", mult = 2.7 },
			{ op = "STATUS", status = "SILENCE", duration = 2 },
			{ op = "COMBO", state = "KNOCKBACK" },
		},
	},
	{
		id = "copy_eye_sensei_chase",
		name = "Me Too",
		slot = "CHASE",
		hits = 2,
		triggers = { "HIGH_FLOAT", "LOW_FLOAT", "KNOCKDOWN", "KNOCKBACK" },
		template = "AIR_INTERCEPT_JUGGLE",
		effects = {
			-- He has seen every launch before, so he can follow all four.
			{ op = "DAMAGE", mult = 0.24 },
			{ op = "COMBO", state = "LOW_FLOAT" },
		},
	},
	------------------------------------------------------------- One Boom Wizard
	{
		id = "one_boom_wizard_attack",
		name = "Staff Bonk",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		template = "MELEE_DASH_STRIKE",
		effects = {
			{ op = "DAMAGE", mult = 0.8 },
		},
	},
	{
		id = "one_boom_wizard_skill",
		name = "Dramatic Speech",
		slot = "SKILL",
		target = "SELF",
		hits = 0,
		template = "SUPPORT_AURA_PULSE",
		effects = {
			{ op = "STATUS", status = "ATTACK_UP", duration = 3 },
			{ op = "ULT_CHARGE", count = 1 },
			{ op = "SHIELD", scale = "MAX_HP", mult = 0.1 },
		},
	},
	{
		id = "one_boom_wizard_ult",
		name = "The Only Spell I Know",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 1,
		initialCooldown = 3,
		template = "AOE_DOMAIN_BURST",
		effects = {
			{ op = "DAMAGE", mult = 2.4 },
			{ op = "STATUS", status = "BURN" },
			{ op = "COMBO", state = "HIGH_FLOAT" },
			-- Worn out: she skips her next turn, unless a friend cleanses her first.
			{ op = "STATUS", status = "STUN", scope = "SELF" },
		},
	},
	{
		id = "one_boom_wizard_chase",
		name = "Runaway Spark",
		slot = "CHASE",
		hits = 2,
		triggers = { "HIGH_FLOAT" },
		template = "PROJECTILE_VOLLEY",
		effects = {
			{ op = "DAMAGE", mult = 0.27 },
			{ op = "STATUS", status = "BURN" },
			{ op = "COMBO", state = "KNOCKBACK" },
		},
	},
	------------------------------------------------------------ Gentle Tin Giant
	{
		id = "gentle_tin_giant_attack",
		name = "Careful Pat",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 1,
		template = "MELEE_DASH_STRIKE",
		effects = {
			{ op = "DAMAGE", mult = 1.0 },
			{ op = "STATUS", status = "ATTACK_DOWN", chance = 0.5 },
		},
	},
	{
		id = "gentle_tin_giant_skill",
		name = "Behind Me, Please",
		slot = "SKILL",
		target = "SELF",
		hits = 0,
		template = "SUPPORT_AURA_PULSE",
		effects = {
			{ op = "TAUNT", duration = 2 },
			{ op = "STATUS", status = "BRACE", duration = 2 },
			{ op = "SHIELD", scale = "MAX_HP", mult = 0.1 },
		},
	},
	{
		id = "gentle_tin_giant_ult",
		name = "Chalk Circle Wall",
		slot = "ULT",
		target = "AOE_ALLY",
		hits = 0,
		template = "SUPPORT_AURA_PULSE",
		effects = {
			{ op = "SHIELD", scale = "CASTER_MAX_HP", mult = 0.15 },
			{ op = "STATUS", status = "DEFENSE_UP" },
		},
	},
	{
		id = "gentle_tin_giant_chase",
		name = "Soft Catch",
		slot = "CHASE",
		hits = 1,
		triggers = { "KNOCKBACK" },
		template = "GROUND_SLAM_SHOCKWAVE",
		effects = {
			{ op = "DAMAGE", mult = 0.36 },
			{ op = "COMBO", state = "KNOCKDOWN" },
		},
	},
	--------------------------------------------------------- Bamboo Muzzle Demon
	{
		id = "bamboo_muzzle_demon_attack",
		name = "Tumble Kick",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 2,
		template = "MELEE_DASH_STRIKE",
		effects = {
			{ op = "DAMAGE", mult = 1.0 },
			{ op = "COMBO", state = "KNOCKDOWN" },
		},
	},
	{
		id = "bamboo_muzzle_demon_skill",
		name = "Cozy Flames",
		slot = "SKILL",
		target = "SINGLE_ENEMY",
		hits = 2,
		template = "PROJECTILE_VOLLEY",
		effects = {
			{ op = "DAMAGE", mult = 1.4 },
			{ op = "STATUS", status = "BURN" },
			{ op = "STATUS", status = "ATTACK_UP", amount = 0.2, scope = "ALLIES" },
		},
	},
	{
		id = "bamboo_muzzle_demon_ult",
		name = "Moonlit Bonfire",
		slot = "ULT",
		target = "AOE_ENEMY",
		hits = 4,
		template = "BLACK_FLAME",
		effects = {
			{ op = "DAMAGE", mult = 1.3 },
			{ op = "STATUS", status = "BURN" },
			{ op = "COMBO", state = "HIGH_FLOAT" },
		},
	},
	{
		id = "bamboo_muzzle_demon_chase",
		name = "Box Jump",
		slot = "CHASE",
		hits = 2,
		triggers = { "LOW_FLOAT" },
		template = "AIR_INTERCEPT_JUGGLE",
		effects = {
			{ op = "DAMAGE", mult = 0.48 },
			{ op = "COMBO", state = "KNOCKDOWN" },
		},
	},
	-------------------------------------------------------------- Hairpin Healer
	{
		id = "hairpin_healer_attack",
		name = "Petal Dart",
		slot = "ATTACK",
		target = "SINGLE_ENEMY",
		hits = 2,
		template = "PROJECTILE_VOLLEY",
		effects = {
			{ op = "DAMAGE", mult = 1.2 },
			{ op = "COMBO", state = "LOW_FLOAT" },
		},
	},
	{
		id = "hairpin_healer_skill",
		name = "No Thank You",
		slot = "SKILL",
		target = "LOWEST_HP_ALLY",
		hits = 0,
		template = "SUPPORT_AURA_PULSE",
		effects = {
			{ op = "HEAL", scale = "ATK", mult = 2.0 },
			{ op = "CLEANSE", count = 1 },
			{ op = "SHIELD", scale = "ATK", mult = 0.8 },
		},
	},
	{
		id = "hairpin_healer_ult",
		name = "Six Petal Shelter",
		slot = "ULT",
		target = "AOE_ALLY",
		hits = 0,
		template = "SUPPORT_AURA_PULSE",
		effects = {
			{ op = "HEAL", scale = "ATK", mult = 1.5 },
			{ op = "STATUS", status = "DEFENSE_UP" },
		},
	},
	{
		id = "hairpin_healer_chase",
		name = "Soft Landing",
		slot = "CHASE",
		hits = 2,
		triggers = { "HIGH_FLOAT" },
		template = "AIR_INTERCEPT_JUGGLE",
		effects = {
			{ op = "DAMAGE", mult = 0.48 },
			{ op = "COMBO", state = "LOW_FLOAT" },
		},
	},
}

local Moves: { [string]: MoveDef } = {}
local groups = { list, MobMoves, RaidMoves }
for _, world in Worlds do
	table.insert(groups, world.moves)
end
for _, group in groups do
	for _, move in group do
		assert(Moves[move.id] == nil, `duplicate move id {move.id}`)
		Moves[move.id] = move
	end
end

return table.freeze(Moves)
