--!strict
-- Season pass schedule and tiers: 28 days on, 7 days rest, 10 tiers. The free
-- track holds resources (never gems), a frame and a recolor. The paid track
-- holds fixed cosmetics only, never gems or power, and tiers are never sold.

local Calendar = require("../Meta/Calendar")
local Types = require("../Meta/Types")

export type TierDef = { free: Types.Reward, paid: Types.Reward }

export type SeasonDef = {
	id: string, -- never reuse one; saved progress is keyed by it
	name: string,
	blurb: string,
	tint: { number }, -- 0-255
	startsAt: number, -- UTC seconds; a Monday, so it holds four whole quest weeks
	endsAt: number,
	tiers: { TierDef },
}

local utc = Calendar.utc

local function pay(resource: string, amount: number): Types.Reward
	return { resources = { [resource] = amount } }
end

local function wear(...: string): Types.Reward
	return { cosmetics = { ... } }
end

local list: { SeasonDef } = {
	{
		id = "season_1",
		name = "Rooftop Neon",
		blurb = "Night runs over a city that never turns its signs off.",
		tint = { 110, 90, 230 },
		startsAt = utc(2026, 12, 28),
		endsAt = utc(2027, 1, 25),
		tiers = {
			{ free = pay("GOLD", 1000), paid = wear("title_night_runner") },
			{ free = pay("UNIT_XP", 500), paid = wear("frame_neon_sign") },
			{ free = wear("frame_city_skyline"), paid = wear("trail_tail_lights") },
			{ free = pay("GEAR_ORE", 60), paid = wear("skin_yellow_flash_signal") },
			{ free = pay("AWAKEN_MAT", 25), paid = wear("sound_power_on") },
			{ free = pay("GOLD", 2000), paid = wear("title_never_sleeps") },
			{ free = pay("UNIT_XP", 1000), paid = wear("aura_flickering_sign") },
			{ free = pay("GEAR_ORE", 100), paid = wear("skin_limitless_frost_red_sign") },
			{ free = pay("AWAKEN_MAT", 50), paid = wear("aura_city_glow") },
			{
				free = wear("skin_lightning_avenger_city_pulse"),
				paid = wear("skin_crimson_crow_neon", "trail_neon_feathers"),
			},
		},
	},
	{
		id = "season_2",
		name = "Moonlit Harbor",
		blurb = "Slow boats, silver water and chimes on every mast.",
		tint = { 60, 150, 190 },
		startsAt = utc(2027, 2, 1),
		endsAt = utc(2027, 3, 1),
		tiers = {
			{ free = pay("UNIT_XP", 500), paid = wear("title_deckhand") },
			{ free = pay("GOLD", 1000), paid = wear("frame_ships_wheel") },
			{ free = wear("frame_full_moon"), paid = wear("trail_wake") },
			{ free = pay("GEAR_ORE", 60), paid = wear("skin_limitless_frost_tide") },
			{ free = pay("AWAKEN_MAT", 25), paid = wear("sound_harbor_chimes") },
			{ free = pay("UNIT_XP", 1000), paid = wear("title_captain_of_the_night") },
			{ free = pay("GOLD", 2000), paid = wear("aura_harbor_lamps") },
			{ free = pay("GEAR_ORE", 100), paid = wear("skin_crimson_crow_sea_glass") },
			{ free = pay("AWAKEN_MAT", 50), paid = wear("aura_moon_path") },
			{
				free = wear("skin_orange_fox_ninja_harbor"),
				paid = wear("skin_yellow_flash_moonlit", "trail_silver_fish"),
			},
		},
	},
}

return table.freeze({
	list = list, -- in start order, never overlapping
	TIERS = 10,
	-- Season XP comes from quests only: about 100 on an ordinary day plus 150 a
	-- week, so 10 tiers take about 17 days of play.
	TIER_XP = 200,
})
