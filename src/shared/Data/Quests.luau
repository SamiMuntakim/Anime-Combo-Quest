--!strict
-- Quest content: daily and weekly sets, and achievements. Progress comes from
-- Meta/Counters. Season XP is ignored while no season runs.
--
-- Gems come from the two tracks: a few every day, most of them every week.
-- Awakening Shards come from the weekly quests and some achievements.

local Counters = require("../Meta/Counters")
local Economy = require("./Economy")
local Types = require("../Meta/Types")
local Units = require("./Units")

export type TaskDef = {
	id: string, -- never reuse one; claims are saved by it
	text: string,
	counter: Counters.CounterId,
	target: number,
	reward: Types.Reward,
	beforeWaves: string?, -- quest shown instead until Infinite Waves opens
	mode: ModeRule?,
}

-- For a quest about one mode: `instead` is shown until its feature (Domains/Ftue) opens,
-- and on servers where its flag is off.
export type ModeRule = { feature: string, flag: string, instead: string }

export type Tier = { target: number, reward: Types.Reward }
export type AchievementDef = {
	id: string, -- a tier is saved as "<id>_<target>"
	text: string, -- %d is the tier's target
	counter: Counters.CounterId,
	feature: string?, -- hidden until this feature opens (Domains/Ftue)
	tiers: { Tier }, -- targets going up
}

-- 3 quests + the track = 100 season XP on an ordinary day.
local DAILY_XP, DAILY_TRACK_XP = 20, 40
-- 3 quests + the track = 150 a week.
local WEEKLY_XP, WEEKLY_TRACK_XP = 30, 60

local tasks: { [string]: TaskDef } = {}

local function task(def: TaskDef)
	assert(tasks[def.id] == nil, `duplicate quest id {def.id}`)
	tasks[def.id] = def
end

local function daily(id: string, text: string, counter: Counters.CounterId, target: number, extra: any?)
	local reward: Types.Reward = { resources = { GOLD = 150, UNIT_XP = 80 }, seasonXp = DAILY_XP }
	task({
		id = id,
		text = text,
		counter = counter,
		target = target,
		reward = reward,
		beforeWaves = if extra then extra.beforeWaves else nil,
	})
end

local function weekly(id: string, text: string, counter: Counters.CounterId, target: number, extra: any?)
	local reward: Types.Reward =
		{ resources = { GOLD = 400, UNIT_XP = 200, GEAR_ORE = 40, AWAKEN_MAT = 10 }, seasonXp = WEEKLY_XP }
	task({
		id = id,
		text = text,
		counter = counter,
		target = target,
		reward = reward,
		beforeWaves = if extra then extra.beforeWaves else nil,
	})
end

daily("d_win_3", "Win 3 battles", "BATTLES_WON", 3)
daily("d_win_5", "Win 5 battles", "BATTLES_WON", 5)
daily("d_chase_10", "Trigger 10 chases", "CHASES_TRIGGERED", 10)
daily("d_chase_20", "Trigger 20 chases", "CHASES_TRIGGERED", 20)
daily("d_combo_10", "Land a 10-hit combo", "MAX_COMBO_REACHED", 10)
daily("d_upgrade_1", "Upgrade a unit or gear once", "UPGRADES_DONE", 1)
daily("d_level_2", "Level up units 2 times", "UNITS_LEVELED", 2)
daily("d_test_1", "Test your team on the dummy", "TEAM_TESTED", 1)
daily("d_summon_1", "Summon once", "SUMMONS_PERFORMED", 1)
daily("d_gold_500", "Spend 500 gold", "GOLD_SPENT", 500)
daily("d_waves_3", "Clear 3 waves", "WAVES_CLEARED", 3, { beforeWaves = "d_story_2" })
daily("d_waves_5", "Clear 5 waves", "WAVES_CLEARED", 5, { beforeWaves = "d_story_3" })
daily("d_flawless_2", "Win 2 battles without losing a teammate", "FLAWLESS_WINS", 2)
daily("d_quick_2", "Win 2 battles within 5 rounds", "QUICK_WINS", 2)
daily("d_big_2", "Win 2 battles with a 10-hit combo", "BIG_COMBO_WINS", 2)
daily("d_boss_1", "Beat a stage with a boss", "BOSS_WINS", 1)
daily("d_repeat_3", "Win 3 battles you have won before", "REPEAT_WINS", 3)
-- In no set any more: a quest shouldn't ask to take the team's chain apart.
daily("d_no_chain_1", "Win a battle without a single chase", "NON_CHAIN_WINS", 1)
daily("d_story_2", "Win 2 story battles", "STORY_CLEARED", 2)
daily("d_story_3", "Win 3 story battles", "STORY_CLEARED", 3)

