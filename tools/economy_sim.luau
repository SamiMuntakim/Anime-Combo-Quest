--!strict
-- Plays the first 30 days of a free player through the real Meta actions, with
-- every battle simulated and settled, and prints the totals next to the budget
-- in docs/04-economy-and-liveops/currency-and-sinks.md.
--   lune run tools/economy_sim [players=5] [battlesPerDay=12]
--
-- Also prints how often Auto wins each story stage with the team the player has
-- on arrival. Check-in, quests and the prologue are paid straight from their data tables:
-- the player is assumed to finish 3 daily quests a day, 3 weekly quests a week.

local process = require("@lune/process")

local Autoplay = require("../tests/lib/Autoplay")
local Banners = require("../src/shared/Data/Banners")
local Calendar = require("../src/shared/Meta/Calendar")
local CheckIn = require("../src/shared/Data/CheckIn")
local Counters = require("../src/shared/Meta/Counters")
local Economy = require("../src/shared/Data/Economy")
local Fixtures = require("../tests/lib/MetaFixtures")
local Ledger = require("../src/shared/Meta/Ledger")
local Meta = require("../src/shared/Meta")
local Quests = require("../src/shared/Data/Quests")
local Replay = require("../src/shared/Meta/Replay")
local Snapshot = require("../src/shared/Content/Snapshot")
local StageData = require("../src/shared/Data/Stages")
local Stages = require("../src/shared/Meta/Domains/Stages")
local Table = require("../src/shared/Meta/Table")
local Types = require("../src/shared/Meta/Types")
local Units = require("../src/shared/Data/Units")
local Upgrades = require("../src/shared/Meta/Upgrades")

local PLAYERS = tonumber(process.args[1]) or 5
local BATTLES_PER_DAY = tonumber(process.args[2]) or 12
local SECONDS_PER_TURN = 1.2 -- watching at 2x speed
local ARRIVAL_TRIES = 40 -- battles per player to measure a stage

local TARGETS = {
	{ name = "First session", gems = 500, gold = 2400, xp = 1200 },
	{ name = "Day 1", gems = 1000, gold = 5000, xp = 2500 },
	{ name = "Day 7", gems = 2000, gold = 18000, xp = 9000 },
	{ name = "Day 30", gems = 5500, gold = 65000, xp = 32500 },
}

type Row = { [string]: number }

