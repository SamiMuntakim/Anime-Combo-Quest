--!strict
-- Daily, weekly and achievement quests, and the current main objective.
-- Progress lives in Counters; only claims are saved here.

local Calendar = require("../Calendar")
local CheckIn = require("./CheckIn")
local Counters = require("../Counters")
local Data = require("../../Data/Quests")
local Economy = require("../../Data/Economy")
local Ftue = require("./Ftue")
local GuildPoints = require("../GuildPoints")
local Ledger = require("../Ledger")
local LiveOps = require("../LiveOps")
local Seasons = require("../../Data/Seasons")
local Snapshot = require("../../Content/Snapshot")
local StageData = require("../../Data/Stages")
local Stages = require("./Stages")
local Tasks = require("../Tasks")
local Types = require("../Types")
local Upgrades = require("../Upgrades")

type Profile = Types.Profile
type Ctx = Types.Ctx
type TaskView = Tasks.TaskView

export type Track = {
	tasks: { TaskView }, -- 5
	track: TaskView, -- the bonus for any 3 of them
	resetsAt: number,
}

export type Objective = TaskView & { screen: string, params: { [string]: any }? } -- where the "Go" button leads

export type View = {
	gift: Objective?, -- today's check-in, before every other goal
	daily: Track,
	weekly: Track,
	achievements: { TaskView }, -- one row per achievement: its next unclaimed tier
	main: Objective,
}

local Quests = {}

-- Season XP means nothing without a season, so it isn't shown. A season pays more
-- for quests that count what it is about.
local function visible(reward: Types.Reward, ctx: Ctx, counter: Counters.CounterId?): Types.Reward
	local season = LiveOps.season(ctx.now, ctx.flags)
	local focus = season ~= nil and counter ~= nil and table.find(season.focus, counter) ~= nil
	if not reward.seasonXp or (season and not focus) then
		return reward
	end
	local copy = table.clone(reward)
	copy.seasonXp = if focus then reward.seasonXp + Seasons.FOCUS_XP else nil
	return copy
end

local function taskView(def: Data.TaskDef, bucket: Types.Bucket, ctx: Ctx): TaskView
	local progress = bucket.values[def.counter] or 0
	return Tasks.view(
		bucket,
		def.id,
		def.text,
		progress,
		def.target,
		visible(def.reward, ctx, def.counter),
		def.counter
	)
end

-- The ordinary quest in place of one about a mode that is closed or switched off.
-- Finished on the day the mode opens, it stays put too.
local function beforeMode(
	p: Profile,
	bucket: Types.Bucket,
	mode: Data.ModeRule,
	new: Counters.CounterId,
	ctx: Ctx
): TaskView?
	local plain = taskView(Data.tasks[mode.instead], bucket, ctx)
	if not Ftue.unlocked(p, mode.feature) or not ctx.flags[mode.flag] or plain.claimed then
		return plain
	end
	return if plain.ready and Counters.get(p, "life", new) == 0 then plain else nil
end

-- Players without Infinite Waves get a story quest in place of a wave quest.
-- On the day waves open, a story quest they already finished stays put.
local function pick(p: Profile, bucket: Types.Bucket, id: string, ctx: Ctx): TaskView
	local def = Data.tasks[id]
	if def.beforeWaves then
		local story = taskView(Data.tasks[def.beforeWaves], bucket, ctx)
		local newToWaves = Counters.get(p, "life", "WAVES_CLEARED") == 0
		if not Ftue.unlocked(p, "WAVES") or story.claimed or (story.ready and newToWaves) then
			return story
		end
	end
	local plain = if def.mode then beforeMode(p, bucket, def.mode, def.counter, ctx) else nil
	return plain or taskView(def, bucket, ctx)
end

local function track(
	p: Profile,
	ctx: Ctx,
	bucket: Types.Bucket,
	set: { string },
	bonus: { id: string, text: string, reward: Types.Reward },
	resetsAt: number
): Track
	local tasks, finished = {}, 0
	for _, id in set do
		local view = pick(p, bucket, id, ctx)
		table.insert(tasks, view)
		if view.ready or view.claimed then
			finished += 1
		end
	end
	return {
		tasks = tasks,
		track = Tasks.view(bucket, bonus.id, bonus.text, finished, Data.TRACK_TARGET, visible(bonus.reward, ctx)),
		resetsAt = resetsAt,
	}