-- One win each, which a day's tickets allow from the day the mode opens.
local function modeDaily(id: string, text: string, counter: Counters.CounterId, mode: ModeRule)
	daily(id, text, counter, 1)
	tasks[id].mode = mode
end
modeDaily("d_trial_1", "Win a Combo Trial", "TRIAL_WINS", {
	feature = "TRIALS",
	flag = "COMBO_TRIALS",
	instead = "d_test_1",
})
modeDaily("d_arena_1", "Win an Arena battle", "ARENA_WON", {
	feature = "ARENA",
	flag = "ARENA",
	instead = "d_combo_10",
})
modeDaily("d_raid_1", "Beat a raid boss", "RAIDS_WON", {
	feature = "RAIDS",
	flag = "RAIDS",
	instead = "d_test_1",
})

weekly("w_win_20", "Win 20 battles", "BATTLES_WON", 20)
weekly("w_win_30", "Win 30 battles", "BATTLES_WON", 30)
weekly("w_chase_60", "Trigger 60 chases", "CHASES_TRIGGERED", 60)
weekly("w_combo_12", "Land a 12-hit combo", "MAX_COMBO_REACHED", 12)
weekly("w_upgrade_10", "Upgrade units or gear 10 times", "UPGRADES_DONE", 10)
weekly("w_level_10", "Level up units 10 times", "UNITS_LEVELED", 10)
weekly("w_test_3", "Test your team 3 times", "TEAM_TESTED", 3)
weekly("w_summon_5", "Summon 5 times", "SUMMONS_PERFORMED", 5)
weekly("w_gold_4000", "Spend 4,000 gold", "GOLD_SPENT", 4000)
weekly("w_waves_15", "Clear 15 waves", "WAVES_CLEARED", 15, { beforeWaves = "w_story_8" })
weekly("w_waves_25", "Clear 25 waves", "WAVES_CLEARED", 25, { beforeWaves = "w_story_10" })
weekly("w_flawless_12", "Win 12 battles without losing a teammate", "FLAWLESS_WINS", 12)
weekly("w_quick_10", "Win 10 battles within 5 rounds", "QUICK_WINS", 10)
weekly("w_big_12", "Win 12 battles with a 10-hit combo", "BIG_COMBO_WINS", 12)
weekly("w_boss_6", "Beat a stage with a boss 6 times", "BOSS_WINS", 6)
weekly("w_repeat_12", "Win 12 battles you have won before", "REPEAT_WINS", 12)
weekly("w_days_4", "Check in on 4 days", "DAYS_PLAYED", 4)
weekly("w_story_8", "Win 8 story battles", "STORY_CLEARED", 8)
weekly("w_story_10", "Win 10 story battles", "STORY_CLEARED", 10)