local function newPlayer(seed: number)
	local ctx = Fixtures.ctx({ now = Calendar.utc(2027, 1, 4) })
	for _ = 1, seed * 17 do
		ctx.roll()
	end
	local p = Fixtures.profile(ctx)
	local self = {
		earned = {} :: { [string]: number },
		sources = {} :: { [string]: number }, -- "GOLD story" -> amount
		pulls = 0,
		duplicates = 0,
		battles = 0,
		losses = 0,
		turns = 0,
		seed = seed * 100000,
		completeDay = 0,
		maxedDay = 0,
		day = 1,
	}

	local function readLog()
		for _, entry in ctx.log do
			if entry.name == "economy_grant" then
				local f = entry.fields
				self.earned[f.resource] = (self.earned[f.resource] or 0) + f.amount
				local key = `{f.resource} {f.source}`
				self.sources[key] = (self.sources[key] or 0) + f.amount
			end
		end
		table.clear(ctx.log)
	end
	local function run(name: string, args: any): Types.Result
		local result = Meta.run(p, ctx, name, args)
		assert(result.ok or result.err ~= "INTERNAL", `{name} crashed`)
		readLog()
		return result
	end
	local function grant(reward: Types.Reward, source: string)
		Ledger.grant(p, ctx, reward, source)
		readLog()
	end

	-- Achievements pay as soon as they are reached.
	local claimed: { [string]: boolean } = {}
	local function achievements()
		for _, def in Quests.achievements do
			for _, tier in def.tiers do
				local key = `{def.id}_{tier.target}`
				if not claimed[key] and Counters.get(p, "life", def.counter) >= tier.target then
					claimed[key] = true
					grant(tier.reward, "achievement")
				end
			end
		end
	end

	-- Awaken and gear the main team first, then level everyone, lowest first.
	local function upgrade()
		local team = p.teams.presets[1].slots
		for _, id in team do
			run("Roster.awaken", { unitId = id })
			run("Gear.equipBest", { unitId = id })
			for _, uid in { p.roster[id].weapon or "", p.roster[id].charm or "" } do
				local item = p.gear[uid]
				if item and p.roster[id].level >= 10 then
					run("Gear.upgrade", { uid = uid })
				end
			end
		end
		local bench = {}
		for _, id in Table.sortedKeys(p.roster) do
			if not table.find(team, id) then
				table.insert(bench, id)
			end
		end
		for _, id in bench do
			if p.roster[team[1]].awakening == #Economy.AWAKEN then
				run("Roster.awaken", { unitId = id })
			end
		end
		for _, group in { team, bench } do
			while true do
				local lowest: string? = nil
				for _, id in group do
					if
						p.roster[id].level < Economy.LEVEL_CAP
						and (lowest == nil or p.roster[id].level < p.roster[lowest].level)
					then
						lowest = id
					end
				end
				if not lowest then
					break
				elseif not run("Roster.levelUp", { unitId = lowest, levels = 1 }).ok then
					return
				end
			end
		end
		if self.maxedDay == 0 and #bench > 0 and self.completeDay > 0 then
			self.maxedDay = self.day
		end
	end

	local function battle(stageId: string): boolean
		self.seed += 1
		local begun = run("Stages.begin", { stageId = stageId, seed = self.seed }) :: any
		assert(begun.ok, `{stageId}: {begun.err}`)
		local out: any = Replay.run(begun.data, Autoplay(begun.data))
		assert(out.ok, out.err)
		local settled = run("Stages.settle", {
			stageId = stageId,
			won = out.won,
			maxCombo = out.maxCombo,
			chases = out.chases,
			alliesLost = out.alliesLost,
			rounds = out.rounds,
		})
		assert(settled.ok, "settle failed")
		self.battles += 1
		self.losses += if out.won then 0 else 1
		self.turns += out.turns
		for _, chest in StageData.chapters[1].chests do
			run("Stages.claimChest", { chapter = 1, stars = chest.stars })
		end
		achievements()
		upgrade()
		return out.won
	end

	local function pullAll()
		while p.wallet.FREE_GEMS >= Economy.PULL_COST do
			local count = if p.wallet.FREE_GEMS >= 10 * Economy.PULL_COST then 10 else 1
			local result = run("Summon.pull", { bannerId = "standard", count = count }) :: any
			for _, got in result.data.pulls do
				self.pulls += 1
				self.duplicates += if got.new then 0 else 1
			end
		end
		if self.completeDay == 0 and Counters.get(p, "life", "UNITS_OWNED") == #Banners.pool(false) then
			self.completeDay = self.day
		end
	end

	-- Win rate on a stage with the team as it is now. Changes nothing.
	local arrivals: { Row } = {}
	local function measure(stageId: string)
		local wins, flawless, goal = 0, 0, 0
		local star = (StageData.get(stageId) :: StageData.StageDef).star :: StageData.StarGoal
		for i = 1, ARRIVAL_TRIES do
			local begun = Meta.run(p, ctx, "Stages.begin", { stageId = stageId, seed = self.seed + i * 7919 }) :: any
			local out: any = Replay.run(begun.data, Autoplay(begun.data))
			if out.won then
				wins += 1
				flawless += if out.alliesLost == 0 then 1 else 0
				goal += if Stages.goalMet(star, out) then 1 else 0
			end
		end
		table.insert(
			arrivals,
			{
				level = p.roster[p.teams.presets[1].slots[1]].level,
				power = Snapshot.teamPower(p, p.teams.presets[1].slots),
				win = wins / ARRIVAL_TRIES * 100,
				flawless = flawless / ARRIVAL_TRIES * 100,
				goal = goal / ARRIVAL_TRIES * 100,
			} :: Row
		)
	end

	-- Pushes the story up to `last`; after a loss, farms the stage before it once.
	local function story(last: number)
		local stages = StageData.chapters[1].stages
		for i = 1, last do
			if Stages.stars(p, stages[i]) == 0 then
				measure(stages[i])
			end
			while Stages.stars(p, stages[i]) == 0 do
				if not battle(stages[i]) then
					battle(stages[math.max(1, i - 1)])
				end
			end
		end
	end

	-- Half the time goes to missing stars, until the last chest is open.
	local function freePlay(count: number)
		for i = 1, count do
			local todo: string? = nil
			for _, stageId in StageData.chapters[1].stages do
				if Stages.stars(p, stageId) < 3 then
					todo = stageId
				end
			end
			if todo and i % 2 == 0 and not p.story.chests["1-27"] then
				battle(todo)
			else
				local starts = Stages.waveStarts(p)
				battle(`wave-{starts[#starts]}`)
			end
		end
	end

	local function report(): Row
		local levels = {}
		for _, id in p.teams.presets[1].slots do
			table.insert(levels, p.roster[id].level)
		end
		table.sort(levels)
		return {
			gems = self.earned.FREE_GEMS,
			gold = self.earned.GOLD,
			xp = self.earned.UNIT_XP,
			pulls = self.pulls,
			duplicates = self.duplicates,
			units = Counters.get(p, "life", "UNITS_OWNED"),
			level = levels[1],
			power = Snapshot.teamPower(p, p.teams.presets[1].slots),
			wave = p.waves.best,
			stars = Stages.chapterStars(p, 1),
			battles = self.battles,
			losses = self.losses,
			minutes = self.turns * SECONDS_PER_TURN / 60,
			goldLeft = p.wallet.GOLD,
			xpLeft = p.wallet.UNIT_XP,
			shardsLeft = p.wallet.AWAKEN_MAT,
			awakenings = Counters.get(p, "life", "UNITS_AWAKENED"),
			complete = self.completeDay,
			maxed = self.maxedDay,
		}
	end

	local function startDay()
		grant({ resources = { FREE_GEMS = Economy.CHECK_IN_GEMS } }, "check_in")
		local milestone = CheckIn.NEWCOMER[self.day]
		if milestone and milestone.reward then
			grant(milestone.reward, "check_in")
		elseif milestone and milestone.choice then
			local choice = milestone.choice :: CheckIn.Choice
			local pick: string? = nil
			for _, id in Banners.pool(false) do
				if not p.roster[id] and Units.byId[id].rarity == choice.rarity then
					pick = id
				end
			end
			grant(if pick then { units = { pick } } else { resources = { AWAKEN_MAT = choice.shards } }, "check_in")
		end
		pullAll()
	end
	local function endDay()
		for i = 1, Quests.TRACK_TARGET do
			grant(Quests.tasks[Quests.DAILY_SETS[1][i]].reward, "daily")
		end
		grant(Quests.DAILY_TRACK.reward, "daily")
		if self.day % 7 == 0 then
			for i = 1, Quests.TRACK_TARGET do
				grant(Quests.tasks[Quests.WEEKLY_SETS[1][i]].reward, "weekly")
			end
			grant(Quests.WEEKLY_TRACK.reward, "weekly")
		end
		pullAll()
		upgrade()
		ctx.now += Calendar.DAY
		self.day += 1
	end

	local rows: { Row } = {}
	grant({ resources = { FREE_GEMS = Economy.PROLOGUE_GEMS } }, "prologue")
	startDay()
	story(6)
	pullAll()
	rows[1] = report()
	story(10)
	endDay()
	rows[2] = report()
	while self.day <= 30 do
		startDay()
		freePlay(BATTLES_PER_DAY)
		endDay()
		if self.day == 8 or self.day == 31 then
			table.insert(rows, report())
		end
	end
	return rows, self.sources, arrivals
