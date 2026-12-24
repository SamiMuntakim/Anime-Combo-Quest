--!strict
-- Season pass schedule and tiers: 28 days on, 7 days rest, 10 tiers. The free
-- track holds resources (never gems), a frame and a recolor. The paid track
-- holds fixed cosmetics only, never gems or power, and tiers are never sold.
-- Every season likes one kind of quest best (`focus`), so each plays a little
-- differently.

local Calendar = require("../Meta/Calendar")
local Counters = require("../Meta/Counters")
local Types = require("../Meta/Types")

export type TierDef = { free: Types.Reward, paid: Types.Reward }

export type SeasonDef = {
	id: string, -- never reuse one; saved progress is keyed by it
	name: string,
	blurb: string,
	tint: { number }, -- 0-255
	startsAt: number, -- UTC seconds; a Monday, so it holds four whole quest weeks
	endsAt: number,
	focus: { Counters.CounterId }, -- quests that count one of these pay FOCUS_XP on top
	focusText: string, -- those quests, for the season screen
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
		startsAt = utc(2027, 3, 29),
		endsAt = utc(2027, 4, 26),
		focus = { "CHASES_TRIGGERED", "GOLD_SPENT" },
		focusText = "Chase and gold quests",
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
		startsAt = utc(2027, 5, 3),
		endsAt = utc(2027, 5, 31),
		focus = { "WAVES_CLEARED", "STORY_CLEARED" },
		focusText = "Wave and story quests",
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
	{
		id = "season_3",
		name = "Cloud Garden",
		blurb = "A garden on floating islands. Mind the edge, and please water the daisies.",
		tint = { 120, 210, 150 },
		startsAt = utc(2027, 6, 7),
		endsAt = utc(2027, 7, 5),
		focus = { "UPGRADES_DONE", "UNITS_LEVELED" },
		focusText = "Level and upgrade quests",
		tiers = {
			{ free = pay("GOLD", 1000), paid = wear("title_cloud_gardener") },
			{ free = pay("UNIT_XP", 500), paid = wear("frame_cloud_ring") },
			{ free = wear("frame_garden_gate"), paid = wear("trail_flower_path") },
			{ free = pay("GEAR_ORE", 60), paid = wear("skin_shrine_tyrant_blossom") },
			{ free = pay("AWAKEN_MAT", 25), paid = wear("pose_garden_party") },
			{ free = pay("GOLD", 2000), paid = wear("title_head_in_the_clouds") },
			{ free = pay("UNIT_XP", 1000), paid = wear("aura_garden_breeze") },
			{ free = pay("GEAR_ORE", 100), paid = wear("skin_black_wolf_moss") },
			{ free = pay("AWAKEN_MAT", 50), paid = wear("aura_flower_crown") },
			{
				free = wear("skin_jade_empress_cloud_garden"),
				paid = wear("skin_tidebreaker_petal", "trail_petal_wind"),
			},
		},
	},
	{
		id = "season_4",
		name = "Desert Comets",
		blurb = "Warm dunes, cold nights and more shooting stars than wishes.",
		tint = { 240, 170, 90 },
		startsAt = utc(2027, 7, 12),
		endsAt = utc(2027, 8, 9),
		focus = { "QUICK_WINS", "SUMMONS_PERFORMED" },
		focusText = "Quick-win and summon quests",
		tiers = {
			{ free = pay("UNIT_XP", 500), paid = wear("title_sand_in_my_shoes") },
			{ free = pay("GOLD", 1000), paid = wear("frame_comet_tail") },
			{ free = wear("frame_sandstone"), paid = wear("trail_sand_wave") },
			{ free = pay("GEAR_ORE", 60), paid = wear("skin_tidebreaker_mirage") },
			{ free = pay("AWAKEN_MAT", 25), paid = wear("pose_make_a_wish") },
			{ free = pay("UNIT_XP", 1000), paid = wear("title_wish_maker") },
			{ free = pay("GOLD", 2000), paid = wear("aura_warm_sand") },
			{ free = pay("GEAR_ORE", 100), paid = wear("skin_crimson_crow_comet") },
			{ free = pay("AWAKEN_MAT", 50), paid = wear("aura_shooting_stars") },
			{
				free = wear("skin_black_wolf_dune"),
				paid = wear("skin_jade_empress_comet", "trail_comet"),
			},
		},
	},
	{
		id = "season_5",
		name = "Thunder Peak",
		blurb = "A dojo on top of a mountain on top of a storm. Lessons start at dawn. Loudly.",
		tint = { 90, 120, 230 },
		startsAt = utc(2027, 8, 16),
		endsAt = utc(2027, 9, 13),
		focus = { "MAX_COMBO_REACHED", "BIG_COMBO_WINS" },
		focusText = "Combo quests",
		tiers = {
			{ free = pay("GOLD", 1000), paid = wear("title_rain_or_shine") },
			{ free = pay("UNIT_XP", 500), paid = wear("frame_thunder_drum") },
			{ free = wear("frame_dojo_rope"), paid = wear("trail_static") },
			{ free = pay("GEAR_ORE", 60), paid = wear("skin_black_wolf_thunderhead") },
			{ free = pay("AWAKEN_MAT", 25), paid = wear("pose_final_drumbeat") },
			{ free = pay("GOLD", 2000), paid = wear("title_master_of_naps") },
			{ free = pay("UNIT_XP", 1000), paid = wear("aura_rain_dance") },
			{ free = pay("GEAR_ORE", 100), paid = wear("skin_tidebreaker_squall") },
			{ free = pay("AWAKEN_MAT", 50), paid = wear("aura_thunderhead") },
			{
				free = wear("skin_lightning_avenger_storm_cloud"),
				paid = wear("skin_shrine_tyrant_thunder", "trail_thunderclap"),
			},
		},
	},
	{
		id = "season_6",
		name = "Maple Express",
		blurb = "An old train, a red forest and a window seat. Next stop: soup.",
		tint = { 235, 115, 60 },
		startsAt = utc(2027, 9, 20),
		endsAt = utc(2027, 10, 18),
		focus = { "STORY_CLEARED", "REPEAT_WINS", "WAVES_CLEARED" },
		focusText = "Story, wave and replay quests",
		tiers = {
			{ free = pay("UNIT_XP", 500), paid = wear("title_ticket_please") },
			{ free = pay("GOLD", 1000), paid = wear("frame_train_window") },
			{ free = wear("frame_maple_crown"), paid = wear("trail_leaf_pile") },
			{ free = pay("GEAR_ORE", 60), paid = wear("skin_crimson_crow_maple") },
			{ free = pay("AWAKEN_MAT", 25), paid = wear("pose_leaf_shower") },
			{ free = pay("UNIT_XP", 1000), paid = wear("title_leaf_jumper") },
			{ free = pay("GOLD", 2000), paid = wear("aura_station_steam") },
			{ free = pay("GEAR_ORE", 100), paid = wear("skin_tidebreaker_express") },
			{ free = pay("AWAKEN_MAT", 50), paid = wear("aura_falling_leaves") },
			{
				free = wear("skin_orange_fox_ninja_maple"),
				paid = wear("skin_black_wolf_conductor", "trail_night_rails"),
			},
		},
	},
	{
		id = "season_7",
		name = "Ghost Library",
		blurb = "The books float, the ghosts are polite, and everything is overdue.",
		tint = { 90, 190, 170 },
		startsAt = utc(2027, 10, 25),
		endsAt = utc(2027, 11, 22),
		focus = { "TEAM_TESTED", "FLAWLESS_WINS" },
		focusText = "Testing and no-knockout quests",
		tiers = {
			{ free = pay("GOLD", 1000), paid = wear("title_overdue") },
			{ free = pay("UNIT_XP", 500), paid = wear("frame_friendly_ghost") },
			{ free = wear("frame_old_book"), paid = wear("trail_ink_ribbon") },
			{ free = pay("GEAR_ORE", 60), paid = wear("skin_limitless_frost_bookworm") },
			{ free = pay("AWAKEN_MAT", 25), paid = wear("pose_story_time") },
			{ free = pay("GOLD", 2000), paid = wear("title_shush") },
			{ free = pay("UNIT_XP", 1000), paid = wear("aura_flying_pages") },
			{ free = pay("GEAR_ORE", 100), paid = wear("skin_jade_empress_ghost") },
			{ free = pay("AWAKEN_MAT", 50), paid = wear("aura_ghost_lights") },
			{
				free = wear("skin_shrine_tyrant_inkstain"),
				paid = wear("skin_crimson_crow_spectre", "trail_flying_pages"),
			},
		},
	},
	{
		id = "season_8",
		name = "Aurora Station",
		blurb = "A tiny weather station at the top of the world. The penguins took the bus.",
		tint = { 80, 200, 190 },
		startsAt = utc(2027, 11, 29),
		endsAt = utc(2027, 12, 27),
		focus = { "BATTLES_WON" },
		focusText = "Battle quests",
		tiers = {
			{ free = pay("UNIT_XP", 500), paid = wear("title_penguin_friend") },
			{ free = pay("GOLD", 1000), paid = wear("frame_northern_lights") },
			{ free = wear("frame_snow_globe"), paid = wear("trail_sled_tracks") },
			{ free = pay("GEAR_ORE", 60), paid = wear("skin_lightning_avenger_polar") },
			{ free = pay("AWAKEN_MAT", 25), paid = wear("pose_curtain_of_light") },
			{ free = pay("UNIT_XP", 1000), paid = wear("title_light_chaser") },
			{ free = pay("GOLD", 2000), paid = wear("aura_shaken_globe") },
			{ free = pay("GEAR_ORE", 100), paid = wear("skin_black_wolf_dawn") },
			{ free = pay("AWAKEN_MAT", 50), paid = wear("aura_northern_lights") },
			{
				free = wear("skin_tidebreaker_polar"),
				paid = wear("skin_jade_empress_aurora", "trail_aurora"),
			},
		},
	},
}

return table.freeze({
	list = list, -- in start order, never overlapping
	TIERS = 10,
	-- Season XP comes from quests only: about 100 on an ordinary day plus 150 a
	-- week, and a little more from the season's own kind of quest, so 10 tiers
	-- take about 17 days of play.
	TIER_XP = 200,
	FOCUS_XP = 10,
})