local achievements: { AchievementDef } = {
	{
		id = "battles",
		text = "Win %d battles",
		counter = "BATTLES_WON",
		tiers = {
			{ target = 10, reward = { resources = { GOLD = 100, UNIT_XP = 50 } } },
			{ target = 50, reward = { resources = { GOLD = 500, UNIT_XP = 250 } } },
			{ target = 200, reward = { resources = { GOLD = 2500 }, cosmetics = { "title_seasoned_fighter" } } },
			{ target = 1000, reward = { resources = { GOLD = 5000 }, cosmetics = { "frame_thousand_wins" } } },
			{ target = 3000, reward = { resources = { GOLD = 10000, AWAKEN_MAT = 50 } } },
		},
	},
	{
		id = "combo",
		text = "Land a %d-hit combo",
		counter = "MAX_COMBO_REACHED",
		tiers = {
			{ target = 10, reward = { resources = { GOLD = 100, UNIT_XP = 50 } } },
			{ target = 15, reward = { resources = { AWAKEN_MAT = 10 } } },
			{ target = 20, reward = { resources = { AWAKEN_MAT = 20 }, cosmetics = { "title_chain_master" } } },
			{ target = 25, reward = { resources = { GOLD = 3000, AWAKEN_MAT = 30 } } },
		},
	},
	{
		id = "chases",
		text = "Trigger %d chases",
		counter = "CHASES_TRIGGERED",
		tiers = {
			{ target = 100, reward = { resources = { GOLD = 200, UNIT_XP = 100 } } },
			{ target = 500, reward = { resources = { GOLD = 1500, UNIT_XP = 750 } } },
			{ target = 2500, reward = { resources = { GOLD = 3000 }, cosmetics = { "trail_chase_sparks" } } },
			{ target = 10000, reward = { resources = { GOLD = 8000 }, cosmetics = { "trail_ten_thousand" } } },
		},
	},
	{
		id = "no_chain",
		text = "Win %d battles without a single chase",
		counter = "NON_CHAIN_WINS",
		tiers = {
			{ target = 1, reward = { resources = { GOLD = 100, UNIT_XP = 50 } } },
			{ target = 10, reward = { resources = { GOLD = 1000 }, cosmetics = { "title_solo_act" } } },
		},
	},
	{
		id = "units",
		text = "Own %d different units",
		counter = "UNITS_OWNED",
		tiers = {
			{ target = 5, reward = { resources = { GOLD = 100, UNIT_XP = 50 } } },
			{ target = 6, reward = { resources = { GOLD = 300, UNIT_XP = 150 } } },
			{ target = 9, reward = { resources = { GOLD = 1000, AWAKEN_MAT = 20 } } },
			{ target = 12, reward = { resources = { GOLD = 2000, AWAKEN_MAT = 40 } } },
			-- The rest wait for the units that aren't out yet, see below.
			{ target = 14, reward = { resources = { GOLD = 2500, AWAKEN_MAT = 40 } } },
			{ target = 18, reward = { resources = { GOLD = 3000, AWAKEN_MAT = 50 } } },
			{ target = 22, reward = { resources = { GOLD = 3500, AWAKEN_MAT = 50 } } },
			{ target = 26, reward = { resources = { GOLD = 4000, AWAKEN_MAT = 60 } } },
		},
	},
	{
		id = "levels",
		text = "Level up units %d times",
		counter = "UNITS_LEVELED",
		feature = "LEVELING",
		tiers = {
			{ target = 10, reward = { resources = { UNIT_XP = 50 } } },
			{ target = 50, reward = { resources = { UNIT_XP = 500 } } },
			{ target = 116, reward = { resources = { UNIT_XP = 2000 }, cosmetics = { "title_head_coach" } } },
			{ target = 250, reward = { resources = { GOLD = 5000, UNIT_XP = 3000 } } },
			{ target = 500, reward = { resources = { GOLD = 10000, UNIT_XP = 5000 } } },
		},
	},
	{
		id = "stars",
		text = "Earn %d stars in Story",
		counter = "STARS_EARNED",
		tiers = {
			{ target = 10, reward = { resources = { GOLD = 100, GEAR_ORE = 20 } } },
			{ target = 20, reward = { resources = { GOLD = 200, GEAR_ORE = 40 } } },
			{ target = 30, reward = { resources = { GOLD = 1500 }, cosmetics = { "frame_starlight" } } },
			{ target = 60, reward = { resources = { GOLD = 2000, AWAKEN_MAT = 30 } } },
			{ target = 100, reward = { resources = { GOLD = 3000, AWAKEN_MAT = 50 } } },
			{ target = 150, reward = { resources = { GOLD = 4000, AWAKEN_MAT = 50 } } },
			{ target = 200, reward = { resources = { GOLD = 5000 }, cosmetics = { "title_constellation" } } },
			{ target = 250, reward = { resources = { GOLD = 5000, AWAKEN_MAT = 60 } } },
			{ target = 300, reward = { resources = { GOLD = 6000 }, cosmetics = { "frame_constellation" } } },
			{ target = 400, reward = { resources = { GOLD = 8000, AWAKEN_MAT = 80 } } },
			{ target = 450, reward = { resources = { GOLD = 8000 }, cosmetics = { "aura_star_map" } } },
			{ target = 520, reward = { resources = { GOLD = 10000, AWAKEN_MAT = 100 } } },
			{ target = 600, reward = { resources = { GOLD = 20000 }, cosmetics = { "skin_yellow_flash_starborn" } } },
		},
	},
	{
		id = "story",
		text = "Win %d story battles",
		counter = "STORY_CLEARED",
		tiers = {
			{ target = 25, reward = { resources = { GOLD = 500, UNIT_XP = 250 } } },
			{ target = 100, reward = { resources = { GOLD = 2000, UNIT_XP = 1000 } } },
			{ target = 300, reward = { resources = { GOLD = 5000 }, cosmetics = { "title_storybook_hero" } } },
			{ target = 1000, reward = { resources = { GOLD = 10000, AWAKEN_MAT = 80 } } },
		},
	},
	{
		id = "bosses",
		text = "Beat a stage with a boss %d times",
		counter = "BOSS_WINS",
		tiers = {
			{ target = 5, reward = { resources = { GOLD = 300 } } },
			{ target = 25, reward = { resources = { GOLD = 1000, GEAR_ORE = 60 } } },
			{ target = 100, reward = { resources = { GOLD = 3000 }, cosmetics = { "title_boss_tamer" } } },
			{ target = 300, reward = { resources = { GOLD = 8000 }, cosmetics = { "frame_boss_mask" } } },
		},
	},
	{
		id = "flawless",
		text = "Win %d battles without losing a teammate",
		counter = "FLAWLESS_WINS",
		tiers = {
			{ target = 20, reward = { resources = { GOLD = 400, UNIT_XP = 200 } } },
			{ target = 100, reward = { resources = { GOLD = 2000, UNIT_XP = 1000 } } },
			{ target = 400, reward = { resources = { GOLD = 5000 }, cosmetics = { "title_not_a_scratch" } } },
		},
	},
	{
		id = "quick",
		text = "Win %d battles within 5 rounds",
		counter = "QUICK_WINS",
		tiers = {
			{ target = 20, reward = { resources = { GOLD = 400, UNIT_XP = 200 } } },
			{ target = 100, reward = { resources = { GOLD = 2000, UNIT_XP = 1000 } } },
			{ target = 400, reward = { resources = { GOLD = 5000 }, cosmetics = { "title_already_done" } } },
		},
	},
	{
		id = "arena",
		text = "Win %d Arena battles",
		counter = "ARENA_WON",
		feature = "ARENA",
		tiers = {
			{ target = 5, reward = { resources = { GOLD = 300 } } },
			{ target = 25, reward = { resources = { GOLD = 1000, AWAKEN_MAT = 10 } } },
			{ target = 100, reward = { resources = { GOLD = 3000 }, cosmetics = { "title_arena_legend" } } },
			{ target = 300, reward = { resources = { GOLD = 8000 }, cosmetics = { "frame_laurel" } } },
		},
	},
	{
		id = "gear",
		text = "Upgrade gear %d times",
		counter = "GEAR_UPGRADED",
		feature = "GEAR_UPGRADE",
		tiers = {
			{ target = 5, reward = { resources = { GEAR_ORE = 50 } } },
			{ target = 20, reward = { resources = { GEAR_ORE = 100 } } },
			{ target = 40, reward = { resources = { GEAR_ORE = 150 }, cosmetics = { "title_forge_friend" } } },
			{ target = 100, reward = { resources = { GOLD = 5000, GEAR_ORE = 250 } } },
			{ target = 200, reward = { resources = { GOLD = 10000, GEAR_ORE = 400 } } },
		},
	},
	{
		id = "awaken",
		text = "Awaken units %d times",
		counter = "UNITS_AWAKENED",
		feature = "AWAKEN",
		tiers = {
			{ target = 1, reward = { resources = { GOLD = 200 } } },
			{ target = 4, reward = { resources = { GOLD = 500, AWAKEN_MAT = 20 } } },
			{ target = 12, reward = { resources = { GOLD = 3000, AWAKEN_MAT = 50 } } },
			{ target = 20, reward = { resources = { GOLD = 5000, AWAKEN_MAT = 80 } } },
			{ target = 40, reward = { resources = { GOLD = 10000, AWAKEN_MAT = 120 } } },
		},
	},
	{
		id = "best_wave",
		text = "Reach wave %d",
		counter = "BEST_WAVE",
		feature = "WAVES",
		tiers = {
			{ target = 10, reward = { resources = { GOLD = 200, GEAR_ORE = 30 } } },
			{ target = 25, reward = { resources = { GOLD = 500, GEAR_ORE = 60 } } },
			{ target = 50, reward = { resources = { AWAKEN_MAT = 40 }, cosmetics = { "aura_deep_tide" } } },
			{ target = 75, reward = { resources = { GOLD = 5000, AWAKEN_MAT = 50 } } },
			{ target = 100, reward = { resources = { GOLD = 10000 }, cosmetics = { "title_surfs_up" } } },
		},
	},
	{
		id = "days",
		text = "Check in on %d days",
		counter = "DAYS_PLAYED",
		tiers = {
			{ target = 7, reward = { resources = { GOLD = 1000, UNIT_XP = 500 } } },
			{ target = 30, reward = { resources = { GOLD = 2500, UNIT_XP = 1250 } } },
			{ target = 100, reward = { resources = { AWAKEN_MAT = 50 }, cosmetics = { "title_old_friend" } } },
			{ target = 200, reward = { resources = { GOLD = 10000, AWAKEN_MAT = 80 } } },
			{ target = 365, reward = { resources = { GOLD = 20000 }, cosmetics = { "trail_star_steps" } } },
		},
	},
	{
		id = "pets",
		text = "Find %d different pets",
		counter = "PETS_FOUND",
		feature = "PETS",
		tiers = {
			{ target = 3, reward = { resources = { GOLD = 500 } } },
			{ target = 6, reward = { resources = { GOLD = 1000 }, pets = { "lantern_moth" } } },
			{ target = 9, reward = { resources = { GOLD = 3000 }, pets = { "star_whale" } } },
		},
	},
	{
		id = "raids",
		text = "Beat %d raid bosses",
		counter = "RAIDS_WON",
		feature = "RAIDS",
		tiers = {
			{ target = 3, reward = { resources = { GOLD = 500 } } },
			{ target = 10, reward = { resources = { GOLD = 1000, GEAR_ORE = 60 } } },
			{ target = 30, reward = { resources = { GOLD = 3000, AWAKEN_MAT = 40 } } },
			{ target = 100, reward = { resources = { GOLD = 8000 }, cosmetics = { "pose_raid_party" } } },
		},
	},
	{
		id = "raids_together",
		text = "Beat %d raid bosses with other players",
		counter = "RAIDS_TOGETHER",
		feature = "RAIDS",
		tiers = {
			{ target = 2, reward = { resources = { GOLD = 500 } } },
			{ target = 5, reward = { resources = { GOLD = 1000, AWAKEN_MAT = 10 } } },
			{ target = 20, reward = { resources = { GOLD = 2000 }, cosmetics = { "title_raid_captain" } } },
		},
	},
	{
		id = "hero_stories",
		text = "Finish %d Hero Stories",
		counter = "HERO_STORIES",
		feature = "HERO_STORIES",
		tiers = {
			{ target = 1, reward = { resources = { GOLD = 300, UNIT_XP = 150 } } },
			{ target = 4, reward = { resources = { GOLD = 1000, AWAKEN_MAT = 10 } } },
			{ target = 8, reward = { resources = { GOLD = 2000, AWAKEN_MAT = 20 } } },
			{ target = 14, reward = { resources = { GOLD = 4000, AWAKEN_MAT = 40 } } },
		},
	},
}

