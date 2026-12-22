--!strict
-- The server's pure helpers: limits, argument checks, tickets, live config and
-- what gets reported to analytics.

local AnalyticsPlan = require("../../src/server/Lib/AnalyticsPlan")
local BattleTickets = require("../../src/server/Lib/BattleTickets")
local ConfigReader = require("../../src/server/Lib/ConfigReader")
local Fixtures = require("../lib/MetaFixtures")
local Protocol = require("../../src/shared/Net/Protocol")
local RateLimiter = require("../../src/server/Lib/RateLimiter")
local Requests = require("../../src/server/Lib/Requests")

return function(t)
	t.describe("RateLimiter", function()
		t.it("allows a burst, then the steady rate", function()
			local limiter = RateLimiter.new()
			local rule = { rate = 2, burst = 3 }
			for _ = 1, 3 do
				t.expect(RateLimiter.take(limiter, "a", rule, 10)).toBe(true)
			end
			t.expect(RateLimiter.take(limiter, "a", rule, 10)).toBe(false)
			t.expect(RateLimiter.take(limiter, "b", rule, 10)).toBe(true)
			t.expect(RateLimiter.take(limiter, "a", rule, 10.5)).toBe(true)
			t.expect(RateLimiter.take(limiter, "a", rule, 10.5)).toBe(false)
		end)

		t.it("never saves up more than the burst, or loses tokens if time goes back", function()
			local limiter = RateLimiter.new()
			local rule = { rate = 1, burst = 2 }
			RateLimiter.take(limiter, "a", rule, 0)
			t.expect(RateLimiter.take(limiter, "a", rule, 1000)).toBe(true)
			t.expect(RateLimiter.take(limiter, "a", rule, 999)).toBe(true)
			t.expect(RateLimiter.take(limiter, "a", rule, 999)).toBe(false)
		end)
	end)

	t.describe("Requests", function()
		local function allowedIn(name: string, seconds: number): number
			local limiter, count = RateLimiter.new(), 0
			for step = 0, seconds * 60 do
				count += if Requests.allowed(limiter, name, step / 60) then 1 else 0
			end
			return count
		end

		t.it("limits summons to 1 a second, codes to 5 a minute and the rest to 10 a second", function()
			t.expect(allowedIn("Summon.pull", 60)).toBe(2 + 60)
			t.expect(allowedIn("Codes.redeem", 61)).toBe(5 + 5)
			t.expect(allowedIn("Gear.equip", 60)).toBe(20 + 600)
		end)

		t.it("gives everything that can change a profile the same lock", function()
			t.expect(Requests.lock("Summon.pull")).toBe("state")
			t.expect(Requests.lock("Battle.finish")).toBe("state")
			t.expect(Requests.lock("Shop.prompt")).toBe("prompt")
			t.expect(Requests.lock("Session.hello")).toBe(nil)
		end)

		t.it("can check every kind the protocol uses", function()
			for _, schema in Protocol.SERVER_REQUESTS do
				t.expect(Requests.validArgs(schema, { nonsense = 1 })).toBe(false)
				Requests.validArgs(schema, {})
			end
		end)

		t.it("checks battle inputs", function()
			local schema = Protocol.SERVER_REQUESTS["Battle.finish"]
			local function ok(inputs: any): boolean
				return Requests.validArgs(schema, { battleId = "b", inputs = inputs })
			end
			local many = table.create(200, { slot = "ATTACK", targetId = "B1" })
			t.expect(ok({})).toBe(true)
			t.expect(ok(many)).toBe(true)
			t.expect(ok({ { slot = "ULT" } })).toBe(true)
			t.expect(ok(table.create(201, { slot = "ATTACK" }))).toBe(false)
			t.expect(ok(nil)).toBe(false)
			t.expect(ok("ATTACK")).toBe(false)
			t.expect(ok({ { slot = "CHASE" } })).toBe(false)
			t.expect(ok({ { slot = "ATTACK", targetId = 3 } })).toBe(false)
			t.expect(ok({ { slot = "ATTACK", extra = true } })).toBe(false)
			t.expect(ok({ [1] = { slot = "ATTACK" }, [3] = { slot = "ATTACK" } })).toBe(false)
			t.expect(ok({ a = { slot = "ATTACK" } })).toBe(false)
		end)

		t.it("takes real user ids and refuses odd numbers and strings", function()
			local schema = Protocol.SERVER_REQUESTS["Gift.prompt"]
			local function ok(userId: any, skuId: any): boolean
				return Requests.validArgs(schema, { skuId = skuId, userId = userId })
			end
			t.expect(ok(8123456789, "SKU")).toBe(true)
			for _, bad in { 1.5, 0 / 0, math.huge, "1" } :: { any } do
				t.expect(ok(bad, "SKU")).toBe(false)
			end
			t.expect(ok(1, string.rep("x", 65))).toBe(false)
			t.expect(ok(1, "\255")).toBe(false)
		end)
	end)

	t.describe("BattleTickets", function()
		t.it("keeps one live battle per player and lets it expire", function()
			local tickets = BattleTickets.new(100)
			BattleTickets.start(tickets, 1, "a", {}, 0)
			BattleTickets.start(tickets, 2, "z", {}, 0)
			BattleTickets.start(tickets, 1, "b", {}, 10)
			t.expect(BattleTickets.find(tickets, 1, "a", 20)).toBe(nil)
			t.expect(BattleTickets.find(tickets, 1, "z", 20)).toBe(nil)
			t.expect((BattleTickets.find(tickets, 1, "b", 20) :: any).battleId).toBe("b")
			t.expect(BattleTickets.find(tickets, 1, "b", 110)).toBe(nil)
		end)

		t.it("remembers the last answer, also after the next battle starts", function()
			local tickets = BattleTickets.new(100)
			BattleTickets.start(tickets, 1, "a", {}, 0)
			BattleTickets.finish(tickets, 1, "a", "first")
			BattleTickets.start(tickets, 1, "b", {}, 0)
			t.expect(BattleTickets.find(tickets, 1, "a", 0)).toBe(nil)
			t.expect(BattleTickets.answer(tickets, 1, "a")).toBe("first")
			t.expect(BattleTickets.answer(tickets, 1, "b")).toBe(nil)
			t.expect(BattleTickets.find(tickets, 1, "b", 0) ~= nil).toBe(true)
			BattleTickets.forget(tickets, 1)
			t.expect(BattleTickets.answer(tickets, 1, "a")).toBe(nil)
		end)
	end)

	t.describe("ConfigReader", function()
		t.it("reads flags, disabled products and disabled art", function()
			local config: any =
				ConfigReader.read({ flags = { GIFTS = false }, disabledProducts = { "A" }, disabledArt = { "B" } })
			t.expect(config.flags.GIFTS).toBe(false)
			t.expect(config.disabledProducts.A).toBe(true)
			t.expect(config.disabledArt.B).toBe(true)
			t.expect(ConfigReader.read(nil)).toEqual({ flags = {}, disabledProducts = {}, disabledArt = {} })
		end)

		t.it("refuses anything malformed as a whole", function()
			for _, bad in
				{
					"x",
					{ flags = { GIFTS = "no" } },
					{ flags = 1 },
					{ disabledProducts = { A = true } },
					{ flag = {} },
				} :: { any }
			do
				t.expect(ConfigReader.read(bad)).toBe(nil)
			end
		end)
	end)

	t.describe("AnalyticsPlan", function()
		local function spend(amount: number, balance: number, source: string): any
			return {
				name = "economy_spend",
				fields = { resource = "GOLD", amount = amount, balance = balance, source = source, boost = 0 },
			}
		end

		t.it("adds up equal economy entries and keeps the last balance", function()
			local calls: any =
				AnalyticsPlan.fromLog({ spend(5, 95, "robux:X"), spend(10, 85, "robux:X"), spend(1, 84, "gear") })
			t.expect(#calls).toBe(2)
			t.expect(calls[1].amount).toBe(15)
			t.expect(calls[1].balance).toBe(85)
			t.expect(calls[1].gain).toBe(false)
			t.expect(calls[1].transaction).toBe("robux")
			t.expect(calls[1].source).toBe("robux:X")
		end)

		t.it("never sends more than three fields, or ones that are different every time", function()
			local fields = AnalyticsPlan.fields("x", { a = 1, b = "", c = true, d = 4, purchaseId = "p", value = 9 })
			t.expect(fields).toEqual({ "a: 1", "b: none", "c: true" })
			local calls: any =
				AnalyticsPlan.fromLog({ { name = "action_error", fields = { action = "A", message = "m" } } })
			t.expect(calls[1].fields).toEqual({ "action: A" })
		end)

		t.it("reports each funnel step once, and none a save already has", function()
			local ctx = Fixtures.ctx()
			local new = Fixtures.profile(ctx)
			new.roster = {}
			local progress = AnalyticsPlan.progress(new)
			t.expect(#AnalyticsPlan.ready(progress)).toBe(1)
			t.expect(#AnalyticsPlan.ready(progress)).toBe(0)

			local change: any = { action = "Stages.begin", args = { stageId = "prologue" }, ok = true }
			local calls: any = AnalyticsPlan.advance(progress, new, change)
			t.expect(calls[1].name).toBe("prologue_started")
			change = { action = "Stages.settle", args = { stageId = "prologue", chases = 3, won = true }, ok = true }
			calls = AnalyticsPlan.advance(progress, new, change)
			t.expect(#calls).toBe(2)
			t.expect(calls[2].step).toBe(4)

			local played = Fixtures.profile(ctx)
			played.story.stars["s1-01"] = 1
			played.counters.life.values.MAX_COMBO_REACHED = 22
			calls = AnalyticsPlan.advance(progress, played, nil)
			t.expect(#calls).toBe(3) -- starter team, stage 1, 20-hit chain
			t.expect(#AnalyticsPlan.advance(progress, played, nil)).toBe(0)

			local returning = AnalyticsPlan.progress(played)
			t.expect(#AnalyticsPlan.ready(returning)).toBe(0)
			t.expect(#AnalyticsPlan.advance(returning, played, nil)).toBe(0)
		end)
	end)
end
