--!strict
-- Plays the first 30 days of different players through the real Meta actions,
-- every battle simulated and settled, and prints what they have at the end of
-- session 1 and of days 1, 7 and 30, next to the targets in
-- docs/04-economy-and-liveops/currency-and-sinks.md.
--   lune run tools/economy_sim [players=3] [battlesPerDay=12]
--
-- They check in every day, claim what is ready, push the story, collect stars
-- for chests and then climb Infinite Waves. No events, seasons, arena or codes.

local process = require("@lune/process")

local Autoplay = require("../tests/lib/Autoplay")
local Calendar = require("../src/shared/Meta/Calendar")
local Economy = require("../src/shared/Data/Economy")
local Fixtures = require("../tests/lib/MetaFixtures")
local Flags = require("../src/shared/Meta/Flags")
local Meta = require("../src/shared/Meta")
local Profile = require("../src/shared/Meta/Profile")
local Replay = require("../src/shared/Meta/Replay")
local Snapshot = require("../src/shared/Content/Snapshot")
local StageData = require("../src/shared/Data/Stages")
local Stages = require("../src/shared/Meta/Domains/Stages")
local Table = require("../src/shared/Meta/Table")
local Units = require("../src/shared/Data/Units")

local PLAYERS = tonumber(process.args[1]) or 3
local BATTLES_PER_DAY = tonumber(process.args[2]) or 12
local SESSION_BATTLES = 6 -- about 15 minutes
local DAY_1_BATTLES = 20

type Cohort = { name: string, passes: { [string]: boolean }, restricted: boolean?, noGrades: boolean? }
local COHORTS: { Cohort } = {
	{ name = "FREE", passes = {} },
	{ name = "VIP", passes = { PASS_VIP = true } },
	{ name = "VIP + 2X DROPS", passes = { PASS_VIP = true, PASS_DOUBLE_DROPS = true, PASS_GEAR_BAG = true } },
	{ name = "VIP, RESTRICTED", passes = { PASS_VIP = true }, restricted = true },
	{ name = "FREE, GRADES NEVER COUNT", passes = {}, noGrades = true },
}

-- Cumulative, for a free player.
local TARGETS = {
	{ name = "Session 1", gems = 1250, gold = 4000, xp = 2200 },
	{ name = "Day 1", gems = 2000, gold = 15000, xp = 7000 },
	{ name = "Day 7", gems = 3700, gold = 50000, xp = 23000 },
	{ name = "Day 30", gems = 9500, gold = 130000, xp = 53000 },
}

local RANK: { [string]: number } = { RARE = 1, EPIC = 2, LEGENDARY = 3, MYTHIC = 4 }

type Row = { [string]: number }