-- Nobody is asked for more units than there are. A tier shows up by itself once enough
-- of the upcoming ones are out.
for _, def in achievements do
	while def.counter == "UNITS_OWNED" and def.tiers[#def.tiers].target > #Units.roster do
		table.remove(def.tiers)
	end
end

return table.freeze({
	tasks = tasks, -- by id
	achievements = achievements,

	-- Which 5 quests are up: one set per day / week, in turn, the same for
	-- everyone. Ten days and six weeks before a set comes back. No set asks for the same thing twice.
	DAILY_SETS = {
		{ "d_win_3", "d_chase_10", "d_upgrade_1", "d_test_1", "d_waves_3" },
		{ "d_win_3", "d_combo_10", "d_summon_1", "d_gold_500", "d_waves_3" },
		{ "d_win_5", "d_chase_20", "d_level_2", "d_trial_1", "d_waves_5" },
		{ "d_win_3", "d_combo_10", "d_upgrade_1", "d_gold_500", "d_waves_3" },
		{ "d_win_3", "d_chase_10", "d_summon_1", "d_test_1", "d_waves_5" },
		{ "d_win_3", "d_flawless_2", "d_level_2", "d_gold_500", "d_waves_3" },
		{ "d_win_5", "d_quick_2", "d_arena_1", "d_summon_1", "d_waves_5" },
		{ "d_win_3", "d_big_2", "d_upgrade_1", "d_repeat_3", "d_waves_3" },
		{ "d_win_3", "d_boss_1", "d_chase_20", "d_quick_2", "d_story_3" },
		{ "d_win_5", "d_combo_10", "d_flawless_2", "d_raid_1", "d_waves_5" },
	},
	WEEKLY_SETS = {
		{ "w_win_20", "w_chase_60", "w_combo_12", "w_upgrade_10", "w_waves_15" },
		{ "w_win_20", "w_chase_60", "w_summon_5", "w_gold_4000", "w_waves_25" },
		{ "w_win_30", "w_combo_12", "w_level_10", "w_test_3", "w_waves_15" },
		{ "w_win_20", "w_flawless_12", "w_boss_6", "w_gold_4000", "w_waves_15" },
		{ "w_win_30", "w_big_12", "w_quick_10", "w_days_4", "w_waves_25" },
		{ "w_win_20", "w_repeat_12", "w_chase_60", "w_upgrade_10", "w_story_10" },
	},

	TRACK_TARGET = 3, -- any 3 of the 5 finish the track
	DAILY_TRACK = {
		id = "daily_track",
		text = "Finish any 3 daily quests",
		reward = {
			resources = { FREE_GEMS = Economy.DAILY_TRACK_GEMS, GOLD = 600, UNIT_XP = 350 },
			seasonXp = DAILY_TRACK_XP,
		} :: Types.Reward,
	},
	WEEKLY_TRACK = {
		id = "weekly_track",
		text = "Finish any 3 weekly quests",
		reward = {
			resources = { FREE_GEMS = Economy.WEEKLY_TRACK_GEMS, AWAKEN_MAT = 40 },
			seasonXp = WEEKLY_TRACK_XP,
		} :: Types.Reward,
	},
})
