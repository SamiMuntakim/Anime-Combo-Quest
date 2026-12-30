--!strict
-- Story, Hard Mode, Infinite Waves and event stages: what is open, starting and
-- settling battles, star chests.
-- `begin` and `settle` are for the server only. What it settles comes from its
-- own replay of the battle (Meta/Replay), never from the client.

local Boosts = require("../Boosts")
local Calendar = require("../Calendar")
local Codex = require("./Codex")
local Counters = require("../Counters")
local Drops = require("../../Data/Drops")
local Economy = require("../../Data/Economy")
local Errands = require("../Errands")
local Events = require("./Events")
local FightXp = require("../FightXp")
local Ftue = require("./Ftue")
local Gear = require("../../Data/Gear")
local Ledger = require("../Ledger")
local Pets = require("./Pets")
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

-- The last wave won in the current run; 0 when there is no run. A loss ends it,
-- and so does walking out (`leave`). A crash or a lost connection doesn't.
local function runWave(p: Profile): number
	return p.waves.run
end

function Stages.stars(p: Profile, stageId: string): number
	return p.story.stars[stageId] or 0
end

-- Chapters are named by number; `hard` means the same one in Hard Mode.
local function chapterAt(id: number, hard: boolean?): StageData.Chapter?
	return (if hard then StageData.hard else StageData.chapters)[id]
end

function Stages.chapterStars(p: Profile, id: number, hard: boolean?): number
	local total = 0
	for _, stageId in (chapterAt(id, hard) :: StageData.Chapter).stages do
		total += Stages.stars(p, stageId)
	end
	return total
end

