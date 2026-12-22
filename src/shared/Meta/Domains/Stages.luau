--!strict
-- Story, Infinite Waves and event stages: starting and settling battles, star
-- chests.
-- `begin` and `settle` are for the server only. What it settles comes from its
-- own replay of the battle (Meta/Replay), never from the client.

local Boosts = require("../Boosts")
local Counters = require("../Counters")
local Economy = require("../../Data/Economy")
local Events = require("./Events")
local Ledger = require("../Ledger")
local Snapshot = require("../../Content/Snapshot")
local StageData = require("../../Data/Stages")
local Tasks = require("../Tasks")
local Teams = require("./Teams")
local Types = require("../Types")

type Profile = Types.Profile
type Ctx = Types.Ctx
type Result = Types.Result
type StageDef = StageData.StageDef

local Stages = {}

---------------------------------------------------------------------------
-- What is open
---------------------------------------------------------------------------

-- The last wave won in the current run; 0 when there is no run. A loss ends it.
-- Leaving a battle doesn't: a crash or a lost connection looks the same.
local function runWave(p: Profile): number
	return p.waves.run
end

function Stages.stars(p: Profile, stageId: string): number
	return p.story.stars[stageId] or 0
end

function Stages.chapterStars(p: Profile, chapter: number): number
	local total = 0
	for _, stageId in StageData.chapters[chapter].stages do
		total += Stages.stars(p, stageId)
	end
	return total
end