end

local function dailyTrack(p: Profile, ctx: Ctx, buckets: Tasks.Buckets): Track
	local set = Data.DAILY_SETS[Calendar.day(ctx.now) % #Data.DAILY_SETS + 1]
	return track(p, ctx, buckets.day, set, Data.DAILY_TRACK, Calendar.nextDay(ctx.now))
end

local function weeklyTrack(p: Profile, ctx: Ctx, buckets: Tasks.Buckets): Track
	local set = Data.WEEKLY_SETS[Calendar.week(ctx.now) % #Data.WEEKLY_SETS + 1]
	return track(p, ctx, buckets.week, set, Data.WEEKLY_TRACK, Calendar.nextWeek(ctx.now))
end

-- Every tier of every achievement that is open to this player.
local function achievementTiers(p: Profile, ctx: Ctx, life: Types.Bucket): { { TaskView } }
	local out = {}
	for _, def in Data.achievements do
		-- Some features have a switch of the same name.
		if def.feature and (not Ftue.unlocked(p, def.feature) or ctx.flags[def.feature] == false) then
			continue
		end
		local tiers = {}
		for _, tier in def.tiers do
			local progress = life.values[def.counter] or 0
			table.insert(
				tiers,
				Tasks.view(
					life,
					`{def.id}_{tier.target}`,
					string.format(def.text, tier.target),
					progress,
					tier.target,
					tier.reward,
					def.counter
				)
			)
		end
		table.insert(out, tiers)
	end
	return out
end

local function addClaims(out: { Tasks.Claim }, bucket: Types.Bucket, views: { TaskView })
	for _, view in views do
		table.insert(out, { bucket = bucket, view = view })
	end
end

local function addTrack(out: { Tasks.Claim }, bucket: Types.Bucket, of: Track)
	addClaims(out, bucket, of.tasks)
	addClaims(out, bucket, { of.track })
end

-- Everything that could be claimed, finished or not.
local function claims(p: Profile, ctx: Ctx): { Tasks.Claim }
	local buckets = Tasks.buckets(p, ctx)
	local out = {}
	addTrack(out, buckets.day, dailyTrack(p, ctx, buckets))
	addTrack(out, buckets.week, weeklyTrack(p, ctx, buckets))
	for _, tiers in achievementTiers(p, ctx, buckets.life) do
		addClaims(out, buckets.life, tiers)
	end
	return out
end

-- Mails finished quests of a past day or week that were never collected. Must
-- run before the counters roll over, and before the season does: season XP goes
-- straight to the season it was earned in.
function Quests.settle(p: Profile, ctx: Ctx)
	if not Ftue.unlocked(p, "QUESTS") then
		return
	end
	local buckets = p.counters
	local waiting: { Tasks.Claim } = {}
	local function past(endsAt: number): Ctx
		local copy = table.clone(ctx)
		copy.now = endsAt - 1
		return copy
	end
	local day = tonumber(string.match(buckets.day.key, "^d(%d+)$"))
	if day and day < Calendar.day(ctx.now) then
		addTrack(waiting, buckets.day, dailyTrack(p, past((day + 1) * Calendar.DAY), buckets))
	end
	local week = tonumber(string.match(buckets.week.key, "^w(%d+)$"))
	if week and week < Calendar.week(ctx.now) then
		addTrack(waiting, buckets.week, weeklyTrack(p, past(Calendar.weekStart(week + 1)), buckets))
	end
	local rewards = {}
	for _, claim in waiting do
		if claim.view.ready then
			claim.bucket.claimed[claim.view.id] = true
			local reward = table.clone(claim.view.reward)
			if p.season.id ~= "" then
				p.season.xp += reward.seasonXp or 0
			end
			reward.seasonXp = nil
			table.insert(rewards, reward)
		end
	end
	if #rewards > 0 then
		Tasks.mail(
			p,
			ctx,
			"Your quest rewards",
			"You finished these quests but had not collected them yet.",
			rewards,
			"quests"
		)
	end
end

local function objective(id: string, text: string, screen: string, progress: number?, target: number?): Objective
	return {
		id = id,
		text = text,
		screen = screen,
		progress = progress or 0,
		target = target or 1,
		claimed = false,
		ready = false,
		reward = {},
	}
end

local TRAIN_LEVELS = 3 -- fewer aren't worth a trip to Training

-- For a team that is weaker than the next stage asks for and could be stronger right
-- now. Fighting levels units too, so how often they were leveled says nothing here.
local function trainGoal(p: Profile): Objective?
	local stageId = Stages.nextStory(p)
	if not stageId or not Ftue.unlocked(p, "LEVELING") then
		return nil
	end
	local stage = StageData.get(stageId) :: StageData.StageDef
	local slots = p.teams.presets[p.teams.active].slots
	if Snapshot.teamPower(p, slots) >= stage.power then
		return nil
	end
	for _, unitId in slots do
		if Upgrades.affordableLevels(p, unitId) >= TRAIN_LEVELS then
			return objective("train", `Level up your team for Stage {stage.chapter}-{stage.index}`, "Units")
		end
	end
	return nil
end

local function hasTeamGap(p: Profile): boolean
	local team = p.teams.presets[p.teams.active]
	local filled, owned = 0, 0
	for _, unitId in team.slots do
		if unitId ~= "" then
			filled += 1
		end
	end
	for _ in p.roster do
		owned += 1
	end
	return filled < math.min(owned, #team.slots)
end

-- After the story its Hard Mode is next, stage by stage; nil once that is done too.
local function hardGoal(p: Profile, ctx: Ctx): Objective?
	if not ctx.flags.HARD_MODE then
		return nil
	end
	for _, chapter in StageData.hard do
		local stageId = Stages.nextIn(p, chapter)
		if stageId then
			local stage = StageData.get(stageId) :: StageData.StageDef
			local goal = objective(stageId, `Clear Hard {stage.chapter}-{stage.index}: {stage.name}`, "Stages")
			goal.params = { stageId = stageId }
			return goal
		end
	end
	return nil
end

-- The one next step. First match wins, and every step checks that the screen it
-- points at is open.
local function mainObjective(p: Profile, ctx: Ctx, daily: Track): Objective
	local life = function(id: Counters.CounterId): number
		return Counters.get(p, "life", id)
	end
	if p.ftue.step == "PROLOGUE" then
		return objective("prologue", "Win your first battle", "Stages")
	end
	if life("SUMMONS_PERFORMED") == 0 and Ledger.has(p, "FREE_GEMS", Economy.PULL_COST) then
		return objective("first_summon", "Summon a new teammate", "Summon")
	end
	if hasTeamGap(p) then
		return objective("fill_team", "Fill the empty spot in your team", "Team")
	end
	if
		Ftue.unlocked(p, "LEVELING")
		and life("UNITS_LEVELED") == 0
		and Ledger.has(p, "UNIT_XP", Economy.LEVEL_XP_BASE + Economy.LEVEL_XP_STEP)
		and Ledger.has(p, "GOLD", Economy.LEVEL_GOLD_BASE + Economy.LEVEL_GOLD_STEP)
	then
		return objective("first_level", "Level up a unit", "Units")
	end
	local train = trainGoal(p)
	if train then
		return train
	end
	if Ftue.unlocked(p, "QUESTS") and daily.track.ready then
		return objective("daily_track", "Collect your daily quest reward", "Quests")
	end
	local first = Economy.AWAKEN[1]
	if
		Ftue.unlocked(p, "AWAKEN")
		and life("UNITS_AWAKENED") == 0
		and Ledger.has(p, "AWAKEN_MAT", first.shards)
		and Ledger.has(p, "GOLD", first.gold)
	then
		return objective("first_awaken", "Awaken a unit", "Units")
	end
	local nextStory = Stages.nextStory(p)
	if nextStory then
		local stage = StageData.get(nextStory) :: StageData.StageDef
		return objective(nextStory, `Clear Stage {stage.chapter}-{stage.index}: {stage.name}`, "Stages")
	end
	local hard = hardGoal(p, ctx)
	if hard then
		return hard
	end
	local best = p.waves.best
	local goal = (best // 10 + 1) * 10
	return objective(`wave_{goal}`, `Reach wave {goal}`, "Stages", best, goal)
end

-- Only from the first real win on: nobody is sent to a calendar before that.
local function giftGoal(p: Profile, ctx: Ctx): Objective?
	if not Ftue.unlocked(p, "CHECK_IN") or Stages.stars(p, StageData.chapters[1].stages[1]) == 0 then
		return nil
	end
	local function hero(rarity: string): string
		return `free {string.sub(rarity, 1, 1)}{string.lower(string.sub(rarity, 2))} hero`
	end
	local view = CheckIn.view(p, ctx)
	if view.canClaim then
		for _, day in view.calendar do
			if day.next and day.choice then
				return objective("check_in", `Today's gift: a {hero(day.choice.rarity)}!`, "CheckIn")
			end
		end
		return objective("check_in", "Open today's free gift!", "CheckIn")
	end
	local waiting = view.pending[1]
	return if waiting then objective("pick_hero", `Pick your {hero(waiting.rarity)}!`, "CheckIn") else nil
end

-- Everything the quest screen and the objective pill draw. Pure.
function Quests.view(p: Profile, ctx: Ctx): View
	local buckets = Tasks.buckets(p, ctx)
	local daily = dailyTrack(p, ctx, buckets)
	local rows = {}
	for _, tiers in achievementTiers(p, ctx, buckets.life) do
		local row = tiers[#tiers]
		for _, tier in tiers do
			if not tier.claimed then
				row = tier
				break
			end
		end
		table.insert(rows, row)
	end
	return {
		gift = giftGoal(p, ctx),
		daily = daily,
		weekly = weeklyTrack(p, ctx, buckets),
		achievements = rows,
		main = mainObjective(p, ctx, daily),
	}
end

export type NextLook = { cosmeticId: string, task: TaskView }

-- The achievement cosmetic this player is closest to, or nil once they have
-- them all. Pure.
function Quests.nextLook(p: Profile, ctx: Ctx): NextLook?
	local best: NextLook? = nil
	local bestShare = -1
	for _, tiers in achievementTiers(p, ctx, Tasks.buckets(p, ctx).life) do
		for _, tier in tiers do
			local cosmetics = tier.reward.cosmetics
			local share = tier.progress / tier.target
			if cosmetics and not tier.claimed and share > bestShare then
				local look: NextLook = { cosmeticId = cosmetics[1], task = tier }
				best, bestShare = look, share
			end
		end
	end
	return best
end

-- Collected dailies give points to the player's guild.
local function paid(p: Profile, ctx: Ctx, result: Types.Result): Types.Result
	if result.ok then
		for _, id in result.data.claimed do
			if id == Data.DAILY_TRACK.id then
				GuildPoints.earn(p, ctx, "TRACK")
			elseif string.sub(id, 1, 2) == "d_" then
				GuildPoints.earn(p, ctx, "QUEST")
			end
		end
	end
	return result
end

Quests.actions = {
	claim = {
		args = { questId = "string" },
		run = function(p: Profile, ctx: Ctx, args: any): Types.Result
			return paid(p, ctx, Tasks.claimOne(p, ctx, claims(p, ctx), args.questId, "quest"))
		end,
	},
	claimAll = {
		args = {},
		run = function(p: Profile, ctx: Ctx): Types.Result
			local ready = {}
			for _, claim in claims(p, ctx) do
				if claim.view.ready then
					table.insert(ready, claim)
				end
			end
			if #ready == 0 then
				return { ok = false, err = "NOTHING_TO_CLAIM" }
			end
			return paid(p, ctx, Tasks.claim(p, ctx, ready, "quest"))
		end,
	},
} :: { [string]: Types.Action }

return Quests
