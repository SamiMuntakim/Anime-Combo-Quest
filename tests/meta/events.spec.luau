--!strict
-- Events: stage data, first clears, quests, the token shop and the grace week.

local Counters = require("../../src/shared/Meta/Counters")
local Data = require("../../src/shared/Data/Events")
local Events = require("../../src/shared/Meta/Domains/Events")
local Fixtures = require("../lib/MetaFixtures")
local Meta = require("../../src/shared/Meta")

local EVENT = Data.list[1]

local function start(now: number?): (any, any)
	local ctx = Fixtures.ctx({ now = now or EVENT.startsAt })
	local p = Fixtures.profile(ctx)
	Meta.refresh(p, ctx)
	return p, ctx
end

local function buy(p: any, ctx: any, itemId: string, count: number): any
	return Meta.run(p, ctx, "Events.buy", { itemId = itemId, count = count }, true)
end

return function(t)
	t.describe("Events", function()
		t.it("describes stages for the battle code and opens them in order", function()
			local p, ctx = start()
			local stage = Events.stage(EVENT, 5) :: Events.Stage
			t.expect(stage.id).toBe("event-5")
			t.expect(stage.boss).toBe(true)
			t.expect(stage.reward.eventTokens).toBe(stage.tokens)
			t.expect(Events.stage(EVENT, 6)).toBe(nil)
			t.expect((Events.findStage(p, ctx, "event-1") :: any).index).toBe(1)
			local _, err = Events.findStage(p, ctx, "event-2")
			t.expect(err).toBe("STAGE_LOCKED")
			Events.markCleared(p, 1)
			t.expect((Events.findStage(p, ctx, "event-2") :: any).index).toBe(2)
			for _, id in { "event-0", "event-6", "event-x", "s1-01", "event-11" } do
				t.expect(select(2, Events.findStage(p, ctx, id))).toBe("UNKNOWN_STAGE")
			end
		end)

		t.it("pays a battle that was won as the event ended", function()
			local p, ctx = start(EVENT.endsAt - 5)
			t.expect(Meta.run(p, ctx, "Stages.begin", { stageId = "event-1", seed = 1 }).ok).toBe(true)
			ctx.now = EVENT.endsAt + 60
			local outcome = {
				stageId = "event-1",
				won = true,
				maxCombo = 0,
				chases = 0,
				alliesLost = 0,
				rounds = 5,
			}
			t.expect(Meta.run(p, ctx, "Stages.settle", outcome).ok).toBe(true)
			t.expect(p.event.tokens > 0).toBe(true)
			t.expect(Meta.run(p, ctx, "Stages.begin", { stageId = "event-1", seed = 1 }).err).toBe("NO_EVENT")
		end)

		t.it("pays a battle that was going on when events were switched off", function()
			local p, ctx = start()
			local won = { stageId = "event-1", won = true, maxCombo = 0, chases = 0, alliesLost = 0, rounds = 5 }
			t.expect(Meta.run(p, ctx, "Stages.begin", { stageId = "event-1", seed = 1 }).ok).toBe(true)
			ctx.flags = table.clone(ctx.flags)
			ctx.flags.EVENTS = false
			local result = Meta.run(p, ctx, "Stages.settle", won)
			t.expect(result.err).toBe(nil)
			t.expect(result.data.firstClear).toBe(true)
			t.expect(p.event.id).toBe(EVENT.id)
			t.expect(p.event.tokens > 0).toBe(true)
			t.expect(Meta.run(p, ctx, "Stages.begin", { stageId = "event-1", seed = 1 }).err).toBe("NO_EVENT")
		end)

		t.it("sells a fixed stock and takes only tokens", function()
			local p, ctx = start()
			t.expect(buy(p, ctx, "pack_gold", 1).err).toBe("NOT_ENOUGH_TOKENS")
			p.event.tokens = 1000
			for _, count in { 0, -1, 1.5 } do
				t.expect(buy(p, ctx, "pack_gold", count).err).toBe("BAD_COUNT")
			end
			t.expect(buy(p, ctx, "pack_gold", 9).err).toBe("OUT_OF_STOCK")
			t.expect(buy(p, ctx, "pack_gold", 4).ok).toBe(true)
			t.expect(p.wallet.GOLD).toBe(2000)
			t.expect(p.event.tokens).toBe(900)
			t.expect(buy(p, ctx, "pack_gold", 5).err).toBe("OUT_OF_STOCK")
			t.expect(buy(p, ctx, EVENT.headliner, 1).ok).toBe(true)
			t.expect(p.cosmetics[EVENT.headliner].source).toBe("EARNED")
			t.expect(buy(p, ctx, EVENT.headliner, 1).err).toBe("ALREADY_OWNED")
			t.expect(buy(p, ctx, "nope", 1).err).toBe("UNKNOWN_ITEM")
			local shop = (Events.view(p, ctx) :: Events.View).shop
			t.expect(shop[1].left).toBe(0)
			t.expect(shop[1].item.id).toBe(EVENT.headliner)
		end)

		t.it("pays event quests once", function()
			local p, ctx = start()
			local args = { questId = "e_win_30" }
			t.expect(Meta.run(p, ctx, "Events.claimQuest", args, true).err).toBe("NOT_FINISHED")
			Counters.add(p, "BATTLES_WON", 30)
			t.expect(Meta.run(p, ctx, "Events.claimQuest", args, true).data.granted.eventTokens).toBe(140)
			t.expect(p.event.tokens).toBe(140)
			t.expect(Meta.run(p, ctx, "Events.claimQuest", args, true).err).toBe("ALREADY_CLAIMED")
		end)

		t.it("keeps the shop and quests open for a week after the end", function()
			local p, ctx = start()
			p.event.tokens = 100
			Counters.add(p, "BATTLES_WON", 30)
			ctx.now = EVENT.endsAt + Data.GRACE - 1
			local view = Events.view(p, ctx) :: Events.View
			t.expect(view.phase).toBe("SHOP_ONLY")
			t.expect(#view.stages).toBe(0)
			t.expect(view.tokens).toBe(100)
			t.expect(select(2, Events.findStage(p, ctx, "event-1"))).toBe("NO_EVENT")
			t.expect(Meta.run(p, ctx, "Events.claimQuest", { questId = "e_win_30" }, true).ok).toBe(true)
			t.expect(buy(p, ctx, "pack_gold", 1).ok).toBe(true)
			ctx.now += 1
			t.expect(Events.view(p, ctx)).toBe(nil)
			local gold = p.wallet.GOLD
			t.expect(buy(p, ctx, "pack_gold", 1).err).toBe("NO_EVENT")
			Meta.refresh(p, ctx)
			t.expect(p.event.tokens).toBe(0)
			t.expect(p.wallet.GOLD).toBe(gold) -- leftovers never turn into gold
		end)

		t.it("shows a new event as fresh on a profile from the last one", function()
			local p, ctx = start()
			p.event.tokens = 500
			Counters.add(p, "BATTLES_WON", 99)
			Events.markCleared(p, 1)
			ctx.now = Data.list[2].startsAt
			local view = Events.view(p, ctx) :: Events.View
			t.expect(view.tokens).toBe(0)
			t.expect(view.stages[1].cleared).toBe(false)
			for _, quest in view.quests do
				t.expect(quest.progress).toBe(0)
			end
		end)

		t.it("is gone when the flag is off", function()
			local p, ctx = start()
			ctx.flags.EVENTS = false
			p.event.tokens = 1000
			t.expect(Events.view(p, ctx)).toBe(nil)
			t.expect(buy(p, ctx, "pack_gold", 1).err).toBe("NO_EVENT")
			t.expect(Meta.run(p, ctx, "Events.claimQuest", { questId = "e_win_10" }, true).err).toBe("NO_EVENT")
		end)
	end)
end
