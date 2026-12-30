--!strict
-- Stages, waves, settlement, XP boosts and the battle replay.

local Autoplay = require("../lib/Autoplay")
local BattleSim = require("../../src/shared/BattleSim")
local Boosts = require("../../src/shared/Meta/Boosts")
local Counters = require("../../src/shared/Meta/Counters")
local Drops = require("../../src/shared/Data/Drops")
local Economy = require("../../src/shared/Data/Economy")
local EventData = require("../../src/shared/Data/Events")
local Fixtures = require("../lib/MetaFixtures")
local Gear = require("../../src/shared/Data/Gear")
local Ladder = require("../lib/Ladder")
local Meta = require("../../src/shared/Meta")
local Panel = require("../lib/Panel")
local Profile = require("../../src/shared/Meta/Profile")
local Replay = require("../../src/shared/Meta/Replay")
local StageData = require("../../src/shared/Data/Stages")
local Stages = require("../../src/shared/Meta/Domains/Stages")
local Table = require("../../src/shared/Meta/Table")
local Upgrades = require("../../src/shared/Meta/Upgrades")

local STORY = StageData.chapters[1].stages

return function(t)
	local function setup(overrides: any?)
		local ctx = Fixtures.ctx(overrides)
		return Fixtures.profile(ctx), ctx
	end
	local function begin(p: any, ctx: any, stageId: string, seed: number?): any
		return (Meta.run(p, ctx, "Stages.begin", { stageId = stageId, seed = seed or 1 }))
	end
	local function settle(p: any, ctx: any, stageId: string, fields: any?): any
		local args = { stageId = stageId, won = true, maxCombo = 0, chases = 0, alliesLost = 0, rounds = 99 }
		for key, value in fields or {} do
			(args :: any)[key] = value
		end
		return (Meta.run(p, ctx, "Stages.settle", args))
	end
	local function clearChapter(p: any, id: number, stars: number?)
		for _, stageId in StageData.chapters[id].stages do
			p.story.stars[stageId] = stars or 1
		end
	end

	t.describe("Stages", function()
		t.it("can't be begun or settled by a client", function()
			local p, ctx = setup()
			for _, action in { "Stages.begin", "Stages.settle" } do
				local result: any = Meta.run(p, ctx, action, { stageId = "s1-01", seed = 1 }, true)
				t.expect(result.err).toBe("UNKNOWN_ACTION")
			end
		end)

		t.it("count what kind of win it was, in the fights quests ask about", function()
			local p, ctx = setup()
			local kinds = { "FLAWLESS_WINS", "QUICK_WINS", "BIG_COMBO_WINS", "BOSS_WINS", "EVENT_WINS" }
			local function counted(): { number }
				local out = {}
				for _, id in kinds do
					table.insert(out, Counters.get(p, "day", id :: any))
				end
				return out
			end
			settle(p, ctx, "s1-01", { alliesLost = 1, rounds = Counters.QUICK_ROUNDS + 1, maxCombo = 9 })
			t.expect(counted()).toEqual({ 0, 0, 0, 0, 0 })
			settle(p, ctx, "s1-01", { rounds = Counters.QUICK_ROUNDS, maxCombo = Counters.BIG_COMBO })
			t.expect(counted()).toEqual({ 1, 1, 1, 0, 0 })
			settle(p, ctx, "s1-01", { won = false })
			t.expect(counted()).toEqual({ 1, 1, 1, 0, 0 })
			clearChapter(p, 1)
			settle(p, ctx, "s1-10", { alliesLost = 2 })
			t.expect(counted()).toEqual({ 1, 1, 1, 1, 0 })
			ctx.now = EventData.list[1].startsAt
			ctx.flags.EVENTS = true
			Meta.refresh(p, ctx)
			settle(p, ctx, "event-1", { alliesLost = 2 })
			t.expect(counted()).toEqual({ 0, 0, 0, 0, 1 })
		end)

		t.it("open one after another, then the next chapter and the waves", function()
			local p, ctx = setup()
			t.expect(begin(p, ctx, "s1-01").ok).toBe(true)
			t.expect(begin(p, ctx, "s1-02").err).toBe("STAGE_LOCKED")
			t.expect(begin(p, ctx, "wave-1").err).toBe("STAGE_LOCKED")
			t.expect(Stages.nextStory(p)).toBe("s1-01")
			settle(p, ctx, "s1-01")
			t.expect(begin(p, ctx, "s1-02").ok).toBe(true)
			t.expect(begin(p, ctx, "s2-01").err).toBe("STAGE_LOCKED")
			clearChapter(p, 1)
			t.expect(begin(p, ctx, "wave-1").ok).toBe(true)
			t.expect(begin(p, ctx, "s2-01").ok).toBe(true)
			t.expect(begin(p, ctx, "s2-02").err).toBe("STAGE_LOCKED")
			t.expect(Stages.nextStory(p)).toBe("s2-01")
			for id = 2, #StageData.chapters do
				t.expect(Stages.nextStory(p)).toBe(string.format("s%d-01", id))
				clearChapter(p, id)
			end
			t.expect(Stages.nextStory(p)).toBe(nil)
			for _, id in
				{
					"",
					"s1-11",
					"s11-01",
					"h1-11",
					"h11-01",
					"wave-0",
					"wave-01",
					"wave--1",
					"wave-1.5",
					"wave-99999",
					"wave-x",
				}
			do
				t.expect(begin(p, ctx, id).err).toBe("UNKNOWN_STAGE")
			end
		end)

		t.it("need a team, except the prologue, which brings its own", function()
			local p, ctx = setup()
			p.teams.presets[1].slots = { "", "", "", "" }
			t.expect(begin(p, ctx, "s1-01").err).toBe("EMPTY_TEAM")
			local ticket = begin(p, ctx, "prologue").data
			t.expect(#ticket.teamA).toBe(4)
			local out: any = Replay.run(ticket, Autoplay(ticket))
			t.expect(out.won).toBe(true)
			local before = Table.clone(p)
			t.expect(settle(p, ctx, "prologue").ok).toBe(true)
			t.expect(p.wallet).toEqual(before.wallet)
			t.expect(p.counters.life).toEqual(before.counters.life)
		end)

		t.it("close up empty slots", function()
			local p, ctx = setup()
			p.teams.presets[1].slots = { "", "crimson_crow", "", "yellow_flash" }
			local ticket = begin(p, ctx, "s1-01").data
			t.expect(#ticket.teamA).toBe(2)
			t.expect(ticket.teamA[1].defId).toBe("crimson_crow")
		end)

		t.it("pay the first clear once and every win after that the same", function()
			local p, ctx = setup()
			local first = settle(p, ctx, "s1-05")
			t.expect(first.data.firstClear).toBe(true)
			t.expect(p.wallet.FREE_GEMS).toBe(100)
			local gold = p.wallet.GOLD
			local again = settle(p, ctx, "s1-05")
			t.expect(again.data.firstClear).toBe(false)
			t.expect(p.wallet.FREE_GEMS).toBe(100)
			t.expect(p.wallet.GOLD - gold).toBe(Economy.STORY_REPEAT.GOLD)
			t.expect(settle(p, ctx, "s1-06", { won = false }).data.granted).toBe(nil)
			t.expect(p.wallet.GOLD - gold).toBe(Economy.STORY_REPEAT.GOLD)
		end)

		t.it("pay repeats in full, then half, then nothing until the next day", function()
			local p, ctx = setup()
			clearChapter(p, 1)
			p.commerce.xpHelper = { { purchaseId = "x", winsLeft = 200 } }
			local function win(stageId: string): any
				return settle(p, ctx, stageId).data
			end
			local gold = Economy.STORY_REPEAT.GOLD
			for _ = 1, Economy.REPEATS_FULL do
				t.expect(win("s1-05").granted.resources.GOLD).toBe(gold)
			end
			local late = win("s1-05")
			t.expect(late.granted.resources.GOLD).toBe(gold // 2)
			t.expect(late.share).toBe(0.5)
			for _ = Economy.REPEATS_FULL + 2, Economy.REPEATS_HALF do
				win("s1-05")
			end
			local before = p.wallet.GOLD
			t.expect(win("s1-05").share).toBe(0)
			t.expect(p.wallet.GOLD).toBe(before)
			t.expect(p.commerce.xpHelper[1].winsLeft).toBe(200 - Economy.REPEATS_FULL) -- late wins waste none
			-- Anything new still pays: a wave, a stage of the next chapter.
			t.expect(win("wave-1").granted.resources.GOLD).toBe(40)
			t.expect(win("wave-1").granted.resources.GOLD or 0).toBe(0)
			t.expect(win("s2-01").share).toBe(1)
			ctx.now += 86400
			t.expect(win("s1-05").granted.resources.GOLD).toBe(gold)
		end)

		t.it("a boss drops its item by chance, for sure in time, and never on a late repeat", function()
			local ctx = Fixtures.ctx(nil, { 0.99 }) -- never lucky
			local p = Fixtures.profile(ctx)
			local function items(stageId: string): { string }
				local out = {}
				for _, uid in settle(p, ctx, stageId).data.granted.gear do
					table.insert(out, p.gear[uid].defId)
				end
				return out
			end
			t.expect(items("s1-05")).toEqual({ "life_ring_rare" }) -- the first win's own
			for left = Drops.SURE, 2, -1 do
				t.expect(Stages.dropIn(p, "s1-05")).toBe(left)
				t.expect(items("s1-05")).toEqual({})
			end
			t.expect(Stages.dropIn(p, "s1-05")).toBe(1)
			t.expect(#items("s1-05")).toBe(1)
			t.expect(Stages.dropIn(p, "s1-05")).toBe(Drops.SURE)
			t.expect(items("s1-04")).toEqual({}) -- not a boss

			local lucky = Fixtures.ctx(nil, { 0 })
			for _ = Drops.SURE + 1, Economy.REPEATS_FULL do
				t.expect((Meta.run(p, lucky, "Stages.settle", {
					stageId = "s1-05",
					won = true,
					maxCombo = 0,
					chases = 0,
					alliesLost = 0,
					rounds = 9,
				})).data.granted.gear[1] ~= nil).toBe(true)
			end
			t.expect(items("s1-05")).toEqual({})
			t.expect(p.story.dry["s1-05"]).toBe(nil) -- and it doesn't count towards the next
		end)

		t.it("better items are rarer, and Hard Mode's are better", function()
			for id, odds in Drops.ODDS do
				local sum = 0
				for _, entry in odds do
					sum += entry.share
				end
				t.expect(sum).toBeCloseTo(1, 6)
				t.expect(Drops.quality(odds, 0)).toBe(odds[1].quality)
				t.expect(Drops.quality(odds, 0.99999)).toBe("MYTHIC")
				assert(odds[#odds].share <= 0.1, id)
			end
			for i = 3, 4 do
				t.expect(Drops.ODDS.HARD[i].share > Drops.ODDS.STORY[i].share).toBe(true)
			end
			for id = 1, 3 do
				for _, i in { 5, 10 } do
					local normal: any = StageData.get(StageData.chapters[id].stages[i])
					local hard: any = StageData.get(StageData.hard[id].stages[i])
					t.expect(hard.drop.item).toBe(normal.drop.item)
					t.expect(Gear.byId[normal.firstClear.gear[1].defId].item).toBe(normal.drop.item)
				end
			end
		end)

		t.it("keep the best stars and count only new ones", function()
			local p, ctx = setup()
			local result = settle(p, ctx, "s1-01", { alliesLost = 1 })
			t.expect(result.data.starsMet).toEqual({ true, false, false })
			t.expect(settle(p, ctx, "s1-01", { maxCombo = 10 }).data.stars).toBe(3)
			t.expect(settle(p, ctx, "s1-01", { alliesLost = 2 }).data.bestStars).toBe(3)
			t.expect(Stages.stars(p, "s1-01")).toBe(3)
			t.expect(Counters.get(p, "life", "STARS_EARNED")).toBe(3)
			t.expect(settle(p, ctx, "s1-02", { won = false, maxCombo = 99 }).data.stars).toBe(0)
			t.expect(Stages.stars(p, "s1-02")).toBe(0)
		end)

		t.it("remember which goal the second star came from", function()
			local p, ctx = setup()
			settle(p, ctx, "s1-01", { alliesLost = 1, maxCombo = 0, chases = 0, rounds = 99 })
			t.expect(p.story.goal["s1-01"]).toBe(nil)
			settle(p, ctx, "s1-01") -- nobody lost
			t.expect({ p.story.stars["s1-01"], p.story.goal["s1-01"] }).toEqual({ 2, 2 })
			local all = { alliesLost = 1, maxCombo = 99, chases = 99, rounds = 1 }
			settle(p, ctx, "s1-01", all)
			t.expect(p.story.goal["s1-01"]).toBe(3) -- the latest such win
			settle(p, ctx, "s1-01", { won = false })
			t.expect(p.story.goal["s1-01"]).toBe(3)
			all.alliesLost = 0
			settle(p, ctx, "s1-01", all)
			t.expect({ p.story.stars["s1-01"] :: any, p.story.goal["s1-01"] or "none" }).toEqual({ 3, "none" })
		end)

		t.it("tell how many repeats still pay today", function()
			local p, ctx = setup()
			local function left(): { number }
				return { Stages.repeatsLeft(p, ctx.now) }
			end
			settle(p, ctx, "s1-01")
			t.expect(left()).toEqual({ Economy.REPEATS_FULL, Economy.REPEATS_HALF - Economy.REPEATS_FULL })
			for _ = 1, Economy.REPEATS_FULL + 1 do
				settle(p, ctx, "s1-01")
			end
			t.expect(left()).toEqual({ 0, Economy.REPEATS_HALF - Economy.REPEATS_FULL - 1 })
			ctx.now += 86400 -- before the server has started the new day
			t.expect(left()[1]).toBe(Economy.REPEATS_FULL)
		end)

		t.it("count what quests read", function()
			local p, ctx = setup()
			settle(p, ctx, "s1-01", { chases = 4, maxCombo = 12 })
			settle(p, ctx, "s1-01", { chases = 0 })
			settle(p, ctx, "s1-01", { won = false, chases = 2, maxCombo = 15 })
			t.expect(Counters.get(p, "life", "BATTLES_WON")).toBe(2)
			t.expect(Counters.get(p, "life", "CHASES_TRIGGERED")).toBe(6)
			t.expect(Counters.get(p, "life", "MAX_COMBO_REACHED")).toBe(15)
			t.expect(Counters.get(p, "life", "NON_CHAIN_WINS")).toBe(1)
			t.expect(Counters.get(p, "life", "STORY_CLEARED")).toBe(2)
		end)

		t.it("the dummy only counts a team test", function()
			local p, ctx = setup()
			local ticket = begin(p, ctx, "dummy").data
			local out: any = Replay.run(ticket, Autoplay(ticket))
			t.expect(out.won).toBe(false)
			t.expect(out.alliesLost).toBe(0)
			t.expect(out.rounds).toBe(4)
			local wallet = Table.clone(p.wallet)
			settle(p, ctx, "dummy", { won = false, chases = 9, maxCombo = 30 })
			t.expect(p.wallet).toEqual(wallet)
			t.expect(Counters.get(p, "life", "TEAM_TESTED")).toBe(1)
			t.expect(Counters.get(p, "life", "CHASES_TRIGGERED")).toBe(0)
			t.expect(Counters.get(p, "life", "MAX_COMBO_REACHED")).toBe(0)
		end)

		t.it("star chests open once each, at 10, 20 and 27 stars", function()
			local p, ctx = setup()
			local function claim(chapter: number, stars: number): any
				return (Meta.run(p, ctx, "Stages.claimChest", { chapter = chapter, stars = stars }, true))
			end
			clearChapter(p, 1)
			t.expect(claim(1, 20).err).toBe("NOT_ENOUGH_STARS")
			t.expect(claim(1, 10).data.granted.resources.GOLD).toBe(200)
			t.expect(claim(1, 10).err).toBe("ALREADY_CLAIMED")
			t.expect(claim(1, 11).err).toBe("UNKNOWN_CHEST")
			t.expect(claim(2, 10).err).toBe("NOT_ENOUGH_STARS")
			t.expect(claim(11, 10).err).toBe("UNKNOWN_CHEST")
			t.expect(claim(0.5, 10).err).toBe("UNKNOWN_CHEST")
		end)
	end)

	t.describe("Hard Mode", function()
		t.it("opens with its own chapter's boss, the first one in chapter 2, one stage after another", function()
			local p, ctx = setup()
			t.expect(begin(p, ctx, "h1-01").err).toBe("STAGE_LOCKED")
			clearChapter(p, 1)
			t.expect(begin(p, ctx, "h1-01").err).toBe("STAGE_LOCKED") -- the first one takes a little longer
			p.story.stars[StageData.HARD_AFTER] = 1
			t.expect(begin(p, ctx, "h1-01").ok).toBe(true)
			t.expect(begin(p, ctx, "h1-02").err).toBe("STAGE_LOCKED")
			t.expect(begin(p, ctx, "h2-01").err).toBe("STAGE_LOCKED")
			settle(p, ctx, "h1-01")
			t.expect(begin(p, ctx, "h1-02").ok).toBe(true)
			t.expect(Stages.nextStory(p)).toBe("s2-01") -- the story goes on without it
		end)

		t.it("keeps its own stars, first wins and chests", function()
			local p, ctx = setup()
			clearChapter(p, 1, 3)
			local gold = (StageData.get("h1-01") :: any).firstClear.resources.GOLD
			local pay = (StageData.get("h1-01") :: any).reward.resources.GOLD
			t.expect(settle(p, ctx, "h1-01").data.granted.resources.GOLD).toBe(gold + pay)
			t.expect(settle(p, ctx, "h1-01").data.granted.resources.GOLD).toBe(pay)
			t.expect(Stages.stars(p, "s1-01")).toBe(3)
			t.expect(Stages.chapterStars(p, 1)).toBe(30)
			t.expect(Stages.chapterStars(p, 1, true)).toBe(2)
			local function claim(hard: boolean?): any
				return (Meta.run(p, ctx, "Stages.claimChest", { chapter = 1, stars = 10, hard = hard }, true))
			end
			t.expect(claim(true).err).toBe("NOT_ENOUGH_STARS")
			t.expect(claim().ok).toBe(true)
			for _, stageId in StageData.hard[1].stages do
				p.story.stars[stageId] = 1
			end
			t.expect(claim(true).ok).toBe(true)
			t.expect(claim(true).err).toBe("ALREADY_CLAIMED")
		end)

		t.it("is refused when switched off, but a running battle still pays", function()
			local p, ctx = setup()
			clearChapter(p, 1)
			ctx.flags.HARD_MODE = false
			t.expect(begin(p, ctx, "h1-01").err).toBe("FEATURE_OFF")
			local args = { chapter = 1, stars = 10, hard = true }
			t.expect(Meta.run(p, ctx, "Stages.claimChest", args, true).err).toBe("FEATURE_OFF")
			t.expect(settle(p, ctx, "h1-01").data.firstClear).toBe(true)
		end)

		t.it("is the same chapter, harder, with a modifier on every stage", function()
			for id, chapter in StageData.hard do
				for i, stageId in chapter.stages do
					local hard = StageData.get(stageId) :: any
					local normal = StageData.get(StageData.chapters[id].stages[i]) :: any
					t.expect(hard.name).toBe(normal.name)
					t.expect(#hard.enemies).toBe(#normal.enemies)
					t.expect(hard.power > normal.power).toBe(true)
					t.expect(hard.modifier ~= nil).toBe(true)
					t.expect(hard.reward.resources.AWAKEN_MAT > 0).toBe(true)
				end
			end
		end)
	end)

	t.describe("Infinite Waves", function()
		t.it("start from 1, from checkpoints, or right after the last win of the run", function()
			local p, ctx = setup()
			clearChapter(p, 1)
			t.expect(Stages.waveStarts(p)).toEqual({ 1 })
			for n = 1, 11 do
				t.expect(begin(p, ctx, `wave-{n}`).ok).toBe(true)
				settle(p, ctx, `wave-{n}`)
			end
			t.expect(p.waves.best).toBe(11)
			t.expect(p.waves.checkpoint).toBe(10)
			t.expect(Stages.waveStarts(p)).toEqual({ 1, 11, 12 })
			settle(p, ctx, "wave-12", { won = false })
			t.expect(Stages.waveStarts(p)).toEqual({ 1, 11 })
			t.expect(begin(p, ctx, "wave-12").err).toBe("STAGE_LOCKED")
			settle(p, ctx, "wave-1") -- farming low waves loses nothing
			t.expect(p.waves.best).toBe(11)
			t.expect(p.waves.checkpoint).toBe(10)
			t.expect(Stages.waveStarts(p)).toEqual({ 1, 2, 11 })
			t.expect(Counters.get(p, "life", "BEST_WAVE")).toBe(11)
			t.expect(Counters.get(p, "life", "WAVES_CLEARED")).toBe(12)
		end)

		t.it("pay bosses five times over, and milestones only once", function()
			local p, ctx = setup()
			clearChapter(p, 1)
			settle(p, ctx, "wave-24")
			t.expect(p.wallet.GOLD).toBe(40)
			local boss = settle(p, ctx, "wave-25")
			t.expect(boss.data.granted.resources.GOLD).toBe(200)
			t.expect(#boss.data.granted.gear).toBe(1)
			t.expect(p.wallet.FREE_GEMS).toBe(50)
			local again = settle(p, ctx, "wave-25")
			t.expect(again.data.granted.resources.GOLD).toBe(200)
			t.expect(p.wallet.FREE_GEMS).toBe(50)
		end)

		t.it("are the same for everyone, get harder, and change modifier every ten", function()
			for n = 1, 60 do
				local wave, nextWave = StageData.wave(n), StageData.wave(n + 1)
				t.expect(wave).toEqual(StageData.wave(n))
				t.expect(wave.boss).toBe(n % 5 == 0)
				t.expect(nextWave.power > wave.power).toBe(true)
				t.expect(nextWave.enemies[1].level >= wave.enemies[1].level).toBe(true)
			end
			t.expect(StageData.wave(10).modifier).toBe(nil)
			t.expect((StageData.wave(11).modifier :: any).id).toBe((StageData.wave(20).modifier :: any).id)
			t.expect((StageData.wave(11).modifier :: any).id == (StageData.wave(21).modifier :: any).id).toBe(false)
		end)
	end)

	t.describe("Event stages", function()
		t.it("pay tokens every win and the first clear once, while the event is on", function()
			local def = EventData.list[1]
			local p, ctx = setup({ now = def.startsAt })
			t.expect(begin(p, ctx, "event-1").ok).toBe(true)
			t.expect(begin(p, ctx, "event-2").err).toBe("STAGE_LOCKED")
			local first = settle(p, ctx, "event-1")
			t.expect(first.data.firstClear).toBe(true)
			local stage = def.stages[1]
			t.expect(p.event.tokens).toBe(stage.tokens + (stage.firstClear.eventTokens or 0))
			t.expect(settle(p, ctx, "event-1").data.firstClear).toBe(false)
			t.expect(p.event.tokens).toBe(2 * stage.tokens + (stage.firstClear.eventTokens or 0))
			t.expect(begin(p, ctx, "event-2").ok).toBe(true)
			ctx.now = def.endsAt
			t.expect(begin(p, ctx, "event-1").err).toBe("NO_EVENT")
		end)
	end)

	t.describe("Boosts", function()
		t.it("add up instead of multiplying, and use the oldest helper first", function()
			local p, ctx = setup({ serverXpMult = 1.5 })
			p.commerce.xpHelper = { { purchaseId = "a", winsLeft = 1 }, { purchaseId = "b", winsLeft = 5 } }
			local total, bonus = Boosts.xp(p, ctx, 50)
			t.expect(total).toBe(125)
			t.expect(bonus).toBe(75)
			t.expect(p.commerce.xpHelper).toEqual({ { purchaseId = "b", winsLeft = 5 } })
			t.expect(Boosts.helperWins(p)).toBe(5)
		end)

		t.it("apply to a win's own XP, and only to wins that pay", function()
			local p, ctx = setup()
			p.commerce.xpHelper = { { purchaseId = "a", winsLeft = 2 } }
			settle(p, ctx, "s1-01", { won = false })
			settle(p, ctx, "dummy")
			settle(p, ctx, "prologue")
			t.expect(Boosts.helperWins(p)).toBe(2)
			local result = settle(p, ctx, "s1-01")
			local first = (StageData.get("s1-01") :: any).firstClear.resources.UNIT_XP
			t.expect(result.data.xpBonus).toBe(50)
			t.expect(p.wallet.UNIT_XP).toBe(100 + first)
			t.expect(Boosts.helperWins(p)).toBe(1)
		end)
	end)

	t.describe("Replay", function()
		local function ticketAndInputs(): (any, { any })
			local p, ctx = setup()
			clearChapter(p, 1)
			local ticket = begin(p, ctx, "s1-03", 42).data
			return ticket, Autoplay(ticket)
		end

		t.it("reaches the same result every time and leaves the ticket alone", function()
			local ticket, inputs = ticketAndInputs()
			local before = Table.clone(ticket)
			local first: any = Replay.run(ticket, inputs)
			t.expect(first.ok).toBe(true)
			t.expect(first.won).toBe(true)
			t.expect(first.chases > 0 and first.maxCombo > 0).toBe(true)
			t.expect(first.minSeconds > 0).toBe(true)
			t.expect(Replay.run(ticket, inputs)).toEqual(first)
			t.expect(Table.equal(ticket, before)).toBe(true)
		end)

		t.it("rejects missing, extra, illegal and nonsense inputs without throwing", function()
			local ticket, inputs = ticketAndInputs()
			local function err(changed: any): string
				return (Replay.run(ticket, changed) :: any).err
			end
			local short = table.clone(inputs)
			table.remove(short)
			t.expect(err(short)).toBe("MISSING_INPUT")
			t.expect(err({})).toBe("MISSING_INPUT")
			local long = table.clone(inputs)
			table.insert(long, inputs[1])
			t.expect(err(long)).toBe("EXTRA_INPUT")
			for _, bad in
				{
					{ slot = "ULT", targetId = "B1" }, -- still on cooldown
					{ slot = "ATTACK", targetId = "A1" },
					{ slot = "ATTACK", targetId = "B9" },
					{ slot = "ATTACK" },
					{ slot = "CHASE", targetId = "B1" },
					{ slot = {}, targetId = 5 },
					{},
					"ATTACK",
					7,
				} :: { any }
			do
				local changed = table.clone(inputs)
				changed[1] = bad
				t.expect(err(changed)).toBe("ILLEGAL_INPUT")
			end
			t.expect(err(nil)).toBe("BAD_INPUTS")
			t.expect(err("x")).toBe("BAD_INPUTS")
			t.expect(err(table.create(1000, inputs[1]))).toBe("EXTRA_INPUT")
		end)

		t.it("rejects a target for a move that picks its own", function()
			local p, ctx = setup()
			p.teams.presets[1].slots = { "crimson_crow", "", "", "" }
			local ticket = begin(p, ctx, "s1-01").data
			for _, targetId in { "B1", "A1", "nobody" } do
				local result: any = Replay.run(ticket, { { slot = "SKILL", targetId = targetId } })
				t.expect(result.err).toBe("ILLEGAL_INPUT")
			end
			t.expect((Replay.run(ticket, { { slot = "SKILL" } }) :: any).err).toBe("MISSING_INPUT")
		end)
	end)

	t.it("finds any stage by id, and says why when it can't", function()
		local p, ctx = setup()
		for _, stageId in { "s1-01", "h1-01", "wave-17", "dummy", "prologue" } do
			local stage: any = Stages.find(p, ctx, stageId)
			t.expect(stage.id).toBe(stageId)
		end
		local none, err = Stages.find(p, ctx, "s9-99")
		t.expect(none).toBe(nil)
		t.expect(err).toBe("UNKNOWN_STAGE")
		local closed = Fixtures.ctx({ now = 0 })
		t.expect((Stages.find(p, closed, "event-1"))).toBe(nil)
	end)

	-- Everything here is on Auto, by Ladder.CREW unless it says otherwise. What a step is: tests/lib/Ladder.
	t.describe("Balance", function()
		local function winRate(stageId: string, step: number, battles: number, units: { string }?): number
			return Ladder.play(Ladder.team(units or Ladder.CREW, step), StageData.get(stageId), battles).win
		end

		-- Steps a new player has on arrival (tools/economy_sim prints them).
		t.it("a new player wins stages 1-4 almost always and stage 5 usually", function()
			for i, step in { 1, 3, 4, 5 } do
				local rate = winRate(STORY[i], step, 30, Profile.STARTERS)
				if rate < 0.9 then
					error(`{STORY[i]} at step {step}: won {rate}`)
				end
			end
			t.expect(winRate(STORY[5], 7, 40, Profile.STARTERS) >= 0.75).toBe(true)
		end)

		t.it("the first boss needs upgrades from a team with short chains, not just levels", function()
			t.expect(winRate(STORY[10], 10, 40) < 0.5).toBe(true)
			t.expect(winRate(STORY[10], 13, 40) >= 0.75).toBe(true)
		end)

		-- With a tank and a healer the crew is the hardest to beat, so other teams lose
		-- much earlier. Bosses are measured at 75% of their power, other stages at 70%:
		-- closer to it and nobody could win without losing somebody, the second star.
		local TOO_WEAK: { [string]: number } = {
			-- Lou's cheering decides who falls. A tank takes it for long, and everyone else not at all.
			["s8-07"] = 0.65,
			["h8-07"] = 0.65,
		}
		t.it("every story stage is fair at the power it asks for, and can be lost far below it", function()
			for _, chapters in { StageData.chapters, StageData.hard } do
				for _, chapter in chapters do
					for i, stageId in chapter.stages do
						local power = (StageData.get(stageId) :: any).power
						local function rate(share: number): number
							local team = Ladder.exact(Ladder.CREW, power * share)
							return Ladder.play(team, StageData.get(stageId), 20).win
						end
						assert(rate(1) >= 0.7, `{stageId} at {power} power: won {rate(1)}`)
						if i == 10 or (chapter.id > 1 or chapter.hard) then
							local share = TOO_WEAK[stageId] or if i % 5 == 0 then 0.75 else 0.7
							assert(rate(share) <= 0.5, `{stageId} at {share} of its power: won {rate(share)}`)
						end
					end
				end
			end
		end)

		-- A quick look at what `lune run tools/team_check` measures properly: teams with
		-- summoned units, without a tank or a healer, at exactly the power asked.
		t.it("every story stage is fair to other teams too, not only to the crew", function()
			local BATTLES = 10
			for _, chapters in { StageData.chapters, StageData.hard } do
				for _, chapter in chapters do
					for _, team in Panel do
						if not team.quick then
							continue
						end
						local total = 0
						for _, stageId in chapter.stages do
							local stage = StageData.get(stageId) :: any
							local rate = Ladder.play(Ladder.exact(team.units, stage.power), stage, BATTLES).win
							assert(rate > 0.2, `{stageId}: {team.name} won {rate}`)
							total += rate / #chapter.stages
						end
						assert(total >= 0.75, `chapter {chapter.id}: {team.name} won {total}`)
					end
				end
			end
		end)

		t.it("waves stay fair up to 60 without a single duplicate", function()
			local total = 0
			for n = 1, 60 do
				local step = Ladder.stepFor(Ladder.CREW, StageData.wave(n).power)
				local rate = winRate(`wave-{n}`, step, 10)
				assert(rate > 0, `wave {n} was never won`)
				total += rate
			end
			t.expect(total / 60 >= 0.7).toBe(true)
			-- Further than this needs the levels of the later chapters.
			t.expect(winRate("wave-85", 40, 20) <= 0.1).toBe(true)
		end)

		t.it("waves 61 to 200 stay fair for the teams of the later chapters", function()
			local total, count = 0, 0
			for n = 61, 200, 3 do
				local step = Ladder.stepFor(Ladder.CREW, StageData.wave(n).power)
				t.expect(step < Ladder.TOP).toBe(true)
				total += winRate(`wave-{n}`, step, 6)
				count += 1
				t.expect(StageData.wave(n + 1).enemies[1].level >= StageData.wave(n).enemies[1].level).toBe(true)
			end
			t.expect(total / count >= 0.6).toBe(true)
		end)

		t.it("power rises from chapter to chapter, and never past what the level cap allows", function()
			local p = setup()
			local last = 0
			for id, chapter in StageData.chapters do
				for i, stageId in chapter.stages do
					local power = (StageData.get(stageId) :: any).power
					assert(power > last, `{stageId} asks {power}, the stage before it {last}`)
					assert((StageData.get(StageData.hard[id].stages[i]) :: any).power > power, `h{id}-{i}`)
					last = power
				end
				-- A step past 40 is ten more than the level (tests/lib/Ladder).
				local step = Upgrades.levelCap(p) + 10
				t.expect(Ladder.options(step).level).toBe(Upgrades.levelCap(p))
				assert(Ladder.power(Ladder.CREW, step) >= last, `chapter {id} asks more than its level cap gives`)
				clearChapter(p, id)
			end
		end)

		t.it("the prologue is always won and shows the whole team in one chain", function()
			local out = Ladder.play(Ladder.team(Profile.STARTERS, 1), StageData.get("prologue"), 40)
			t.expect(out.win > 0.99).toBe(true)
			t.expect(StageData.get("prologue").team).toEqual(table.clone(Profile.STARTERS))
			local best = 0
			for seed = 1, 20 do
				local p, ctx = setup()
				local ticket = begin(p, ctx, "prologue", seed).data
				local result: any = Replay.run(ticket, Autoplay(ticket))
				best += result.maxCombo / 20
				-- The first turn is Tidebreaker's, and all four are in it.
				local state = BattleSim.new(ticket.teamA, ticket.teamB, ticket.seed, ticket.options)
				local _, awaiting = BattleSim.step(state)
				t.expect((awaiting :: any).unitId).toBe("A3")
				local events = BattleSim.step(state, BattleSim.suggest(state, "A3"))
				local finish: any = nil
				for _, e in events do
					finish = if e.type == "TEAM_FINISH" then e else finish
				end
				assert(finish, `seed {seed}: no full combo on the first turn`)
				t.expect(finish.heroes).toBe(4)
			end
			t.expect(best >= 12).toBe(true)
		end)

		t.it("a good order beats 10% more stats in a bad one", function()
			local function needs(units: { string }): number
				local total = 0
				for _, stageId in { "s1-08", "s2-04", "s2-10" } do
					local stage = StageData.get(stageId) :: any
					local team = Ladder.team(units, Ladder.stepFor(units, stage.power))
					total += Ladder.needs(team, stage, 12)
				end
				return total
			end
			local good = needs({ "jade_empress", "crimson_crow", "gale_ronin", "shrine_tyrant" })
			local bad = needs({ "crimson_crow", "jade_empress", "gale_ronin", "shrine_tyrant" })
			if bad / good < 1.1 then
				error(`only {bad / good}`)
			end
		end)
	end)
end
