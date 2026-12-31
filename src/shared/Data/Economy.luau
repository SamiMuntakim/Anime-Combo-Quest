--!strict
-- Every economy number that isn't tied to one piece of content. Source:
-- docs/04-economy-and-liveops/currency-and-sinks.md and
-- docs/01-gameplay/progression-gear-pets.md. Tune here, then run
-- `lune run tools/economy_sim`.

local Economy = {
	RESOURCES = { "GOLD", "FREE_GEMS", "PAID_GEMS", "SUMMON_POINTS", "UNIT_XP", "AWAKEN_MAT", "GEAR_ORE" },

	-- The level cap grows with the story: how much each chapter's boss adds, by
	-- chapter. Nothing saves it; Meta/Upgrades.levelCap works it out.
	LEVEL_CAP_START = 30,
	LEVEL_CAP_GAIN = { 5, 5, 5, 5, 5, 5, 5, 5, 5, 5 },
	-- Leveling, from level L to L + 1. From LEVEL_LATE on it costs more on top, a
	-- fixed part and one that grows, so chapters from the 4th on take days, not one evening.
	LEVEL_XP_BASE = 10,
	LEVEL_XP_STEP = 5,
	LEVEL_GOLD_BASE = 20,
	LEVEL_GOLD_STEP = 10,
	LEVEL_LATE = 22,
	LEVEL_XP_LATE = 450,
	LEVEL_XP_LATE_STEP = 45,
	LEVEL_GOLD_LATE = 1300,
	LEVEL_GOLD_LATE_STEP = 135,

	-- XP units earn by fighting (Meta/FightXp): what the whole team shares, for each
	-- Training XP the stage pays. A defeat teaches this part of it, this often a day.
	FIGHT_XP = 1,
	FIGHT_XP_DEFEAT = 0.25,
	FIGHT_XP_DEFEATS = 10,

	-- Awakening tiers 1..5. `level`: what the unit has to reach first, so the last
	-- two belong to the second month.
	AWAKEN = {
		{ shards = 25, gold = 500 }, -- passive +20%, or something extra
		{ shards = 100, gold = 1000 }, -- ult +10%
		{ shards = 250, gold = 2000 }, -- HP / ATK / DEF +5%
		{ shards = 350, gold = 5000, level = 40 }, -- skill +10%
		{ shards = 450, gold = 12000, level = 50 }, -- HP / ATK / DEF +5% again
	} :: { { shards: number, gold: number, level: number? } },
	AWAKEN_PASSIVE = 0.2, -- tier 1
	AWAKEN_ULT = 0.1, -- tier 2
	AWAKEN_STATS = 0.05, -- tier 3
	AWAKEN_SKILL = 0.1, -- tier 4
	AWAKEN_TOP_STATS = 0.05, -- tier 5, on top of tier 3

	-- Summons with Gems. Same price per pull either way.
	PULL_COST = 100,
	RARITY_WEIGHT = { RARE = 65, EPIC = 30, LEGENDARY = 4.5, MYTHIC = 0.5 } :: { [string]: number }, -- percent
	PITY = { EPIC = 10, LEGENDARY = 35, MYTHIC = 90 } :: { [string]: number }, -- guaranteed within N pulls
	POINTS_PER_PULL = 1,
	-- The paid summon: Paid Gems, ten at a time, no Rares and no points.
	PAID_PULL_COST = 50,
	PAID_RARITY_WEIGHT = { RARE = 0, EPIC = 79, LEGENDARY = 20, MYTHIC = 1 } :: { [string]: number },
	PAID_PITY = { LEGENDARY = 10, MYTHIC = 50 } :: { [string]: number },
	EXCHANGE_POINTS = { RARE = 20, EPIC = 60, LEGENDARY = 150, MYTHIC = 300 }, -- pick a missing unit
	COPY_POINTS = { RARE = 10, EPIC = 30, LEGENDARY = 75, MYTHIC = 150 }, -- an extra copy of a unit you pick
	-- Supplies for points, `week` of each a week. One pull is one point, so the Gems give
	-- back a tenth at most. An entry without `resources` is an Arena ticket.
	POINT_SUPPLIES = {
		{ id = "GOLD", cost = 5, week = 5, resources = { GOLD = 4000 } },
		{ id = "UNIT_XP", cost = 5, week = 5, resources = { UNIT_XP = 1500 } },
		{ id = "FREE_GEMS", cost = 10, week = 2, resources = { FREE_GEMS = 100 } },
		{ id = "TICKET", cost = 3, week = 5 },
	} :: { { id: string, cost: number, week: number, resources: { [string]: number }? } },

	-- Extra copies (PRD D-05). They go in the bag, and the player spends up to five on
	-- the unit for +1 each. A Rare or Epic that could never be used pays Gold instead.
	-- The code calls the + a grade, as the saves do.
	GRADE_MAX = 5,
	GRADE_STATS = 0.02, -- HP / ATK / DEF for each +
	DUPLICATE_GOLD = { RARE = 150, EPIC = 400 },

	-- Gear.
	GEAR_MAX_LEVEL = 10,
	-- Up to +5 is cheap; +10 on a whole team takes about a month.
	GEAR_UPGRADE = {
		{ ore = 10, gold = 50 },
		{ ore = 15, gold = 75 },
		{ ore = 20, gold = 100 },
		{ ore = 25, gold = 125 },
		{ ore = 30, gold = 150 },
		{ ore = 40, gold = 300 },
		{ ore = 50, gold = 450 },
		{ ore = 60, gold = 600 },
		{ ore = 70, gold = 750 },
		{ ore = 80, gold = 900 },
	},
	GEAR_MAIL_MAX = 20, -- gear waiting for room in the bag; more turns into ore
	SALVAGE_ORE = { COMMON = 5, RARE = 10, EPIC = 20, LEGENDARY = 40, MYTHIC = 80 },
	GEAR_SLOTS_FREE = 150,
	GEAR_SLOTS_PASS = 250,

	-- Pets. A fused pet turns into hearts, and hearts raise another pet's level.
	PET_SLOTS_FREE = 100,
	PET_SLOTS_PASS = 100,
	PET_MAIL_MAX = 20, -- pets waiting for room; more turn into Gold
	PET_HEARTS = { 1, 1, 2, 2, 3, 3, 4, 4, 5 }, -- from level L to L + 1
	PET_WORTH = { RARE = 1, EPIC = 2, LEGENDARY = 4, MYTHIC = 8 }, -- hearts in a fresh pet
	PET_SAME_KIND = 2, -- a pet of the same kind is worth this many times as much
	PET_HEART_GOLD = 100, -- to fuse, per heart used
	PET_RELEASE_GOLD = { RARE = 150, EPIC = 400, LEGENDARY = 1000, MYTHIC = 2500 },
	PET_TRACKS = { RARE = 20, EPIC = 45, LEGENDARY = 100, MYTHIC = 200 }, -- wins to hatch one in the Den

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
	-- Wins a day that pay again for something already won: in full, then half,
	-- then nothing until 00:00 UTC. First wins and new waves always pay.
	REPEATS_FULL = 50,
	REPEATS_HALF = 100,
	WAVE_REPEAT = { GOLD = 40, UNIT_XP = 20 },
	WAVE_BOSS_EVERY = 5,
	WAVE_BOSS_MULT = 5,
	WAVE_BOSS_ORE = 20,
	WAVE_BOSS_SHARDS = 2,
	WAVE_TRIES = 2, -- a wave that breaks off can be taken up again once; then it is lost
	WAVE_CHECKPOINT_EVERY = 10,

	-- Free gems. With the story's bosses, the wave milestones and the Arena, this
	-- is every ordinary gem source in the game.
	PROLOGUE_GEMS = 1000, -- the first ten summons
	CHECK_IN_GEMS = 100, -- one pull a day
	DAILY_TRACK_GEMS = 50,
	WEEKLY_TRACK_GEMS = 600,
	CODE_GEMS_PER_28_DAYS = 200,
}

return table.freeze(Economy)