-- The stage to win first; nil if there is none. A chapter opens after the boss of
-- the one before it, its Hard Mode after its own; the first Hard Mode comes a
-- little later, so it doesn't open together with the Waves. The HARD_MODE flag is
-- checked separately.
function Stages.opensAfter(stage: StageDef): string?
	local index, id = stage.index or 0, stage.chapter or 0
	if stage.kind == "WAVE" then
		return StageData.WAVES_AFTER
	elseif stage.kind ~= "STORY" then
		return nil
	elseif index > 1 then
		return StageData.chapterOf(stage).stages[index - 1]
	elseif stage.hard and id == 1 then
		return StageData.HARD_AFTER
	end
	local before = StageData.chapters[if stage.hard then id else id - 1]
	return if before then before.stages[#before.stages] else nil
end

function Stages.wavesOpen(p: Profile): boolean
	return Stages.stars(p, StageData.WAVES_AFTER) > 0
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

-- True for a wave that is open only because of the current run.
function Stages.runOnly(p: Profile, wave: number): boolean
	local start = wave % Economy.WAVE_CHECKPOINT_EVERY == 1 and wave <= p.waves.checkpoint + 1
	return wave == runWave(p) + 1 and not start
end

function Stages.unlocked(p: Profile, stage: StageDef): boolean
	local first = Stages.opensAfter(stage)
	if first and Stages.stars(p, first) == 0 and Stages.stars(p, stage.id) == 0 then
		return false -- one that was won stays open, even if its place in the order changes
	end
	return stage.kind ~= "WAVE" or table.find(Stages.waveStarts(p), stage.index :: number) ~= nil
end

-- The first stage of a chapter still to beat; nil when all are done.
function Stages.nextIn(p: Profile, chapter: StageData.Chapter): string?
	for _, stageId in chapter.stages do
		if Stages.stars(p, stageId) == 0 then
			return stageId
		end
	end
	return nil
end

-- The first story stage still to beat, without Hard Mode.
function Stages.nextStory(p: Profile): string?
	for _, chapter in StageData.chapters do
		local stageId = Stages.nextIn(p, chapter)
		if stageId then
			return stageId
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
	elseif stage.hard and not (settling or ctx.flags.HARD_MODE) then
		return nil, "FEATURE_OFF"
	end
	return stage, ""
end
Stages.find = find

local OPENS_SPD = 150 -- above every grade and every mob of the prologue

local function begin(p: Profile, ctx: Ctx, args: any): Result
	local stage, err = find(p, ctx, args.stageId)
	if not stage then
		return { ok = false, err = err }
	elseif not Stages.unlocked(p, stage) then
		return { ok = false, err = "STAGE_LOCKED" }
	end
	-- Beginning the run's next wave again and again must not dodge a defeat.
	local risky = stage.kind == "WAVE" and Stages.runOnly(p, stage.index :: number)
	if risky and p.waves.tries >= Economy.WAVE_TRIES then
		return { ok = false, err = "WAVE_SPENT" } -- the server runs `forfeit`
	end
	local team = if stage.team then Snapshot.team(stage.team) else Snapshot.teamFromProfile(p, Teams.active(p).slots)
	if #team == 0 then
		return { ok = false, err = "EMPTY_TEAM" }
	end
	for _, unit in team do
		if stage.team and unit.defId == stage.opens then
			unit.stats.spd = OPENS_SPD
		end
	end
	if risky then
		p.waves.tries += 1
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
				field = stage.field,
				pets = if stage.team then nil else { A = Pets.forBattle(p, ctx) },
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

-- Winning again what was won before pays in full only so often a day. Returns
-- the share this win pays.
local function repeatShare(p: Profile): number
	Counters.add(p, "REPEAT_WINS")
	local wins = Counters.get(p, "day", "REPEAT_WINS")
	return if wins <= Economy.REPEATS_FULL then 1 elseif wins <= Economy.REPEATS_HALF then 0.5 else 0
end

-- How many more of those wins pay today: in full, and then half.
function Stages.repeatsLeft(p: Profile, now: number): (number, number)
	local today = p.counters.day.key == `d{Calendar.day(now)}`
	local wins = if today then Counters.get(p, "day", "REPEAT_WINS") else 0
	local full = math.max(0, Economy.REPEATS_FULL - wins)
	return full, math.max(0, Economy.REPEATS_HALF - wins) - full
end

-- The part of a stage's reward a late repeat pays. Gear can't be halved.
local function shareOf(reward: Types.Reward, share: number): Types.Reward
	local resources = {}
	for id, amount in reward.resources or {} do
		resources[id] = math.floor(amount * share)
	end
	return { resources = resources, eventTokens = math.floor((reward.eventTokens or 0) * share) }
end

-- Wins left until a boss drops its item for sure, the next one included.
function Stages.dropIn(p: Profile, stageId: string): number
	return math.max(1, Drops.SURE - (p.story.dry[stageId] or 0))
end

-- What a boss drops for winning again, if it is lucky. The first win has its own item, and
-- late repeats have none, so all day long isn't better than an evening.
local function dropOf(p: Profile, ctx: Ctx, stage: StageDef, first: boolean, share: number): Types.Reward?
	local drop = stage.drop
	if not drop or first or share < 1 then
		return nil
	elseif Stages.dropIn(p, stage.id) > 1 and ctx.roll() >= Drops.CHANCE then
		p.story.dry[stage.id] = (p.story.dry[stage.id] or 0) + 1
		return nil
	end
	p.story.dry[stage.id] = nil
	return { gear = { { defId = Gear.itemId(drop.item, Drops.quality(Drops.ODDS[drop.odds], ctx.roll())) } } }
end

-- Pays every win, plus the first-clear bonus once. Boosts apply to the win's own
-- XP only, and not to a late repeat: that would waste a helper.
local function pay(p: Profile, ctx: Ctx, stage: StageDef, first: boolean, share: number): any
	if share < 1 then
		local reward = Tasks.merge(
			{ shareOf(stage.reward, share), if first then stage.firstClear :: Types.Reward else nil } :: any
		)
		return Ledger.grant(p, ctx, reward, SOURCE[stage.kind]), 0
	end
	local parts: { Types.Reward } = { stage.reward }
	for _, more in { (first and stage.firstClear) or false, dropOf(p, ctx, stage, first, share) or false } :: { any } do
		if more then
			table.insert(parts, more)
		end
	end
	local reward = Tasks.merge(parts)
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

	-- Not in the fight that opens leveling: the guide shows Training first.
	local learns = Ftue.unlocked(p, "LEVELING")
	local enemies = {}
	for i, enemy in stage.enemies do
		enemies[i] = enemy.unitId
	end
	Codex.record(p, enemies, args.won, args.won and stage.kind == "STORY" and Stages.stars(p, stage.id) == 0)
	Counters.add(p, "CHASES_TRIGGERED", args.chases)
	Counters.add(p, "MAX_COMBO_REACHED", args.maxCombo)
	if args.won then
		Counters.add(p, "BATTLES_WON")
		if args.chases == 0 then
			Counters.add(p, "NON_CHAIN_WINS")
		end
		local kinds: { [Counters.CounterId]: boolean } = {
			FLAWLESS_WINS = args.alliesLost == 0,
			QUICK_WINS = args.rounds <= Counters.QUICK_ROUNDS,
			BIG_COMBO_WINS = args.maxCombo >= Counters.BIG_COMBO,
			BOSS_WINS = stage.boss,
			EVENT_WINS = stage.kind == "EVENT",
		}
		for id, met in kinds do
			if met then
				Counters.add(p, id)
			end
		end
		Errands.won(p, {
			stageId = stage.id,
			alliesLost = args.alliesLost,
			rounds = args.rounds,
			maxCombo = args.maxCombo,
			team = args.team or {},
			links = args.links or {},
		})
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
		if args.won and stars >= before then
			p.story.goal[stage.id] = if stars ~= 2 then nil elseif met[2] then 2 else 3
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
		if p.waves.lost > 0 or n ~= p.waves.run + 1 then
			p.waves.revives = 0 -- this wave began a new run
		end
		p.waves.run = if args.won then n else 0
		p.waves.lost = if args.won then 0 else n
		p.waves.tries = 0
		data.wave = n
		data.bestWave = p.waves.best
		data.checkpoint = p.waves.checkpoint
	end

	if args.won then
		local first = data.firstClear
		data.share = if first then 1 else repeatShare(p)
		if stage.kind == "WAVE" and stage.firstClear then
			first = not p.waves.claimed[tostring(stage.index)]
			p.waves.claimed[tostring(stage.index)] = true
		end
		data.granted, data.xpBonus = pay(p, ctx, stage, first, data.share)
	end
	if learns then
		local training = (stage.reward.resources :: { [string]: number }).UNIT_XP or 0
		data.fightXp = FightXp.give(p, args.team or {}, FightXp.pot(p, training, args.won, data.share or 0))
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

-- The player walked out of a battle on purpose.
local function leave(p: Profile, ctx: Ctx, args: any): Result
	local stage = find(p, ctx, args.stageId, true)
	if stage and stage.kind == "WAVE" then
		p.waves.run, p.waves.lost, p.waves.revives, p.waves.tries = 0, 0, 0, 0
	end
	return { ok = true, data = {} }
end

-- The run's next wave broke off too often: that counts as losing it.
local function forfeit(p: Profile): Result
	if p.waves.tries >= Economy.WAVE_TRIES then
		p.waves.lost = runWave(p) + 1
		p.waves.run, p.waves.tries = 0, 0
	end
	return { ok = true, data = {} }
end

---------------------------------------------------------------------------
-- Star chests
---------------------------------------------------------------------------

-- "1-10", or "h1-10" for Hard Mode.
function Stages.chestKey(chapter: number, stars: number, hard: boolean?): string
	return `{if hard then "h" else ""}{chapter}-{stars}`
end

-- True if a chest of this chapter can be opened now.
function Stages.chestReady(p: Profile, id: number, hard: boolean?): boolean
	local stars = Stages.chapterStars(p, id, hard)
	for _, chest in (chapterAt(id, hard) :: StageData.Chapter).chests do
		if stars >= chest.stars and not p.story.chests[Stages.chestKey(id, chest.stars, hard)] then
			return true
		end
	end
	return false
end

local function claimChest(p: Profile, ctx: Ctx, args: any): Result
	local hard = args.hard == true
	if hard and not ctx.flags.HARD_MODE then
		return { ok = false, err = "FEATURE_OFF" }
	end
	local chapter = chapterAt(args.chapter, hard)
	for _, chest in if chapter then chapter.chests else {} do
		if chest.stars == args.stars then
			local key = Stages.chestKey(args.chapter, chest.stars, hard)
			if p.story.chests[key] then
				return { ok = false, err = "ALREADY_CLAIMED" }
			elseif Stages.chapterStars(p, args.chapter, hard) < chest.stars then
				return { ok = false, err = "NOT_ENOUGH_STARS" }
			end
			p.story.chests[key] = true
			return { ok = true, data = { granted = Ledger.grant(p, ctx, chest.reward, "star_chest") } }
		end
	end
	return { ok = false, err = "UNKNOWN_CHEST" }
end

local actions: { [string]: Types.Action } = {
	forfeit = { args = {}, internal = true, run = forfeit },
	begin = { args = { stageId = "string", seed = "number" }, internal = true, run = begin },
	settle = {
		args = {
			stageId = "string",
			won = "boolean",
			maxCombo = "number",
			chases = "number",
			alliesLost = "number",
			rounds = "number",
			team = "strings?", -- unit ids, for fight XP; this and `links` are for errands
			links = "strings?",
		},
		internal = true,
		run = settle,
	},
	leave = { args = { stageId = "string" }, internal = true, run = leave },
	claimChest = { args = { chapter = "number", stars = "number", hard = "boolean?" }, run = claimChest },
}

Stages.actions = actions

return Stages
