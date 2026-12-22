--!strict
-- Async Arena numbers and content: tickets, rating, tiers, rewards, fairness and
-- the training rivals that fill an empty list. Check the balance with
-- `lune run tools/arena_check`.

local Calendar = require("../Meta/Calendar")
local Types = require("../Meta/Types")

export type TierDef = {
	id: string,
	name: string,
	from: number, -- rating it starts at
	tone: string, -- UI/Theme tone
	reward: Types.Reward, -- at the end of a season, for the best tier reached
}

export type SeasonDef = { number: number, name: string, tint: { number }, startsAt: number, endsAt: number }

local TIERS: { TierDef } = {
	{
		id = "SPROUT",
		name = "Sprout",
		from = 0,
		tone = "green",
		reward = { resources = { FREE_GEMS = 50, GOLD = 1000 } },
	},
	{
		id = "BRAWLER",
		name = "Brawler",
		from = 1100,
		tone = "blue",
		reward = {
			resources = { FREE_GEMS = 100, GOLD = 1500, AWAKEN_MAT = 10 },
			cosmetics = { "title_arena_brawler" },
		},
	},
	{
		id = "RIVAL",
		name = "Rival",
		from = 1250,
		tone = "teal",
		reward = { resources = { FREE_GEMS = 150, GOLD = 2000, AWAKEN_MAT = 15 }, cosmetics = { "frame_arena_rival" } },
	},
	{
		id = "ACE",
		name = "Ace",
		from = 1400,
		tone = "violet",
		reward = { resources = { FREE_GEMS = 200, GOLD = 2500, AWAKEN_MAT = 20 }, cosmetics = { "title_arena_ace" } },
	},
	{
		id = "MASTER",
		name = "Master",
		from = 1600,
		tone = "red",
		reward = { resources = { FREE_GEMS = 250, GOLD = 3000, AWAKEN_MAT = 30 }, cosmetics = { "frame_arena_master" } },
	},
	{
		id = "CHAMPION",
		name = "Champion",
		from = 1850,
		tone = "gold",
		reward = {
			resources = { FREE_GEMS = 300, GOLD = 4000, AWAKEN_MAT = 40 },
			cosmetics = { "title_arena_champion" },
		},
	},
	{
		id = "SKYBREAKER",
		name = "Skybreaker",
		from = 2150,
		tone = "MYTHIC",
		reward = {
			resources = { FREE_GEMS = 350, GOLD = 5000, AWAKEN_MAT = 50 },
			cosmetics = { "title_skybreaker", "frame_skybreaker" },
		},
	},
}

-- The seasons take turns with these.
local THEMES: { { name: string, tint: { number } } } = {
	{ name = "Season of Embers", tint = { 235, 110, 60 } },
	{ name = "Season of Tides", tint = { 70, 150, 230 } },
	{ name = "Season of Gales", tint = { 90, 205, 150 } },
	{ name = "Season of Lanterns", tint = { 245, 190, 80 } },
	{ name = "Season of Comets", tint = { 160, 110, 240 } },
	{ name = "Season of Blossoms", tint = { 240, 130, 175 } },
}

local WEEKS = 4
local FIRST_WEEK = Calendar.week(Calendar.utc(2026, 11, 30))

