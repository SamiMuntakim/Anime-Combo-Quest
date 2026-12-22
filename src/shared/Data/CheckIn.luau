--!strict
-- Check-in rewards. Days are counted, not chained: a missed day changes
-- nothing. Every day also pays Economy.CHECK_IN_GEMS.

local Types = require("../Meta/Types")

-- The player picks one unit they don't own. `shards` instead, if they own all.
export type Choice = { id: string, rarity: Types.Rarity, shards: number }
export type Milestone = { day: number, reward: Types.Reward?, choice: Choice? }
export type CycleMilestone = {
	day: number, -- within the cycle
	reward: Types.Reward,
	again: Types.Reward, -- in later cycles, when the cosmetic is already owned
}

local NEWCOMER: { Milestone } = {
	{ day = 1, reward = { cosmetics = { "frame_first_step" } } },
	{ day = 2, choice = { id = "day2", rarity = "EPIC", shards = 20 } },
	{ day = 3, reward = { resources = { UNIT_XP = 250 } } },
	{
		day = 4,
		reward = {
			gear = {
				{ defId = "weapon_refined", secondary = "CRIT_RATE" },
				{ defId = "charm_hp_refined", secondary = "DEF" },
			},
		},
	},
	{ day = 5, reward = { resources = { AWAKEN_MAT = 25 } } },
	{ day = 6, reward = { resources = { GEAR_ORE = 50 } } },
	{ day = 7, choice = { id = "day7", rarity = "LEGENDARY", shards = 50 } },
}

local VETERAN: { CycleMilestone } = {
	{
		day = 7,
		reward = { cosmetics = { "title_regular" } },
		again = { resources = { GOLD = 1000 } },
	},
	{
		day = 14,
		reward = { cosmetics = { "frame_calendar_keeper" } },
		again = { resources = { UNIT_XP = 750 } },
	},
	{
		day = 21,
		reward = { cosmetics = { "trail_morning_glow" } },
		again = { resources = { GEAR_ORE = 75 } },
	},
	{
		day = 28,
		reward = { cosmetics = { "skin_crimson_crow_silver" } },
		again = { resources = { AWAKEN_MAT = 50 } },
	},
}

return table.freeze({
	NEWCOMER = NEWCOMER,
	CYCLE_DAYS = 28, -- starts after the newcomer week and repeats
	VETERAN = VETERAN,
})
