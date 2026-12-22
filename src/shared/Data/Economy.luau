--!strict
-- Every economy number that isn't tied to one piece of content. Source:
-- docs/04-economy-and-liveops/currency-and-sinks.md and
-- docs/01-gameplay/progression-gear-pets.md. Tune here, then run
-- `lune run tools/economy_sim`.

local Economy = {
	RESOURCES = { "GOLD", "FREE_GEMS", "PAID_GEMS", "SUMMON_POINTS", "UNIT_XP", "AWAKEN_MAT", "GEAR_ORE" },

	-- Leveling, from level L to L + 1.
	LEVEL_CAP = 30,
	LEVEL_XP_BASE = 10,
	LEVEL_XP_STEP = 5,
	LEVEL_GOLD_BASE = 20,
	LEVEL_GOLD_STEP = 10,

	-- Awakening tiers 1..3.
	AWAKEN = {
		{ shards = 25, gold = 500 }, -- passive +10%
		{ shards = 50, gold = 1000 }, -- ult +10%
		{ shards = 100, gold = 2000 }, -- HP / ATK / DEF +5% and a card frame
	},
	AWAKEN_POTENCY = 0.1, -- tiers 1 and 2
	AWAKEN_STATS = 0.05, -- tier 3

	-- Summons. Same price per pull either way.
	PULL_COST = 100,
	RARITY_WEIGHT = { RARE = 60, EPIC = 30, LEGENDARY = 9, MYTHIC = 1 }, -- percent
	PITY = { EPIC = 10, LEGENDARY = 30, MYTHIC = 75 }, -- guaranteed within N pulls
	POINTS_PER_PULL = 1,
	EXCHANGE_POINTS = { RARE = 20, EPIC = 60, LEGENDARY = 150, MYTHIC = 300 }, -- pick a missing unit

	-- Duplicates (PRD D-05). Each of the first five raises the unit's grade. After
	-- that a Legendary or Mythic is kept as a spare copy, and the rest pay Gold.
	GRADE_MAX = 5,
	GRADE_STATS = 0.02, -- HP / ATK / DEF per grade
	DUPLICATE_GOLD = { RARE = 150, EPIC = 400 },

	-- Gear.
	GEAR_MAX_LEVEL = 10,
	GEAR_UPGRADE_ORE = 10, -- x next level
	GEAR_UPGRADE_GOLD = 50, -- x next level
	GEAR_MAIL_MAX = 20, -- gear waiting for room in the bag; more turns into ore
	SALVAGE_ORE = { COMMON = 5, REFINED = 10, MASTERWORK = 20 },
	GEAR_SLOTS_FREE = 150,
	GEAR_SLOTS_PASS = 250,

	-- Passes.
	VIP_BONUS = 0.25, -- more gems from playing; Gold for restricted players

	TEAM_PRESETS = 6,
	-- Team names are picked, not typed: typed text needs Roblox's text filter.
	TEAM_NAMES = {
		"Team 1",
		"Team 2",
		"Team 3",
		"Team 4",
		"Team 5",
		"Team 6",
		"Story",
		"Waves",
		"Boss",
		"Event",
		"Combo",
		"Burst",
		"Tank",
		"Heal",
		"Test",
		"Favorites",
	},

	-- Repeat farming, per win.
	STORY_REPEAT = { GOLD = 100, UNIT_XP = 50 },
	WAVE_REPEAT = { GOLD = 40, UNIT_XP = 20 },
	WAVE_BOSS_EVERY = 5,
	WAVE_BOSS_MULT = 5,
	WAVE_BOSS_ORE = 10,
	WAVE_CHECKPOINT_EVERY = 10,

	-- Free gems. With stage 5, the chapter 1 boss and the wave milestones in
	-- Data/Stages, this is every ordinary gem source in the game.
	PROLOGUE_GEMS = 300,
	CHECK_IN_GEMS = 100, -- one pull a day
	WEEKLY_TRACK_GEMS = 400,
	CODE_GEMS_PER_28_DAYS = 200,
}

return table.freeze(Economy)
