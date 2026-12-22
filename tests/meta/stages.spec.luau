--!strict
-- Stages, waves, settlement, XP boosts and the battle replay.

local Autoplay = require("../lib/Autoplay")
local Boosts = require("../../src/shared/Meta/Boosts")
local Counters = require("../../src/shared/Meta/Counters")
local Economy = require("../../src/shared/Data/Economy")
local EventData = require("../../src/shared/Data/Events")
local Fixtures = require("../lib/MetaFixtures")
local Ledger = require("../../src/shared/Meta/Ledger")
local Meta = require("../../src/shared/Meta")
local Replay = require("../../src/shared/Meta/Replay")
local StageData = require("../../src/shared/Data/Stages")
local Stages = require("../../src/shared/Meta/Domains/Stages")
local Table = require("../../src/shared/Meta/Table")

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
	local function clearStory(p: any)
		for _, stageId in STORY do
			p.story.stars[stageId] = 1
		end
	end
	local function setLevels(p: any, level: number)
		for _, unit in p.roster do
			unit.level = level
		end
	end
	local function winRate(p: any, ctx: any, stageId: string, battles: number): number
		local wins = 0
		for seed = 1, battles do
			local ticket = begin(p, ctx, stageId, seed * 7919).data
			local out: any = Replay.run(ticket, Autoplay(ticket))
			assert(out.ok, out.err)
			wins += if out.won then 1 else 0
		end
		return wins / battles
	end

	t.describe("Stages", function()
		t.it("can't be begun or settled by a client", function()
			local p, ctx = setup()
			for _, action in { "Stages.begin", "Stages.settle" } do
				local result: any = Meta.run(p, ctx, action, { stageId = "s1-01", seed = 1 }, true)
				t.expect(result.err).toBe("UNKNOWN_ACTION")
			end
		end)

		t.it("open one after another, and waves after the chapter", function()
			local p, ctx = setup()
			t.expect(begin(p, ctx, "s1-01").ok).toBe(true)
			t.expect(begin(p, ctx, "s1-02").err).toBe("STAGE_LOCKED")
			t.expect(begin(p, ctx, "wave-1").err).toBe("STAGE_LOCKED")
			t.expect(Stages.nextStory(p)).toBe("s1-01")
			settle(p, ctx, "s1-01")
			t.expect(begin(p, ctx, "s1-02").ok).toBe(true)
			clearStory(p)
			t.expect(begin(p, ctx, "wave-1").ok).toBe(true)
			t.expect(Stages.nextStory(p)).toBe(nil)
			for _, id in { "", "s1-11", "s2-01", "wave-0", "wave-01", "wave--1", "wave-1.5", "wave-99999", "wave-x" } do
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
			clearStory(p)
			t.expect(claim(1, 20).err).toBe("NOT_ENOUGH_STARS")
			t.expect(claim(1, 10).data.granted.resources.GOLD).toBe(200)
			t.expect(claim(1, 10).err).toBe("ALREADY_CLAIMED")
			t.expect(claim(1, 11).err).toBe("UNKNOWN_CHEST")
			t.expect(claim(2, 10).err).toBe("UNKNOWN_CHEST")
			t.expect(claim(0.5, 10).err).toBe("UNKNOWN_CHEST")
		end)
	end)

	t.describe("Infinite Waves", function()
		t.it("start from 1, from checkpoints, or right after the last win of the run", function()
			local p, ctx = setup()
			clearStory(p)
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
			clearStory(p)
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
			clearStory(p)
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

	t.describe("Balance", function()
		-- Levels a player has on arrival (tools/economy_sim prints them).
		t.it("Auto wins stages 1-4 almost always and stage 5 usually", function()
			local p, ctx = setup()
			clearStory(p)
			for i, level in { 1, 3, 4, 6 } do
				setLevels(p, level)
				local rate = winRate(p, ctx, STORY[i], 30)
				if rate < 0.95 then
					error(`{STORY[i]} at level {level}: won {rate}`)
				end
			end
			setLevels(p, 7)
			t.expect(winRate(p, ctx, STORY[5], 40) >= 0.75).toBe(true)
		end)

		t.it("finds any stage by id, and says why when it can't", function()
			local p, ctx = setup()
			for _, stageId in { "s1-01", "wave-17", "dummy", "prologue" } do
				local stage: any = Stages.find(p, ctx, stageId)
				t.expect(stage.id).toBe(stageId)
			end
			local none, err = Stages.find(p, ctx, "s9-99")
			t.expect(none).toBe(nil)
			t.expect(err).toBe("UNKNOWN_STAGE")
			local closed = Fixtures.ctx({ now = 0 })
			t.expect((Stages.find(p, closed, "event-1"))).toBe(nil)
		end)

		t.it("the chapter boss needs some upgrading first", function()
			local p, ctx = setup()
			clearStory(p)
			setLevels(p, 6)
			t.expect(winRate(p, ctx, STORY[10], 40) < 0.5).toBe(true)
			setLevels(p, 10)
			local granted = Ledger.grant(p, ctx, {
				gear = {
					{ defId = "weapon_common" },
					{ defId = "weapon_common", secondary = "CRIT_DMG" },
					{ defId = "charm_hp_common", secondary = "DEF" },
					{ defId = "charm_def_common", secondary = "HP" },
				},
			}, "test")
			t.expect(#granted.gear).toBe(4)
			for _, unitId in p.teams.presets[1].slots do
				Meta.run(p, ctx, "Gear.equipBest", { unitId = unitId }, true)
			end
			t.expect(winRate(p, ctx, STORY[10], 40) >= 0.75).toBe(true)
		end)
	end)
end