end

local allRows, allSources, allArrivals = {}, {}, {}
for i = 1, PLAYERS do
	allRows[i], allSources[i], allArrivals[i] = newPlayer(i)
end

local function meanOf(all: { { Row } }, row: number, key: string): number
	local total = 0
	for _, rows in all do
		total += rows[row][key]
	end
	return total / PLAYERS
end

print(`{PLAYERS} free players, {BATTLES_PER_DAY} battles a day after day 1. Averages; budget in brackets.`)
for i, target in TARGETS do
	local function m(key: string): number
		return meanOf(allRows, i, key)
	end
	print("")
	print(target.name)
	print(string.format("  gems  %6.0f  (%d)", m("gems"), target.gems))
	print(string.format("  gold  %6.0f  (%d)   %d unspent", m("gold"), target.gold, m("goldLeft")))
	print(string.format("  XP    %6.0f  (%d)   %d unspent", m("xp"), target.xp, m("xpLeft")))
	print(
		string.format(
			"  pulls %6.0f  (%d)   %.0f%% duplicates",
			m("pulls"),
			target.gems // Economy.PULL_COST,
			m("duplicates") / math.max(1, m("pulls")) * 100
		)
	)
	print(string.format("  units owned %.1f of %d", m("units"), #Banners.pool(false)))
	print(
		string.format(
			"  team level %.1f, power %.0f, %.1f awakenings, %.0f spare shards",
			m("level"),
			m("power"),
			m("awakenings"),
			m("shardsLeft")
		)
	)
	print(string.format("  best wave %.1f, %.1f stars", m("wave"), m("stars")))
	print(
		string.format(
			"  %.0f battles, %.0f lost, about %.0f minutes in battle",
			m("battles"),
			m("losses"),
			m("minutes")
		)
	)
end

print("")
print("Story on Auto, first try:       level  power  (asks)   win  no losses  3rd star goal")
for i, stageId in StageData.chapters[1].stages do
	local function m(key: string): number
		return meanOf(allArrivals, i, key)
	end
	local stage = StageData.get(stageId) :: StageData.StageDef
	print(
		string.format(
			"  %s %-22s %6.1f %6.0f  (%d) %4.0f%% %6.0f%% %8.0f%%",
			stageId,
			stage.name,
			m("level"),
			m("power"),
			stage.power,
			m("win"),
			m("flawless"),
			m("goal")
		)
	)
end

print("")
print("Day the collection is complete, and day every unit is level 30 (0 = not within 30):")
for i = 1, PLAYERS do
	print(`  player {i}: {allRows[i][4].complete}, {allRows[i][4].maxed}`)
end
print("")
print("Where 30 days of gold, XP and gems come from (average):")
local totals = {}
for _, sources in allSources do
	for key, amount in sources do
		totals[key] = (totals[key] or 0) + amount / PLAYERS
	end
end
for _, key in Table.sortedKeys(totals) do
	print(string.format("  %-28s %7.0f", key, totals[key]))
end
local squad = Upgrades.levelCost(1, Economy.LEVEL_CAP - 1)
print("")
print(`A full squad to level {Economy.LEVEL_CAP}: {squad.GOLD * 4} gold, {squad.UNIT_XP * 4} XP`)