local function newPlayer(cohort: Cohort, seed: number): ({ Row }, Row)
	local flags = Flags.resolve(true)
	flags.EVENTS, flags.SEASON_PASS, flags.FEATURED_BANNER = false, false, false
	local ctx = Fixtures.ctx({
		now = Calendar.utc(2027, 1, 4),
		flags = flags,
		passes = cohort.passes,
		restricted = cohort.restricted == true,
	})
	for _ = 1, seed * 1009 do -- far apart, so no two players share their luck
		ctx.roll()
	end
	local p = Fixtures.profile(ctx, nil, Profile.STARTERS)
	local earned: Row, spent: Row, sources: Row = {}, {}, {}
	local pulls, battles, losses, day, nextSeed = 0, 0, 0, 1, seed * 100000
	local first: { [string]: number } = {} -- rarity, or a goal -> the day it was reached

	local function run(name: string, args: any): any
		local result: any = Meta.run(p, ctx, name, args)
		for _, entry in ctx.log do
			local f = entry.fields
			assert(entry.name ~= "action_error", f.message)
			if entry.name == "economy_grant" then
				earned[f.resource] = (earned[f.resource] or 0) + f.amount
				local key = `{f.resource} {f.source}`
				sources[key] = (sources[key] or 0) + f.amount
			elseif entry.name == "economy_spend" then
				spent[f.resource] = (spent[f.resource] or 0) + f.amount
			end
		end
		table.clear(ctx.log)
		return result
	end
	local function team(): { string }
		return p.teams.presets[1].slots
	end
	local function reached(what: string)
		first[what] = first[what] or day
	end

	-- A better unit takes the place of the weakest rarity on the team.
	local function join(unitId: string)
		local weakest = 1
		for i, id in team() do
			if RANK[Units.byId[id].rarity] < RANK[Units.byId[team()[weakest]].rarity] then
				weakest = i
			end
		end
		if RANK[Units.byId[unitId].rarity] > RANK[Units.byId[team()[weakest]].rarity] then
			for _, slot in { "WEAPON", "CHARM" } do
				run("Gear.unequip", { unitId = team()[weakest], slot = slot })
			end
			team()[weakest] = unitId
		end
	end

	local function gearOf(unitId: string): { string }
		local out = {}
		for _, uid in { p.roster[unitId].weapon or "", p.roster[unitId].charm or "" } do
			if p.gear[uid] then
				table.insert(out, uid)
			end
		end
		return out
	end

	-- Gear the team has no use for becomes ore.
	local function salvage()
		local worn, spare = {}, {}
		for _, unit in p.roster do
			worn[unit.weapon or ""], worn[unit.charm or ""] = true, true
		end
		for uid, item in p.gear do
			if not worn[uid] and item.level == 0 and not string.find(item.defId, "masterwork") then
				table.insert(spare, uid)
			end
		end
		if #spare > 8 then
			run("Gear.salvage", { uids = table.move(spare, 1, math.min(#spare, 50), 1, {}) })
		end
	end

	-- The team first: best gear, one level each in turn, awakenings, gear levels.
	-- The bench only gets what the team can't use.
	local function upgrade()
		for _, id in team() do
			run("Gear.equipBest", { unitId = id })
		end
		while true do
			local lowest = team()[1]
			for _, id in team() do
				lowest = if p.roster[id].level < p.roster[lowest].level then id else lowest
			end
			if not run("Roster.levelUp", { unitId = lowest, levels = 1 }).ok then
				break
			end
		end
		for _, id in team() do
			run("Roster.awaken", { unitId = id })
		end
		while true do
			local lowest: string? = nil
			for _, id in team() do
				for _, uid in gearOf(id) do
					if lowest == nil or p.gear[uid].level < p.gear[lowest].level then
						lowest = uid
					end
				end
			end
			if not lowest or not run("Gear.upgrade", { uid = lowest }).ok then
				break
			end
		end
		local levels, plus = Economy.LEVEL_CAP, Economy.GEAR_MAX_LEVEL
		local awake = #Economy.AWAKEN
		for _, id in team() do
			levels = math.min(levels, p.roster[id].level)
			awake = math.min(awake, p.roster[id].awakening)
			local gear = gearOf(id)
			plus = if #gear < 2 then 0 else plus
			for _, uid in gear do
				plus = math.min(plus, p.gear[uid].level)
			end
		end
		if levels == Economy.LEVEL_CAP then
			reached("team level 30")
			for _, id in Units.roster do
				if p.roster[id] and p.roster[id].level < Economy.LEVEL_CAP then
					run("Roster.levelUp", { unitId = id, levels = 1 })
				end
				if awake == #Economy.AWAKEN and p.roster[id] then
					run("Roster.awaken", { unitId = id })
				end
			end
		end
		for _, goal in { 5, 10 } do
			if plus >= goal then
				reached("team gear +" .. goal)
			end
		end
		if awake == #Economy.AWAKEN then
			reached("team awakened")
		end
	end

	local function got(unitId: string)
		reached(Units.byId[unitId].rarity)
		if not table.find(team(), unitId) then
			join(unitId)
		end
		if cohort.noGrades then
			p.roster[unitId].grade = 0
		end
	end

	local function pullAll()
		while p.wallet.FREE_GEMS >= Economy.PULL_COST do
			local count = if p.wallet.FREE_GEMS >= 10 * Economy.PULL_COST then 10 else 1
			for _, pull in run("Summon.pull", { bannerId = "standard", count = count }).data.pulls do
				pulls += 1
				got(pull.unitId)
			end
		end
	end

	local function claimAll()
		run("Quests.claimAll", {})
		for _, book in { StageData.chapters, StageData.hard } do
			for _, chapter in book do
				for _, chest in chapter.chests do
					run("Stages.claimChest", { chapter = chapter.id, stars = chest.stars, hard = chapter.hard })
				end
			end
		end
		local mail = {}
		for _, item in p.commerce.inbox do
			table.insert(mail, item.id)
		end
		for _, id in mail do
			run("Store.claimInbox", { id = id })
		end
	end

	local function battle(stageId: string): boolean
		nextSeed += 1
		local begun = run("Stages.begin", { stageId = stageId, seed = nextSeed })
		assert(begun.ok, `{stageId}: {begun.err}`)
		local out: any = Replay.run(begun.data, Autoplay(begun.data))
		assert(out.ok, out.err)
		run("Stages.settle", {
			stageId = stageId,
			won = out.won,
			maxCombo = out.maxCombo,
			chases = out.chases,
			alliesLost = out.alliesLost,
			rounds = out.rounds,
		})
		battles += 1
		losses += if out.won then 0 else 1
		claimAll()
		upgrade()
		salvage()
		return out.won
	end

	-- What this player would do next.
	local lost: { [string]: number } = {} -- stage -> team power it was too hard for
	local function nextBattle(turn: number): string
		local power = Snapshot.teamPower(p, team())
		local function ready(stageId: string?): boolean
			return stageId ~= nil and power > (lost[stageId] or 0) * 1.03
		end
		local push = Stages.nextStory(p)
		if ready(push) then
			return push :: string
		end
		if not push then
			for _, chapter in StageData.hard do
				local stageId = Stages.nextIn(p, chapter)
				if ready(stageId) and power >= (StageData.get(stageId :: string) :: StageData.StageDef).power * 0.9 then
					return stageId :: string
				end
			end
		end
		if turn % 2 == 0 then
			for _, chapter in StageData.chapters do
				for _, stageId in chapter.stages do
					local stars = Stages.stars(p, stageId)
					if stars > 0 and stars < 3 and ready(stageId) then
						return stageId
					end
				end
			end
		end
		if Stages.wavesOpen(p) then
			local starts = Stages.waveStarts(p)
			return `wave-{starts[#starts]}`
		end
		return StageData.chapters[1].stages[math.max(1, Stages.chapterStars(p, 1) // 3)]
	end

	local function play(count: number)
		for turn = 1, count do
			local stageId = nextBattle(turn)
			local stage = StageData.get(stageId) :: StageData.StageDef
			local before = Stages.stars(p, stageId)
			if not battle(stageId) or (stage.kind == "STORY" and Stages.stars(p, stageId) == before) then
				lost[stageId] = Snapshot.teamPower(p, team())
			end
			for i, chapter in StageData.chapters do
				if Stages.chapterWon(p, chapter.id) then
					reached("chapter " .. i)
				end
				if Stages.chapterWon(p, chapter.id, true) then
					reached("chapter " .. i .. " Hard")
				end
			end
		end
	end

	local function report(): Row
		local levels, grades, awakenings, plus = 0, 0, 0, 0
		for _, id in team() do
			levels += p.roster[id].level / 4
			awakenings += p.roster[id].awakening
			for _, uid in gearOf(id) do
				plus += p.gear[uid].level / 8
			end
		end
		local owned = 0
		for _, unit in p.roster do
			owned += 1
			grades += unit.grade
		end
		local best = p.waves.best
		return {
			gems = earned.FREE_GEMS or 0,
			gold = earned.GOLD or 0,
			xp = earned.UNIT_XP or 0,
			shards = earned.AWAKEN_MAT or 0,
			ore = earned.GEAR_ORE or 0,
			goldLeft = p.wallet.GOLD,
			xpLeft = p.wallet.UNIT_XP,
			shardsLeft = p.wallet.AWAKEN_MAT,
			oreLeft = p.wallet.GEAR_ORE,
			points = p.wallet.SUMMON_POINTS,
			pulls = pulls,
			units = owned,
			grades = grades,
			copies = #Table.sortedKeys(p.copies),
			level = levels,
			awakenings = awakenings,
			plus = plus,
			power = Snapshot.teamPower(p, team()),
			wave = best,
			battles = battles,
			losses = losses,
		}
	end

	local function startDay()
		run("CheckIn.claim", {})
		for _, choice in { { "day2", "tidebreaker" }, { "day7", "jade_empress" } } do
			local result = run("CheckIn.choose", { milestone = choice[1], unitId = choice[2] })
			if result.ok then
				got(choice[2])
			end
		end
		claimAll()
		pullAll()
		upgrade()
	end
	local function endDay()
		run("Stages.settle", {
			stageId = "dummy",
			won = true,
			maxCombo = 0,
			chases = 0,
			alliesLost = 0,
			rounds = 4,
		})
		claimAll()
		pullAll()
		upgrade()
	end

	local rows: { Row } = {}
	run("Ftue.finishPrologue", {})
	startDay()
	play(SESSION_BATTLES)
	claimAll()
	pullAll()
	upgrade()
	rows[1] = report()
	play(DAY_1_BATTLES - SESSION_BATTLES)
	endDay()
	rows[2] = report()
	while day < 30 do
		ctx.now += Calendar.DAY
		day += 1
		startDay()
		play(BATTLES_PER_DAY)
		endDay()
		if day == 7 or day == 30 then
			table.insert(rows, report())
		end
	end
	for what, on in first do
		rows[4]["first " .. what] = on
	end
	return rows, sources
end

local function average(all: { Row }, key: string): number
	local total = 0
	for _, row in all do
		total += row[key] or 0
	end
	return total / #all
end

print(`{PLAYERS} players each, {BATTLES_PER_DAY} battles a day. Averages since the start; targets for free players.`)
for _, cohort in COHORTS do
	local days: { { Row } } = { {}, {}, {}, {} }
	local sources: { Row } = {}
	for i = 1, PLAYERS do
		local rows, from = newPlayer(cohort, i)
		for when, row in rows do
			days[when][i] = row
		end
		sources[i] = from
	end
	print("")
	print(`== {cohort.name}`)
	for when, target in TARGETS do
		local function m(key: string): number
			return average(days[when], key)
		end
		print(
			string.format(
				"%-10s %5.0f pulls  %5.0f gems (%d)  %6.0f gold (%d)  %6.0f XP (%d)  %4.0f shards  %5.0f ore",
				target.name,
				m("pulls"),
				m("gems"),
				target.gems,
				m("gold"),
				target.gold,
				m("xp"),
				target.xp,
				m("shards"),
				m("ore")
			)
		)
		print(
			string.format(
				"           %4.1f units, %4.1f grades, %3.1f spare copies, %3.0f points | team Lv %4.1f, %4.1f awakenings, gear +%3.1f, power %4.0f",
				m("units"),
				m("grades"),
				m("copies"),
				m("points"),
				m("level"),
				m("awakenings"),
				m("plus"),
				m("power")
			)
		)
		print(
			string.format(
				"           wave %3.0f, %3.0f battles, %3.0f lost | left: %5.0f gold, %5.0f XP, %3.0f shards, %4.0f ore",
				m("wave"),
				m("battles"),
				m("losses"),
				m("goldLeft"),
				m("xpLeft"),
				m("shardsLeft"),
				m("oreLeft")
			)
		)
	end
	print("Days until the first (one number for each player, - for not within 30 days):")
	for _, what in
		{
			"LEGENDARY",
			"MYTHIC",
			"chapter 1",
			"chapter 2",
			"chapter 1 Hard",
			"chapter 2 Hard",
			"team level 30",
			"team awakened",
			"team gear +5",
			"team gear +10",
		}
	do
		local words = {}
		for _, row in days[4] do
			table.insert(words, tostring(row["first " .. what] or "-"))
		end
		print(string.format("  %-15s %s", what, table.concat(words, "  ")))
	end
	if cohort.name == "FREE" then
		print("Where it comes from in 30 days:")
		local totals: Row = {}
		for _, from in sources do
			for key, amount in from do
				totals[key] = (totals[key] or 0) + amount / PLAYERS
			end
		end
		for _, key in Table.sortedKeys(totals) do
			print(string.format("  %-28s %7.0f", key, totals[key]))
		end
	end
end
