--!strict
-- Plays the first 60 days of different players through the real Meta actions,
-- every battle simulated and settled, and prints what they have at the end of
-- session 1 and of some days, next to the targets in
-- docs/04-economy-and-liveops/currency-and-sinks.md, and the day each chapter
-- was won.
--   lune run tools/economy_sim [players=3] [battlesPerDay=12] [days=60] [cohort] [trace]
--
-- They check in every day, claim what is ready, push the story, collect stars
-- for chests, climb Infinite Waves, and with nothing new in reach play again
-- what pays best. No events, seasons, arena or codes.
-- `cohort`: a part of a name below, to run only those. `trace` also prints every day
-- of every player: what they are up to, their power and what was new.
-- Each player runs in a process of their own, so memory stays small. `AT_ONCE` says
-- how many run side by side; with 1, twenty players take one to two minutes.

local process = require("@lune/process")
local serde = require("@lune/serde")
local task = require("@lune/task")

local Autoplay = require("../tests/lib/Autoplay")
local Calendar = require("../src/shared/Meta/Calendar")
local Economy = require("../src/shared/Data/Economy")
local Fixtures = require("../tests/lib/MetaFixtures")
local Flags = require("../src/shared/Meta/Flags")
local Ftue = require("../src/shared/Meta/Domains/Ftue")
local Gear = require("../src/shared/Data/Gear")
local Meta = require("../src/shared/Meta")
local PetData = require("../src/shared/Data/Pets")
local Pets = require("../src/shared/Meta/Domains/Pets")
local Profile = require("../src/shared/Meta/Profile")
local Replay = require("../src/shared/Meta/Replay")
local Snapshot = require("../src/shared/Content/Snapshot")
local StageData = require("../src/shared/Data/Stages")
local Stages = require("../src/shared/Meta/Domains/Stages")
local Table = require("../src/shared/Meta/Table")
local TeamChain = require("../src/shared/Meta/TeamChain")
local Units = require("../src/shared/Data/Units")
local Upgrades = require("../src/shared/Meta/Upgrades")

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
	{ name = "GRADES NEVER COUNT", passes = {}, noGrades = true },
}

local DAYS = tonumber(process.args[3]) or 60
local ONLY = process.args[4]
local TRACE = process.args[5] == "trace"
local STUBBORN = 4 -- defeats at one stage before somebody else gets a chance: two days
local AT_ONCE = 1 -- up to the number of cores, if nothing else is running

-- Cumulative, for a free player. `day` 0 is the first session.
local TARGETS = {
	{ name = "Session 1", day = 0, gems = 1250, gold = 4000, xp = 2200 },
	{ name = "Day 1", day = 1, gems = 2000, gold = 15000, xp = 7000 },
	{ name = "Day 7", day = 7, gems = 3900, gold = 90000, xp = 28000 },
	{ name = "Day 14", day = 14, gems = 5800, gold = 165000, xp = 50000 },
	{ name = "Day 21", day = 21, gems = 7700, gold = 260000, xp = 76000 },
	{ name = "Day 30", day = 30, gems = 10000, gold = 365000, xp = 107000 },
	{ name = "Day 45", day = 45, gems = 14400, gold = 570000, xp = 162000 },
	{ name = "Day 60", day = 60, gems = 18100, gold = 770000, xp = 215000 },
}
-- When each chapter should be won by a free player who comes every day.
local CHAPTER_DAYS = { "1", "1-3", "5-7", "9-11", "13-15", "18-20", "22-26", "28-32", "33-39", "40-50" }

local SAMPLED: { number } = {}
for _, target in TARGETS do
	table.insert(SAMPLED, target.day)
end

local RANK: { [string]: number } = { RARE = 1, EPIC = 2, LEGENDARY = 3, MYTHIC = 4 }

local function sustains(unitId: string): boolean
	local role = Units.byId[unitId].role
	return role == "HEALER" or role == "TANK"
end