local Arena = {
	TICKETS = 5, -- each UTC day; what is left doesn't carry over
	TRIES = 2, -- a battle that breaks off can be taken up again once; then it is a loss
	HISTORY = 10,

	-- Rating. A win pays more against a stronger rival, a loss costs less.
	START = 1000,
	FLOOR = 900,
	RESET = 0.5, -- of the rating above START that a new season keeps
	SPREAD = 400, -- rating gap at which the higher one wins 10 times out of 11
	WIN = { factor = 32, min = 8, max = 28 },
	LOSS = { factor = 24, min = 4, max = 18 },
	-- For the defender, who may be asleep: little either way, and never more than
	-- DEFENCE_DAY_LOSS a day.
	DEFENCE_WIN = 4,
	DEFENCE_LOSS = 4,
	DEFENCE_DAY_LOSS = 20,

	-- What the three rivals should be rated, next to the player.
	STEPS = { -90, 0, 90 },
	REACH = 150, -- how far from its step a rival may be
	OUTGROWN = 1.05, -- a team this much stronger than the one rivals were found for needs new ones
	POWER_REACH = 1.4, -- never more than this many times stronger or weaker
	-- Training rivals, next to the player's team; BOT_GROWTH stronger for each
	-- rating point past START, so a high tier has to be earned against them too.
	BOT_POWER = { 0.93, 1, 1.07 },
	BOT_GROWTH = 0.0001,

	-- Fair play. The defender opens (docs/01-gameplay/combat-system.md), so the
	-- attacker's team starts behind a shield. A power difference counts up to GAP:
	-- past that the weaker team is lifted until it is that close.
	SHIELD = 0.3,
	GAP = 1.1,

	WIN_REWARD = { resources = { GOLD = 100, UNIT_XP = 50 } } :: Types.Reward,
	LOSS_REWARD = { resources = { GOLD = 40, UNIT_XP = 20 } } :: Types.Reward,
	WEEKLY_WINS = 5,
	WEEKLY_REWARD = { resources = { FREE_GEMS = 50, GEAR_ORE = 20 } } :: Types.Reward,

	TIERS = table.freeze(TIERS),

	BOT_NAMES = {
		"Old Tanuki",
		"Miss Thunderclap",
		"Bamboo Ben",
		"Captain Dumpling",
		"Quiet Heron",
		"Rolling Koi",
		"Granny Typhoon",
		"Paper Tiger",
		"Lucky Lantern",
		"Iron Radish",
		"Sleepy Boar",
		"Twin Tail Tomo",
	},
	-- Formations that play well together.
	BOT_TEAMS = {
		{ "iron_monk", "gale_ronin", "venom_shade", "lotus_sage" },
		{ "tidebreaker", "gale_ronin", "crimson_crow", "lotus_sage" },
		{ "orange_fox_ninja", "crimson_crow", "tidebreaker", "cherry_blossom_medic" },
		{ "yellow_flash", "crimson_crow", "lightning_avenger", "orange_fox_ninja" },
		{ "tidebreaker", "orange_fox_ninja", "yellow_flash", "jade_empress" },
		{ "iron_monk", "orange_fox_ninja", "shrine_tyrant", "cherry_blossom_medic" },
		{ "gale_ronin", "lightning_avenger", "venom_shade", "jade_empress" },
		{ "shrine_tyrant", "yellow_flash", "tidebreaker", "lotus_sage" },
	},
}

-- Seasons follow each other without a break and are worked out from the clock.
function Arena.season(now: number): SeasonDef
	local number = (Calendar.week(now) - FIRST_WEEK) // WEEKS + 1
	local theme = THEMES[(number - 1) % #THEMES + 1]
	local first = FIRST_WEEK + (number - 1) * WEEKS
	return {
		number = number,
		name = theme.name,
		tint = theme.tint,
		startsAt = Calendar.weekStart(first),
		endsAt = Calendar.weekStart(first + WEEKS),
	}
end

-- Index into TIERS.
function Arena.tier(rating: number): number
	local index = 1
	for i, tier in TIERS do
		if rating >= tier.from then
			index = i
		end
	end
	return index
end

-- What a season pays: the resources of the best tier, and the looks of every
-- tier up to it.
function Arena.seasonReward(tier: number): Types.Reward
	local cosmetics = {}
	for i = 1, tier do
		for _, id in TIERS[i].reward.cosmetics or {} do
			table.insert(cosmetics, id)
		end
	end
	return { resources = table.clone(TIERS[tier].reward.resources :: any), cosmetics = cosmetics }
end

return table.freeze(Arena)
