--!strict
-- Live content rules: schedules, budgets, ids that exist, and no gems or paid
-- power where they don't belong.

local Arena = require("../../src/shared/Data/Arena")
local Calendar = require("../../src/shared/Meta/Calendar")
local Chapters = require("../../src/shared/Data/Cosmetics/Chapters")
local CheckIn = require("../../src/shared/Data/CheckIn")
local Codes = require("../../src/server/DataPrivate/Codes")
local Codex = require("../../src/shared/Data/Codex")
local Cosmetics = require("../../src/shared/Data/Cosmetics")
local Earned = require("../../src/shared/Data/Cosmetics/Earned")
local Economy = require("../../src/shared/Data/Economy")
local Events = require("../../src/shared/Data/Events")
local Festivals = require("../../src/shared/Data/Cosmetics/Festivals")
local Gear = require("../../src/shared/Data/Gear")
local Guilds = require("../../src/shared/Data/Guilds")
local HeroStories = require("../../src/shared/Data/HeroStories")
local HeroTitles = require("../../src/shared/Data/Cosmetics/HeroTitles")
local Ladder = require("../lib/Ladder")
local Products = require("../../src/shared/Data/Products")
local Quests = require("../../src/shared/Data/Quests")
local Raids = require("../../src/shared/Data/Raids")
local Seasons = require("../../src/shared/Data/Seasons")
local Stages = require("../../src/shared/Data/Stages")
local TownTitles = require("../../src/shared/Data/Cosmetics/TownTitles")
local Townsfolk = require("../../src/shared/Data/Townsfolk")
local Trials = require("../../src/shared/Data/Trials")
local Units = require("../../src/shared/Data/Units")

