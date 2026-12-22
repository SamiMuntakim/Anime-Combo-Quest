--!strict
-- Check-in: cumulative days, newcomer milestones, selectors, the veteran cycle.

local Calendar = require("../../src/shared/Meta/Calendar")
local CheckIn = require("../../src/shared/Meta/Domains/CheckIn")
local Counters = require("../../src/shared/Meta/Counters")
local Fixtures = require("../lib/MetaFixtures")
local Meta = require("../../src/shared/Meta")
local Table = require("../../src/shared/Meta/Table")

local function claim(p: any, ctx: any): any
	return Meta.run(p, ctx, "CheckIn.claim", {}, true)
end

local function claimDays(p: any, ctx: any, days: number)
	for _ = 1, days do
		assert(claim(p, ctx).ok, "check-in refused")
		ctx.now += Calendar.DAY
	end
end

return function(t)
	t.describe("CheckIn", function()
		t.it("pays once per UTC day", function()
			local ctx = Fixtures.ctx()
			local p = Fixtures.profile(ctx)
			ctx.now += Calendar.DAY - 1 -- 23:59:59
			t.expect(claim(p, ctx).ok).toBe(true)
			t.expect(claim(p, ctx).err).toBe("ALREADY_CLAIMED")
			ctx.now += 1
			t.expect(claim(p, ctx).data.day).toBe(2)
			t.expect(p.wallet.FREE_GEMS).toBe(200)
			t.expect(Counters.get(p, "life", "DAYS_PLAYED")).toBe(2)
			ctx.now -= 3 * Calendar.DAY -- a clock that runs backwards pays nothing
			t.expect(claim(p, ctx).err).toBe("ALREADY_CLAIMED")
		end)

		t.it("never resets after missed days", function()
			local ctx = Fixtures.ctx()
			local p = Fixtures.profile(ctx)
			claimDays(p, ctx, 3)
			ctx.now += 90 * Calendar.DAY
			t.expect(CheckIn.view(p, ctx).days).toBe(3)
			t.expect(claim(p, ctx).data.day).toBe(4)
			t.expect(#Table.sortedKeys(p.gear)).toBe(2)
		end)

		t.it("lets the player pick an unowned epic on day 2 and a legendary on day 7", function()
			local ctx = Fixtures.ctx()
			local p = Fixtures.profile(ctx)
			local function choose(milestone: string, unitId: string?): any
				return Meta.run(p, ctx, "CheckIn.choose", { milestone = milestone, unitId = unitId }, true)
			end
			claimDays(p, ctx, 1)
			t.expect(choose("day2", "cherry_blossom_medic").err).toBe("NOT_REACHED")
			t.expect(claim(p, ctx).data.choose).toBe("day2")
			t.expect(CheckIn.view(p, ctx).pending[1].options).toEqual({ "cherry_blossom_medic" })
			t.expect(choose("day2", nil).err).toBe("NOT_OFFERED")
			t.expect(choose("day2", "limitless_frost").err).toBe("NOT_OFFERED")
			t.expect(choose("day2", "flame_fist").err).toBe("NOT_OFFERED") -- an engine-test unit
			t.expect(choose("day2", "cherry_blossom_medic").ok).toBe(true)
			t.expect(choose("day2", "cherry_blossom_medic").err).toBe("ALREADY_CLAIMED")
			t.expect(choose("day99", "limitless_frost").err).toBe("UNKNOWN_MILESTONE")
			ctx.now += Calendar.DAY
			claimDays(p, ctx, 5)
			t.expect(choose("day7", "yellow_flash").err).toBe("NOT_OFFERED") -- already owned
			t.expect(choose("day7", "limitless_frost").ok).toBe(true)
			t.expect(p.roster.limitless_frost ~= nil).toBe(true)
			t.expect(p.wallet.FREE_GEMS).toBe(700)
		end)

		t.it("offers engine-test units only in preview", function()
			local ctx = Fixtures.ctx({ previewUnits = true })
			local p = Fixtures.profile(ctx)
			claimDays(p, ctx, 2)
			t.expect(CheckIn.view(p, ctx).pending[1].options).toEqual({
				"flame_fist",
				"lotus_sage",
				"cherry_blossom_medic",
			})
		end)

		t.it("gives shards when every unit of that rarity is owned", function()
			local ctx = Fixtures.ctx()
			local p = Fixtures.profile(ctx)
			claimDays(p, ctx, 6)
			p.roster.cherry_blossom_medic = { level = 1, awakening = 0, obtainedAt = 0 } -- pulled before choosing
			p.roster.limitless_frost = { level = 1, awakening = 0, obtainedAt = 0 }
			local before = p.wallet.AWAKEN_MAT
			local result = claim(p, ctx)
			t.expect(result.data.choose).toBe(nil)
			t.expect(p.wallet.AWAKEN_MAT - before).toBe(50)
			t.expect(Meta.run(p, ctx, "CheckIn.choose", { milestone = "day2" }, true).ok).toBe(true)
			t.expect(p.wallet.AWAKEN_MAT - before).toBe(70)
			t.expect(#CheckIn.view(p, ctx).pending).toBe(0)
		end)

		t.it("repeats the 28-day cycle, paying resources once the cosmetics are owned", function()
			local ctx = Fixtures.ctx()
			local p = Fixtures.profile(ctx)
			claimDays(p, ctx, 7 + 28)
			t.expect(p.cosmetics.skin_crimson_crow_silver ~= nil).toBe(true)
			t.expect(p.wallet.FREE_GEMS).toBe(3500)
			local view = CheckIn.view(p, ctx)
			t.expect(view.newcomer).toBe(false)
			t.expect(#view.calendar).toBe(28)
			t.expect(view.calendar[1].day).toBe(36)
			t.expect(view.calendar[1].next).toBe(true)
			claimDays(p, ctx, 6)
			local gold = p.wallet.GOLD
			claim(p, ctx)
			t.expect(p.wallet.GOLD - gold).toBe(1000)
		end)

		t.it("keeps today's calendar page open until the next day", function()
			local ctx = Fixtures.ctx()
			local p = Fixtures.profile(ctx)
			t.expect(CheckIn.view(p, ctx).calendar[1].next).toBe(true)
			claimDays(p, ctx, 6)
			claim(p, ctx)
			local view = CheckIn.view(p, ctx)
			t.expect(view.canClaim).toBe(false)
			t.expect(view.calendar[7].claimed).toBe(true)
			t.expect(view.nextAt).toBe(Calendar.nextDay(ctx.now))
			ctx.now += Calendar.DAY
			t.expect(CheckIn.view(p, ctx).calendar[1].day).toBe(8)
		end)
	end)
end
