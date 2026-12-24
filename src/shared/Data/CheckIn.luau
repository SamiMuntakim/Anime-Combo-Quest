--!strict
-- Check-in rewards. Days are counted, not chained: a missed day changes
-- nothing. Every day also pays Economy.CHECK_IN_GEMS.

local Types = require("../Meta/Types")

-- The player picks any unit of this rarity. One they own counts as a duplicate.
export type Choice = { id: string, rarity: Types.Rarity }
export type Milestone = { day: number, reward: Types.Reward?, choice: Choice? }
export type CycleMilestone = {
	day: number, -- within the cycle
	reward: Types.Reward,
	again: Types.Reward, -- in later cycles, when the cosmetic is already owned
}

local NEWCOMER: { Milestone } = {
	{ day = 1, reward = { cosmetics = { "frame_first_step" } } },
	{ day = 2, choice = { id = "day2", rarity = "EPIC" } },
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
	{ day = 7, choice = { id = "day7", rarity = "LEGENDARY" } },
}

-- The looks of the first three cycles; after that every cycle is the last one
-- again and pays its `again` rewards.
local VETERAN: { { CycleMilestone } } = {
	{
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
	},
	{
		{
			day = 7,
			reward = { cosmetics = { "title_second_helping" } },
			again = { resources = { GOLD = 1000 } },
		},
		{
			day = 14,
			reward = { cosmetics = { "frame_tea_house" } },
			again = { resources = { UNIT_XP = 750 } },
		},
		{
			day = 21,
			reward = { cosmetics = { "aura_warm_tea" } },
			again = { resources = { GEAR_ORE = 75 } },
		},
		{
			day = 28,
			reward = { cosmetics = { "skin_orange_fox_ninja_silver" } },
			again = { resources = { AWAKEN_MAT = 50 } },
		},
	},
	{
		{
			day = 7,
			reward = { cosmetics = { "title_part_of_the_furniture" } },
			again = { resources = { GOLD = 1000 } },
		},
		{
			day = 14,
			reward = { cosmetics = { "trail_lost_socks" } },
			again = { resources = { GEAR_ORE = 75 } },
		},
		{
			day = 21,
			reward = { resources = { UNIT_XP = 750 } },
			again = { resources = { UNIT_XP = 750 } },
		},
		{
			day = 28,
			reward = { cosmetics = { "skin_jade_empress_charcoal" } },
			again = { resources = { AWAKEN_MAT = 50 } },
		},
	},
}

return table.freeze({
	NEWCOMER = NEWCOMER,
	CYCLE_DAYS = 28, -- starts after the newcomer week and repeats
	VETERAN = VETERAN, -- one calendar for each cycle
})