-- Infinite Waves open once chapter 1 is beaten.
function Stages.wavesOpen(p: Profile): boolean
	local stages = StageData.chapters[1].stages
	return Stages.stars(p, stages[#stages]) > 0
end

-- Waves the player may start from: 1, each checkpoint + 1, and the next wave of
-- the current run. In order.
function Stages.waveStarts(p: Profile): { number }
	local starts = {}
	for wave = 1, p.waves.checkpoint + 1, Economy.WAVE_CHECKPOINT_EVERY do
		table.insert(starts, wave)
	end
	local nextWave = runWave(p) + 1
	if not table.find(starts, nextWave) then
		table.insert(starts, nextWave)
		table.sort(starts)
	end
	return starts
end

function Stages.unlocked(p: Profile, stage: StageDef): boolean
	if stage.kind == "STORY" then
		local stages = StageData.chapters[stage.chapter :: number].stages
		local index = stage.index :: number
		return index == 1 or Stages.stars(p, stages[index - 1]) > 0
	elseif stage.kind == "WAVE" then
		return Stages.wavesOpen(p) and table.find(Stages.waveStarts(p), stage.index :: number) ~= nil
	end
	return true
end

-- The first story stage still to beat; nil when all are done.
function Stages.nextStory(p: Profile): string?
	for _, chapter in StageData.chapters do
		for _, stageId in chapter.stages do
			if Stages.stars(p, stageId) == 0 then
				return stageId
			end
		end
	end
	return nil
end

---------------------------------------------------------------------------
-- Battles
---------------------------------------------------------------------------

-- Event stages come from whichever event is on; the rest from Data/Stages.
local function find(p: Profile, ctx: Ctx, stageId: string, settling: boolean?): (StageDef?, string)
	if string.match(stageId, "^event%-") then
		local stage, err = Events.findStage(p, ctx, stageId, settling)
		if not stage then
			return nil, err or "UNKNOWN_STAGE"
		end
		return {
			id = stage.id,
			kind = "EVENT",
			name = stage.name,
			text = "",
			tint = stage.tint,
			enemies = stage.enemies,
			power = stage.recommendedPower,
			reward = stage.reward,
			firstClear = stage.firstClear,
			boss = stage.boss,
			index = stage.index,
		},
			""
	end
	local stage = StageData.get(stageId)
	if not stage then
		return nil, "UNKNOWN_STAGE"
	end
	return stage, ""
end
Stages.find = find

local function begin(p: Profile, ctx: Ctx, args: any): Result
	local stage, err = find(p, ctx, args.stageId)
	if not stage then
		return { ok = false, err = err }
	elseif not Stages.unlocked(p, stage) then
		return { ok = false, err = "STAGE_LOCKED" }
	end
	local team = if stage.team
		then Snapshot.team(stage.team)
		else Snapshot.teamFromProfile(p, Teams.active(p, ctx.passes).slots)
	if #team == 0 then
		return { ok = false, err = "EMPTY_TEAM" }
	end
	return {
		ok = true,
		data = {
			stageId = stage.id,
			teamA = team,
			teamB = Snapshot.enemies(stage),
			seed = args.seed,
			options = {
				opener = "A",
				manual = { A = true },
				maxRounds = stage.maxRounds,
				secondSideShield = if stage.modifier then stage.modifier.shield else nil,
			},
		},
	}
end

-- Whether a battle met a stage's third-star goal. `result` is a Replay outcome.
function Stages.goalMet(goal: StageData.StarGoal, result: any): boolean
	if goal.kind == "COMBO" then
		return result.maxCombo >= goal.value
	elseif goal.kind == "CHASES" then
		return result.chases >= goal.value
	end
	return result.rounds <= goal.value
end

local SOURCE = { STORY = "story", WAVE = "waves", EVENT = "event" }

-- Pays every win, plus the first-clear bonus once. Boosts apply to the win's own
-- XP only.
local function pay(p: Profile, ctx: Ctx, stage: StageDef, first: boolean): any
	local reward = Tasks.merge({ stage.reward, if first then stage.firstClear :: Types.Reward else nil } :: any)
	local resources = reward.resources :: { [string]: number }
	local base = (stage.reward.resources :: { [string]: number }).UNIT_XP
	local total, bonus = Boosts.xp(p, ctx, base)
	resources.UNIT_XP += total - base
	return Ledger.grant(p, ctx, reward, SOURCE[stage.kind], { boost = { UNIT_XP = bonus } }), bonus
end

local function settle(p: Profile, ctx: Ctx, args: any): Result
	local stage, err = find(p, ctx, args.stageId, true)
	if not stage then
		return { ok = false, err = err }
	end
	local data: any = {
		stageId = stage.id,
		won = args.won,
		firstClear = false,
		xpBonus = 0,
	}
	if stage.kind == "PROLOGUE" then
		return { ok = true, data = data }
	elseif stage.kind == "DUMMY" then
		Counters.add(p, "TEAM_TESTED")
		return { ok = true, data = data }
	end

	Counters.add(p, "CHASES_TRIGGERED", args.chases)
	Counters.add(p, "MAX_COMBO_REACHED", args.maxCombo)
	if args.won then
		Counters.add(p, "BATTLES_WON")
		if args.chases == 0 then
			Counters.add(p, "NON_CHAIN_WINS")
		end
	end

	if stage.kind == "STORY" then
		local before = Stages.stars(p, stage.id)
		local met =
			{ args.won, args.won and args.alliesLost == 0, args.won and Stages.goalMet(stage.star :: any, args) }
		local stars = 0
		for _, ok in met do
			stars += if ok then 1 else 0
		end
		data.stars, data.starsMet = stars, met
		data.bestStars = math.max(before, stars)
		if stars > before then
			p.story.stars[stage.id] = stars
			Counters.add(p, "STARS_EARNED", stars - before)
		end
		data.firstClear = args.won and before == 0
		if args.won then
			Counters.add(p, "STORY_CLEARED")
		end
	elseif stage.kind == "EVENT" then
		local n = stage.index :: number
		if args.won then
			data.firstClear = not p.counters.event.claimed[stage.id]
			Events.markCleared(p, n)
		end
	else
		local n = stage.index :: number
		if args.won then
			data.firstClear = n > p.waves.best
			p.waves.best = math.max(p.waves.best, n)
			if n % Economy.WAVE_CHECKPOINT_EVERY == 0 then
				p.waves.checkpoint = math.max(p.waves.checkpoint, n)
			end
			Counters.add(p, "WAVES_CLEARED")
			Counters.add(p, "BEST_WAVE", n)
		end
		p.waves.run = if args.won then n else 0
		data.wave = n
		data.bestWave = p.waves.best
		data.checkpoint = p.waves.checkpoint
	end

	if args.won then
		local first = data.firstClear
		if stage.kind == "WAVE" and stage.firstClear then
			first = not p.waves.claimed[tostring(stage.index)]
			p.waves.claimed[tostring(stage.index)] = true
		end
		data.granted, data.xpBonus = pay(p, ctx, stage, first)
	end
	table.insert(ctx.log, {
		name = "battle_settled",
		fields = {
			stage = stage.id,
			won = args.won,
			rounds = args.rounds,
			maxCombo = args.maxCombo,
			firstClear = data.firstClear,
		},
	})
	return { ok = true, data = data }
end

---------------------------------------------------------------------------
-- Star chests
---------------------------------------------------------------------------

function Stages.chestKey(chapter: number, stars: number): string
	return `{chapter}-{stars}`
end

local function claimChest(p: Profile, ctx: Ctx, args: any): Result
	local chapter = StageData.chapters[args.chapter]
	for _, chest in if chapter then chapter.chests else {} do
		if chest.stars == args.stars then
			local key = Stages.chestKey(chapter.id, chest.stars)
			if p.story.chests[key] then
				return { ok = false, err = "ALREADY_CLAIMED" }
			elseif Stages.chapterStars(p, chapter.id) < chest.stars then
				return { ok = false, err = "NOT_ENOUGH_STARS" }
			end
			p.story.chests[key] = true
			return { ok = true, data = { granted = Ledger.grant(p, ctx, chest.reward, "star_chest") } }
		end
	end
	return { ok = false, err = "UNKNOWN_CHEST" }
end

local actions: { [string]: Types.Action } = {
	begin = { args = { stageId = "string", seed = "number" }, internal = true, run = begin },
	settle = {
		args = {
			stageId = "string",
			won = "boolean",
			maxCombo = "number",
			chases = "number",
			alliesLost = "number",
			rounds = "number",
		},
		internal = true,
		run = settle,
	},
	claimChest = { args = { chapter = "number", stars = "number" }, run = claimChest },
}

Stages.actions = actions

return Stages