-- Gear worth finishing: Legendary and better.
local TOP: { [string]: boolean } = { LEGENDARY = true, MYTHIC = true }
local JUNK = { "COMMON", "RARE" } -- what is salvaged when nobody needs it

type Row = { [string]: number }

-- One day of one player. `story` and `hard` are stages won for the first time,
-- `waves` the best wave so far, `next` the story stage they are at.
type Day = {
	story: number,
	hard: number,
	stars: number,
	waves: number,
	power: number,
	next: string,
	lost: number,
	team: string,
}

local function newPlayer(cohort: Cohort, seed: number): ({ Row }, Row, { Day })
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

	-- The four the player wants to play with: a better rarity takes the place of
	-- the weakest, but someone who can heal or guard stays. It trains on the bench
	-- and joins once it is as strong as the unit it replaces.
	local wanted = table.clone(team())
	local function rank(id: string): number
		return RANK[Units.byId[id].rarity]
	end
	local function join(unitId: string)
		local helpers = 0
		for _, id in wanted do
			helpers += if sustains(id) then 1 else 0
		end
		local weakest: number? = nil
		for i, id in wanted do
			local needed = sustains(id) and helpers == 1 and not sustains(unitId)
			if not needed and (weakest == nil or rank(id) < rank(wanted[weakest])) then
				weakest = i
			end
		end
		if weakest and rank(unitId) > rank(wanted[weakest]) then
			wanted[weakest] = unitId
		end
	end

	-- Puts the team in the order with its n-th longest opening chain.
	local function arrange(n: number)
		local ways: { { order: { number }, hits: number } } = {}
		for a = 1, 4 do
			for b = 1, 4 do
				for c = 1, 4 do
					if a ~= b and b ~= c and a ~= c then
						local order = { a, b, c, 10 - a - b - c }
						local units = {}
						for i, from in order do
							units[i] = Snapshot.fromProfile(p, team()[from])
						end
						local play = TeamChain.best(units)
						table.insert(ways, { order = order, hits = if play and #play.links > 0 then play.hits else 0 })
					end
				end
			end
		end
		table.sort(ways, function(x, y)
			return if x.hits == y.hits then table.concat(x.order) < table.concat(y.order) else x.hits > y.hits
		end)
		local before, goals = table.clone(team()), table.clone(wanted)
		for i, from in ways[(n - 1) % #ways + 1].order do
			team()[i], wanted[i] = before[from], goals[from]
		end
	end

	local function swap()
		local changed = false
		for i, id in wanted do
			local old = team()[i]
			if id ~= old then
				-- Without gear: that moves over.
				local bare = { weapon = "-", charm = "-" }
				if Snapshot.unitPower(p, id, bare) >= Snapshot.unitPower(p, old, bare) then
					for _, slot in { "WEAPON", "CHARM" } do
						run("Gear.unequip", { unitId = old, slot = slot })
					end
					team()[i] = id
					changed = true
				end
			end
		end
		if changed then
			arrange(1)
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

	-- Somebody from the bench for one fight: a tank if there is none, or the strongest.
	-- They take the gear of the weakest who doesn't heal or guard, until `back`.
	local standIn: { id: string, instead: string }? = nil
	local function back()
		local i = if standIn then table.find(team(), standIn.id) else nil
		if standIn and i then
			for _, slot in { "WEAPON", "CHARM" } do
				run("Gear.unequip", { unitId = standIn.id, slot = slot })
			end
			team()[i] = standIn.instead
		end
		standIn = nil
	end
	local function reserve()
		local out, tank = 1, false
		local function strength(id: string): number
			return Snapshot.unitPower(p, id, { weapon = "-", charm = "-" })
		end
		for i, id in team() do
			tank = tank or Units.byId[id].role == "TANK"
			if sustains(team()[out]) or (not sustains(id) and strength(id) < strength(team()[out])) then
				out = i
			end
		end
		local best: string?, most = nil, strength(team()[out]) * 0.6
		for _, id in Units.roster do
			if p.roster[id] and not table.find(team(), id) then
				local worth = strength(id) * (if not tank and Units.byId[id].role == "TANK" then 2 else 1)
				if worth > most then
					best, most = id, worth
				end
			end
		end
		if best then
			for _, slot in { "WEAPON", "CHARM" } do
				run("Gear.unequip", { unitId = team()[out], slot = slot })
			end
			standIn = { id = best, instead = team()[out] }
			team()[out] = best
			run("Gear.equipBest", { unitId = best })
		end
	end

	-- Gear the team has no use for becomes ore.
	local function salvage()
		local worn, spare = {}, {}
		for _, unit in p.roster do
			worn[unit.weapon or ""], worn[unit.charm or ""] = true, true
		end
		for uid, item in p.gear do
			if not worn[uid] and item.level == 0 and table.find(JUNK, Gear.byId[item.defId].quality) then
				table.insert(spare, uid)
			end
		end
		if #spare > 8 then
			run("Gear.salvage", { uids = table.move(spare, 1, math.min(#spare, 50), 1, {}) })
		end
	end

	-- A Legendary item is weaker at +0 than a finished Epic one: this finds one
	-- in the bag that is worth working on until it is worn.
	local function nextLegendary(): string?
		local missing: { [string]: boolean } = {}
		local worn: { [string]: boolean } = {}
		for _, id in team() do
			for _, uid in gearOf(id) do
				worn[uid] = true
				local def = Gear.byId[p.gear[uid].defId]
				if TOP[def.quality] == nil then
					missing[def.slot] = true
				end
			end
		end
		local best: string? = nil
		for _, uid in Table.sortedKeys(p.gear) do
			local item = p.gear[uid]
			local def = Gear.byId[item.defId]
			if TOP[def.quality] and not worn[uid] and missing[def.slot] then
				if best == nil or item.level > p.gear[best].level then
					best = uid
				end
			end
		end
		return best
	end

	-- Best gear, awakenings and gear levels first: they cost little for what they
	-- give. Then levels, one each in turn. The bench gets what the team can't use.
	local function upgrade()
		swap()
		for _, id in team() do
			run("Gear.equipBest", { unitId = id })
		end
		for _, id in wanted do
			while Upgrades.canAwaken(p, id) do
				run("Roster.awaken", { unitId = id })
			end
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
			if lowest and p.gear[lowest].level == Economy.GEAR_MAX_LEVEL then
				lowest = nextLegendary()
			end
			if not lowest or not run("Gear.upgrade", { uid = lowest }).ok then
				break
			end
		end
		if Ftue.unlocked(p, "CRESTS") then
			for i, id in team() do
				if not p.roster[id].crest then
					run("Crests.choose", { unitId = id, crestId = if i == 1 then "bear" else "tiger" })
				end
				-- Only with gear done: a crest costs more for what it gives.
				local gear, done = gearOf(id), true
				for _, uid in gear do
					done = done and p.gear[uid].level == Economy.GEAR_MAX_LEVEL
				end
				while done and #gear == 2 and run("Crests.raise", { unitId = id }).ok do
				end
			end
		end
		local cap = Upgrades.levelCap(p)
		while true do
			local lowest = wanted[1]
			for _, id in wanted do
				lowest = if p.roster[id].level < p.roster[lowest].level then id else lowest
			end
			if not run("Roster.levelUp", { unitId = lowest, levels = 1 }).ok then
				break
			end
		end
		local levels, plus, legendary = cap, Economy.GEAR_MAX_LEVEL, true
		local awake = #Economy.AWAKEN
		for _, id in team() do
			levels = math.min(levels, p.roster[id].level)
			awake = math.min(awake, p.roster[id].awakening)
			local gear = gearOf(id)
			plus = if #gear < 2 then 0 else plus
			for _, uid in gear do
				plus = math.min(plus, p.gear[uid].level)
				legendary = legendary and TOP[Gear.byId[p.gear[uid].defId].quality] == true
			end
		end
		for goal = 30, 80, 10 do
			if levels >= goal then
				reached(`team level {goal}`)
			end
		end
		if levels == cap then
			for _, id in Units.roster do
				if p.roster[id] and p.roster[id].level < cap then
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
		if legendary and plus > 0 then
			reached("team all Legendary")
			if plus == Economy.GEAR_MAX_LEVEL then
				reached("... at +10")
			end
		end
		for goal = 3, #Economy.AWAKEN do
			if awake >= goal then
				reached(`team awakened {goal}`)
			end
		end
	end

	local function got(unitId: string)
		reached(Units.byId[unitId].rarity)
		if not table.find(wanted, unitId) then
			join(unitId)
		end
		if not cohort.noGrades and Upgrades.copies(p, unitId) > 0 and p.roster[unitId].grade < Economy.GRADE_MAX then
			run("Roster.useCopy", { unitId = unitId })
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
				if Stages.chestReady(p, chapter.id, chapter.hard) then
					for _, chest in chapter.chests do
						run("Stages.claimChest", { chapter = chapter.id, stars = chest.stars, hard = chapter.hard })
					end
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

	-- The Den's rarest that can be had, and the best one comes along. Never fused.
	local function pets()
		local offers = Pets.den(p, ctx).offers
		while Pets.canHatch(p, ctx) do
			for i = #offers, 1, -1 do
				run("Pets.hatch", { petId = offers[i].petId })
			end
			offers = Pets.den(p, ctx).offers
		end
		local best: string? = nil
		for _, uid in Pets.list(p) do
			local function worth(id: string): number
				return RANK[PetData.byId[p.pets.owned[id].petId].rarity]
			end
			if best == nil or worth(uid) > worth(best) then
				best = uid
			end
		end
		if best then
			run("Pets.equip", { uid = best })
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
			team = table.clone(team()),
		})
		battles += 1
		losses += if out.won then 0 else 1
		back()
		claimAll()
		upgrade()
		salvage()
		if out.won then
			pets()
		end
		return out.won
	end

	-- What this player would do next.
	-- A new stage that beat them twice today can wait for tomorrow or for a stronger
	-- team. Every new go is in another order.
	local lost: { [string]: number } = {} -- stage -> team power it was too hard for
	local triedOn: { [string]: number } = {} -- stage -> the last day it was tried
	local second: { [string]: boolean } = {}
	local goes: { [string]: number } = {}
	local tries: { [string]: number } = {} -- goes at the stars that are missing
	local function nextBattle(turn: number): string
		local power = Snapshot.teamPower(p, team())
		local function ready(stageId: string?): boolean
			return stageId ~= nil and power > (lost[stageId] or 0) * 1.03
		end
		local function again(stageId: string?): boolean
			return ready(stageId) or stageId ~= nil and triedOn[stageId] ~= day
		end
		local push = Stages.nextStory(p)
		if again(push) then
			return push :: string
		end
		for _, chapter in StageData.hard do
			local stageId = Stages.nextIn(p, chapter)
			if stageId and Stages.unlocked(p, StageData.get(stageId) :: StageData.StageDef) then
				if again(stageId) and power >= (StageData.get(stageId :: string) :: StageData.StageDef).power * 0.9 then
					return stageId :: string
				end
			end
		end
		if turn % 2 == 0 then
			for _, book in { StageData.chapters, StageData.hard } do
				for _, chapter in book do
					for _, stageId in chapter.stages do
						local stars = Stages.stars(p, stageId)
						if stars > 0 and stars < 3 and (tries[stageId] or 0) < 3 and ready(stageId) then
							return stageId
						end
					end
				end
			end
		end
		if Stages.wavesOpen(p) then
			local starts = Stages.waveStarts(p)
			local wave = `wave-{starts[#starts]}`
			if ready(wave) then
				return wave
			end
		end
		-- Nothing new in reach: again what pays best.
		local best, bestGold = StageData.chapters[1].stages[1], 0
		for _, book in { StageData.chapters, StageData.hard } do
			for _, chapter in book do
				local first = chapter.stages[1]
				local gold = ((StageData.get(first) :: any).reward.resources).GOLD
				if Stages.stars(p, first) > 0 and gold > bestGold then
					best, bestGold = first, gold
				end
			end
		end
		return best
	end

	local function play(count: number)
		for turn = 1, count do
			local stageId = nextBattle(turn)
			local stage = StageData.get(stageId) :: StageData.StageDef
			local before = Stages.stars(p, stageId)
			if stage.kind == "STORY" and before > 0 then
				tries[stageId] = (tries[stageId] or 0) + 1
			end
			if stage.kind == "STORY" and before == 0 and goes[stageId] then
				if goes[stageId] >= STUBBORN and goes[stageId] % 2 == 0 then
					reserve()
				end
				arrange(goes[stageId] // 2 + 1)
			end
			triedOn[stageId] = day
			local won = battle(stageId)
			if stage.kind == "STORY" and before == 0 and not won then
				goes[stageId] = (goes[stageId] or 0) + 1
			end
			if stage.kind == "STORY" and before == 0 and not won and not second[stageId] then
				second[stageId] = true -- once more at once
			elseif not won or (stage.kind == "STORY" and Stages.stars(p, stageId) == before) then
				lost[stageId], second[stageId] = Snapshot.teamPower(p, team()), nil
				arrange(1)
			end
			for i, chapter in StageData.chapters do
				if not Stages.nextIn(p, chapter) then
					reached("chapter " .. i)
				end
				if not Stages.nextIn(p, StageData.hard[i]) then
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

	local diary: { Day } = {}
	local function write()
		local entry: Day = {
			story = 0,
			hard = 0,
			stars = 0,
			waves = p.waves.best,
			power = Snapshot.teamPower(p, team()),
			next = Stages.nextStory(p) or "-",
			lost = losses,
			team = table.concat(team(), " "),
		}
		for stageId, stars in p.story.stars do
			entry.stars += stars
			if string.sub(stageId, 1, 1) == "h" then
				entry.hard += 1
			else
				entry.story += 1
			end
		end
		table.insert(diary, entry)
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
	write()
	while day < DAYS do
		ctx.now += Calendar.DAY
		day += 1
		startDay()
		play(BATTLES_PER_DAY)
		endDay()
		write()
		if table.find(SAMPLED, day) then
			table.insert(rows, report())
		end
	end
	for what, on in first do
		rows[#rows]["first " .. what] = on
	end
	return rows, sources, diary
end

-- A child: plays one player and prints everything as JSON.
if process.args[1] == "player" then
	local rows, sources, diary =
		newPlayer(COHORTS[tonumber(process.args[4]) :: number], tonumber(process.args[5]) :: number)
	print(serde.encode("json", { rows = rows, sources = sources, diary = diary }))
	process.exit(0)
end

local function playAll(cohort: number): { any }
	local out: { any }, started, done = {}, 0, 0
	local failed: string? = nil
	for _ = 1, math.min(AT_ONCE, PLAYERS) do
		task.spawn(function()
			while started < PLAYERS do
				started += 1
				local i = started
				local args = { "run", "tools/economy_sim", "player", tostring(BATTLES_PER_DAY), tostring(DAYS) }
				table.insert(args, tostring(cohort))
				table.insert(args, tostring(i))
				local ran, result: any = pcall(process.exec, "lune", args)
				if not ran or not result.ok then
					failed = if ran then result.stderr else `{result} (is lune on the PATH?)`
					return
				end
				out[i] = serde.decode("json", result.stdout)
				done += 1
			end
		end)
	end
	while done < PLAYERS do
		task.wait(0.05)
		assert(not failed, failed)
	end
	return out
end

-- The longest row of days in which nothing `of` counts went up, and how many such
-- days there were in all, until the story was won or the time was over.
local function wait(diary: { Day }, of: (Day) -> number): (number, number)
	local longest, streak, all = 0, 0, 0
	for i = 2, #diary do
		if diary[i - 1].next == "-" then
			break
		elseif of(diary[i]) > of(diary[i - 1]) then
			streak = 0
		else
			streak += 1
			all += 1
			longest = math.max(longest, streak)
		end
	end
	return longest, all
end

local function average(all: { Row }, key: string): number
	local total = 0
	for _, row in all do
		total += row[key] or 0
	end
	return total / #all
end

print(`{PLAYERS} players each, {BATTLES_PER_DAY} battles a day. Averages since the start; targets for free players.`)
for which, cohort in COHORTS do
	if ONLY and not string.find(cohort.name, ONLY, 1, true) then
		continue
	end
	local days: { { Row } } = {}
	local sources: { Row } = {}
	local played = playAll(which)
	for i, player in played do
		for when, row in player.rows do
			days[when] = days[when] or {}
			days[when][i] = row
		end
		sources[i] = player.sources
	end
	print("")
	print(`== {cohort.name}`)
	for when, target in TARGETS do
		if not days[when] then
			break
		end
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
	print(`Days until the first (one number for each player, - for not within {DAYS} days):`)
	local last = days[#days]
	local function when(what: string, goal: string?)
		local words, sorted = {}, {}
		for i, row in last do
			sorted[i] = row["first " .. what] or 999
			table.insert(words, tostring(row["first " .. what] or "-"))
		end
		table.sort(sorted)
		local middle = (sorted[(#sorted + 1) // 2] + sorted[#sorted // 2 + 1]) / 2
		table.insert(words, if middle < 999 then `| median {middle}` else "| median -")
		print(string.format("  %-16s %-14s %s", what, table.concat(words, "  "), if goal then `({goal})` else ""))
	end
	for id in StageData.chapters do
		when(`chapter {id}`, CHAPTER_DAYS[id])
	end
	print("Until the story is won, longest row of days without (and how many such days in all):")
	local function waits(what: string, of: (Day) -> number)
		local words = {}
		for _, player in played do
			table.insert(words, string.format("%d (%d)", wait(player.diary, of)))
		end
		print(string.format("  %-31s %s", what, table.concat(words, "  ")))
	end
	waits("a new story stage", function(day)
		return day.story
	end)
	waits("a new stage, Hard Mode too", function(day)
		return day.story + day.hard
	end)
	waits("anything new: stage, star, wave", function(day)
		return day.story + day.hard + day.stars + day.waves
	end)
	print("When what was won:")
	for id in StageData.hard do
		when(`chapter {id} Hard`)
	end
	for _, what in { "LEGENDARY", "MYTHIC", "team gear +5", "team gear +10", "team all Legendary", "... at +10" } do
		when(what)
	end
	for level = 30, 80, 10 do
		when(`team level {level}`)
	end
	for tier = 3, #Economy.AWAKEN do
		when(`team awakened {tier}`)
	end
	if cohort.name == "FREE" then
		print(`Where it comes from in {DAYS} days:`)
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
	if TRACE then
		for i, player in played do
			print(`Player {i}:`)
			for day, d in player.diary do
				local line =
					"  day %2d  power %5d  at %-6s (%s)  +%d story, %d hard, wave %d, %d stars, %d lost so far  %s"
				local stage = StageData.get(d.next)
				local before = player.diary[day - 1] or { story = 0, hard = 0 }
				local asks = if stage then tostring(stage.power) else "-"
				print(
					string.format(
						line,
						day,
						d.power,
						d.next,
						asks,
						d.story - before.story,
						d.hard - before.hard,
						d.waves,
						d.stars,
						d.lost,
						d.team
					)
				)
			end
		end
	end
end