-- Every reward in the live content, with a name for error messages.
local function rewards(): { { where: string, reward: any } }
	local out = {}
	local function add(where: string, reward: any?)
		if reward then
			table.insert(out, { where = where, reward = reward })
		end
	end
	for id, task in Quests.tasks do
		add(id, task.reward)
	end
	add("daily_track", Quests.DAILY_TRACK.reward)
	add("weekly_track", Quests.WEEKLY_TRACK.reward)
	for _, def in Quests.achievements do
		for _, tier in def.tiers do
			add(`{def.id}_{tier.target}`, tier.reward)
		end
	end
	for _, def in CheckIn.NEWCOMER do
		add(`check-in {def.day}`, def.reward)
	end
	for i, cycle in CheckIn.VETERAN do
		for _, def in cycle do
			add(`veteran {i} {def.day}`, def.reward)
			add(`veteran {i} {def.day} again`, def.again)
		end
	end
	for _, event in Events.list do
		for _, stage in event.stages do
			add(`{event.id} {stage.name}`, stage.firstClear)
		end
		for _, quest in event.quests do
			add(`{event.id} {quest.id}`, quest.reward)
		end
		for _, item in event.shop do
			add(`{event.id} {item.id}`, item.reward)
		end
	end
	for _, season in Seasons.list do
		for i, tier in season.tiers do
			add(`{season.id} free {i}`, tier.free)
			add(`{season.id} paid {i}`, tier.paid)
		end
	end
	for level, def in Guilds.BOSS do
		add(`guild boss {level}`, def.reward)
	end
	add("guild at the last level", { cosmetics = { Guilds.TOP_FRAME } })
	for _, code in Codes.list do
		add(`code {code.id}`, code.reward)
	end
	for _, tier in Arena.TIERS do
		add(`arena {tier.id}`, tier.reward)
	end
	add("arena week", Arena.WEEKLY_REWARD)
	for _, difficulty in Raids.DIFFICULTIES do
		add(`raid {difficulty.id}`, difficulty.reward)
		add(`raid {difficulty.id} win`, difficulty.kill)
		add(`raid {difficulty.id} week`, difficulty.weekly)
	end
	for _, boss in Raids.BOSSES do
		for _, quality in Gear.ITEM_QUALITIES do
			local defId = Gear.itemId(boss.item, quality)
			add(`raid {boss.id}`, { gear = { { defId = defId, secondary = Gear.secondary(defId) } } })
		end
	end
	for _, boss in Raids.BOSSES do
		add(`raid {boss.id} week`, { pets = { boss.pet }, cosmetics = { `title_{boss.id}` } })
	end
	for n = 1, 200 do
		-- (Its gems are counted with the stages', in content/economy.)
		local first: any = Stages.wave(n).firstClear or {}
		add(`wave {n}`, { gear = first.gear, pets = first.pets, cosmetics = first.cosmetics })
	end
	for _, set in Trials.sets do
		add(`trials {set.name}`, set.all)
	end
	for _, goal in Codex.goals do
		add(`codex {goal.id}`, goal.reward)
	end
	for id, errand in Townsfolk.errands do
		add(`errand {id}`, errand.reward)
	end
	for _, hero in HeroStories.order do
		for i, episode in HeroStories.byId[hero].episodes do
			add(`hero story {hero} {i}`, episode.reward)
		end
	end
	return out
end

local function gems(reward: any): number
	return if reward.resources then reward.resources.FREE_GEMS or 0 else 0
end

return function(t)
	t.describe("Live content", function()
		t.it("pays only things that exist, in whole amounts", function()
			for _, entry in rewards() do
				local reward = entry.reward
				for resource, amount in reward.resources or {} do
					assert(table.find(Economy.RESOURCES, resource), `{entry.where}: resource {resource}`)
					assert(amount > 0 and amount % 1 == 0, `{entry.where}: amount {amount}`)
				end
				for _, id in reward.cosmetics or {} do
					assert(Cosmetics.byId[id], `{entry.where}: cosmetic {id}`)
				end
				for _, item in reward.gear or {} do
					assert(Gear.byId[item.defId], `{entry.where}: gear {item.defId}`)
					assert(
						table.find(Gear.legalSecondaries(item.defId), item.secondary or Gear.secondary(item.defId)),
						`{entry.where}: secondary`
					)
				end
			end
		end)

		t.it("keeps gems to check-in, the quest tracks, the Arena, raids, trials, hero stories and codes", function()
			for _, entry in rewards() do
				local where = entry.where
				local elsewhere = string.find(where, "^code ")
					or string.find(where, "^arena ")
					or string.find(where, "^trials ")
					or string.find(where, "^hero story [%l_]+ 3$")
					or string.find(where, "^raid %u+ week$")
				if gems(entry.reward) > 0 and not elsewhere then
					t.expect(where == "weekly_track" or where == "daily_track").toBe(true)
				end
			end
			local daily = Economy.CHECK_IN_GEMS + gems(Quests.DAILY_TRACK.reward)
			t.expect(7 * daily + gems(Quests.WEEKLY_TRACK.reward)).toBe(1650)
			for _, code in Codes.list do
				assert(gems(code.reward) <= Economy.CODE_GEMS_PER_28_DAYS, code.id)
				t.expect(Codes.find(` {string.lower(code.id)} `)).toBe(code)
			end
		end)

		t.it("builds every quest set from 5 different counters", function()
			for _, sets in { Quests.DAILY_SETS, Quests.WEEKLY_SETS } do
				for _, beforeWaves in { false, true } do
					for i, set in sets do
						local seen = {}
						for _, id in set do
							local task = Quests.tasks[id]
							if beforeWaves and task.beforeWaves then
								task = Quests.tasks[task.beforeWaves]
							end
							assert(not seen[task.counter], `set {i}: {task.counter} twice`)
							seen[task.counter] = true
							if beforeWaves then
								assert(task.counter ~= "WAVES_CLEARED", `set {i}: {id} needs waves`)
							end
						end
						t.expect(#set).toBe(5)
					end
				end
			end
			t.expect(#Quests.DAILY_SETS).toBe(10)
			t.expect(#Quests.WEEKLY_SETS).toBe(6)
		end)

		t.it("has an ordinary quest for a closed mode that no other quest of the set repeats", function()
			local count = 0
			for i, set in Quests.DAILY_SETS do
				for _, id in set do
					local mode = Quests.tasks[id].mode
					if not mode then
						assert(id ~= "d_no_chain_1", `set {i} asks for a win without chases`)
						continue
					end
					count += 1
					local plain = Quests.tasks[mode.instead]
					assert(not plain.mode and not plain.beforeWaves, id)
					for _, other in set do
						assert(Quests.tasks[other].counter ~= plain.counter, `set {i}: {plain.counter} twice`)
					end
				end
			end
			t.expect(count).toBe(3)
		end)

		t.it("never opens a code after its last day", function()
			for _, code in Codes.list do
				if code.firstDay then
					local first, last = Calendar.utc(unpack(code.firstDay)), Calendar.utc(unpack(code.lastDay))
					assert(first < last, code.id)
				end
			end
		end)

		t.it("keeps 30 looks or more on sale for the rotating shop", function()
			local count = 0
			for _ in Products.byCosmetic do
				count += 1
			end
			assert(count >= 30, `only {count}`)
		end)

		t.it("has a title, a frame and a recolor for the chests of chapters 3 to 10", function()
			local kinds: { [string]: { [string]: number } } = {}
			for _, def in Chapters do
				local chapter = string.match(def.source, "^Chapter (%d+) star chest$")
				assert(chapter, `{def.id}: {def.source}`)
				kinds[chapter] = kinds[chapter] or {}
				kinds[chapter][def.kind] = (kinds[chapter][def.kind] or 0) + 1
			end
			for chapter = 3, 10 do
				t.expect(kinds[tostring(chapter)]).toEqual({ TITLE = 1, FRAME = 1, SKIN = 1 })
			end
			for _, entry in rewards() do -- they belong to the story alone
				for _, id in entry.reward.cosmetics or {} do
					assert(not string.find(Cosmetics.byId[id].source, "^Chapter %d+ star"), `{entry.where}: {id}`)
				end
			end
		end)

		t.it("has achievements that go up and can be reached", function()
			for _, def in Quests.achievements do
				for i = 2, #def.tiers do
					assert(def.tiers[i].target > def.tiers[i - 1].target, def.id)
				end
				if def.counter == "UNITS_OWNED" then
					local last = def.tiers[#def.tiers].target
					assert(last <= #Units.roster, "more units than exist")
					assert(last > #Units.roster - 4, "a goal is missing for the newest units")
				elseif def.counter == "HERO_STORIES" then
					assert(def.tiers[#def.tiers].target <= #HeroStories.order, "more stories than exist")
				end
			end
		end)

		t.it("gives every earned cosmetic a source, and every source a real cosmetic", function()
			local given: { [string]: boolean } = {}
			for _, entry in rewards() do
				for _, id in entry.reward.cosmetics or {} do
					given[id] = true
				end
			end
			for _, chapter in Stages.chapters do
				for _, chest in chapter.chests do
					for _, id in chest.reward.cosmetics or {} do
						assert(Cosmetics.byId[id], id)
						given[id] = true
					end
				end
			end
			local all = table.clone(Earned)
			table.move(Festivals, 1, #Festivals, #all + 1, all)
			table.move(HeroTitles, 1, #HeroTitles, #all + 1, all)
			table.move(TownTitles, 1, #TownTitles, #all + 1, all)
			for _, def in all do
				assert(given[def.id], `{def.id} can't be earned anywhere`)
				assert(#def.name <= 24 and #def.text > 0, def.id)
				if def.kind == "SKIN" then
					assert(table.find(Units.roster, def.unitId), def.id)
					assert(def.tier == "RECOLOR" or (def.color and def.color2), `{def.id}: no glow`)
				elseif def.kind == "FINISHER_SOUND" then
					assert(def.sound, def.id)
				else
					assert(def.color, def.id)
				end
			end
		end)
	end)

	t.describe("Events", function()
		t.it("fill a year, and none has run before anyone could play", function()
			assert(#Events.list >= 10, "too few events")
			for _, def in Events.list do
				assert(def.startsAt >= Calendar.utc(2027, 3, 1), `{def.id} starts too early`)
				t.expect(string.sub(def.id, -4)).toBe(tostring(os.date("!*t", def.startsAt).year))
			end
		end)

		t.it("run one at a time, shop week included", function()
			for i, def in Events.list do
				t.expect(def.endsAt - def.startsAt).toBe(14 * Calendar.DAY)
				if i > 1 then
					assert(def.startsAt >= Events.list[i - 1].endsAt + Events.GRACE, `{def.id} starts too early`)
				end
			end
		end)

		t.it("follow the blueprint", function()
			for _, def in Events.list do
				t.expect(#def.stages).toBe(5)
				assert(#def.shop <= 8, `{def.id}: the shop has room for 8`)
				local seen: { [string]: boolean } = {}
				local hasHeadliner = false
				for _, item in def.shop do
					assert(not seen[item.id], item.id)
					seen[item.id] = true
					assert(item.stock >= 1 and item.cost >= 1 and not item.reward.eventTokens, item.id)
					if item.id == def.headliner then
						hasHeadliner = true
						local skin = Cosmetics.byId[(item.reward.cosmetics :: { string })[1]]
						t.expect(skin.kind).toBe("SKIN")
						t.expect(skin.tier).toBe("RECOLOR")
					end
				end
				t.expect(hasHeadliner).toBe(true)
			end
		end)

		t.it("let a relaxed player earn the headliner", function()
			for _, def in Events.list do
				-- Half the quests, every first clear, and 30 wins on stage 3.
				local tokens = 30 * def.stages[3].tokens
				for _, stage in def.stages do
					tokens += stage.firstClear.eventTokens or 0
				end
				for i = 1, #def.quests, 2 do
					tokens += def.quests[i].reward.eventTokens or 0
				end
				local cost = 0
				for _, item in def.shop do
					if item.id == def.headliner then
						cost = item.cost
					end
				end
				assert(tokens >= cost, `{def.id}: {tokens} of {cost}`)
			end
		end)

		t.it("are fair at the recommended power, and get harder", function()
			for _, def in Events.list do
				local last = 0
				for i, stage in def.stages do
					assert(stage.power > last, `{def.id} {i}: power doesn't rise`)
					last = stage.power
					local step = Ladder.stepFor(Ladder.CREW, stage.power)
					assert(step <= Economy.LEVEL_CAP_START, `{def.id} {i}`)
					local fight = { kind = "EVENT", enemies = stage.enemies }
					local rate = Ladder.play(Ladder.team(Ladder.CREW, step), fight, 20).win
					assert(rate >= 0.7, `{def.id} {i}: won {rate} on Auto at step {step}`)
				end
			end
		end)
	end)

	t.describe("Seasons", function()
		t.it("each like some quests that really come up", function()
			assert(#Seasons.list >= 8, "too few seasons")
			local asked: { [string]: boolean } = {}
			for _, sets in { Quests.DAILY_SETS, Quests.WEEKLY_SETS } do
				for _, set in sets do
					for _, id in set do
						asked[Quests.tasks[id].counter] = true
					end
				end
			end
			for _, def in Seasons.list do
				assert(def.startsAt >= Calendar.utc(2027, 3, 1), `{def.id} starts too early`)
				assert(#def.focusText > 0 and #def.focusText <= 30, def.id)
				for _, counter in def.focus do
					assert(asked[counter], `{def.id}: no quest counts {counter}`)
				end
			end
		end)

		t.it("run 28 days from a Monday with 7 days of rest", function()
			for i, def in Seasons.list do
				t.expect(def.endsAt - def.startsAt).toBe(28 * Calendar.DAY)
				t.expect(Calendar.nextWeek(def.startsAt - 1)).toBe(def.startsAt)
				t.expect(#def.tiers).toBe(Seasons.TIERS)
				if i > 1 then
					t.expect(def.startsAt - Seasons.list[i - 1].endsAt).toBe(7 * Calendar.DAY)
				end
			end
		end)

		t.it("sell looks only, and give a frame and one recolor for free", function()
			for _, def in Seasons.list do
				local kinds: { [string]: number } = {}
				for i, tier in def.tiers do
					for key in tier.paid :: any do
						assert(key == "cosmetics", `{def.id} paid tier {i} holds {key}`)
					end
					for _, id in tier.free.cosmetics or {} do
						local kind = Cosmetics.byId[id].kind
						kinds[kind] = (kinds[kind] or 0) + 1
					end
				end
				t.expect(kinds).toEqual({ FRAME = 1, SKIN = 1 })
			end
		end)
	end)
end
