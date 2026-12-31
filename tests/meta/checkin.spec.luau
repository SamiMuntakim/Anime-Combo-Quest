--!strict
-- Check-in: cumulative days, newcomer milestones, selectors, the veteran cycle.

local Calendar = require("../../src/shared/Meta/Calendar")
local CheckIn = require("../../src/shared/Meta/Domains/CheckIn")
local Counters = require("../../src/shared/Meta/Counters")
local Fixtures = require("../lib/MetaFixtures")
local Meta = require("../../src/shared/Meta")
local Quests = require("../../src/shared/Meta/Domains/Quests")
local Table = require("../../src/shared/Meta/Table")
local Units = require("../../src/shared/Data/Units")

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

		t.it("is the first goal until it is taken, from the first stage on", function()
			local ctx = Fixtures.ctx()
			local p = Fixtures.profile(ctx)
			p.ftue.step = "DONE"
			local function goal(): any
				return Quests.view(p, ctx).gift
			end
			t.expect(goal()).toBe(nil) -- fight first
			p.story.stars["s1-01"] = 1
			t.expect(goal().screen).toBe("CheckIn")
			claim(p, ctx)
			t.expect(goal()).toBe(nil)
			ctx.now += Calendar.DAY
			t.expect(goal().text).toBe("Today's gift: a free Epic hero!")
			claim(p, ctx)
			t.expect(goal().text).toBe("Pick your free Epic hero!")
			local id = CheckIn.view(p, ctx).pending[1].options[1]
			Meta.run(p, ctx, "CheckIn.choose", { milestone = "day2", unitId = id }, true)
			t.expect(goal()).toBe(nil)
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

		t.it("lets the player pick any epic on day 2 and any legendary on day 7", function()
			local ctx = Fixtures.ctx()
			local p = Fixtures.profile(ctx)
			local function choose(milestone: string, unitId: string?): any
				return Meta.run(p, ctx, "CheckIn.choose", { milestone = milestone, unitId = unitId }, true)
			end
			claimDays(p, ctx, 1)
			t.expect(choose("day2", "tidebreaker").err).toBe("NOT_REACHED")
			t.expect(claim(p, ctx).data.choose).toBe("day2")
			-- The ones still missing come first.
			local missing, owned = {}, {}
			for _, unitId in Units.roster do
				if Units.byId[unitId].rarity == "EPIC" then
					table.insert(if p.roster[unitId] then owned else missing, unitId)
				end
			end
			t.expect(#owned).toBe(2)
			table.move(owned, 1, #owned, #missing + 1, missing)
			t.expect(CheckIn.view(p, ctx).pending[1].options).toEqual(missing)
			t.expect(choose("day2", nil).err).toBe("BAD_ARGS")
			t.expect(choose("day2", "limitless_frost").err).toBe("NOT_OFFERED")
			t.expect(choose("day2", "flame_fist").err).toBe("NOT_OFFERED") -- an engine-test unit
			t.expect(choose("day2", "tidebreaker").ok).toBe(true)
			t.expect(choose("day2", "tidebreaker").err).toBe("ALREADY_CLAIMED")
			t.expect(choose("day99", "limitless_frost").err).toBe("UNKNOWN_MILESTONE")
			ctx.now += Calendar.DAY
			claimDays(p, ctx, 5)
			t.expect(choose("day7", "limitless_frost").err).toBe("NOT_OFFERED") -- a Mythic
			t.expect(choose("day7", "jade_empress").ok).toBe(true)
			t.expect(p.roster.jade_empress ~= nil).toBe(true)
			t.expect(p.wallet.FREE_GEMS).toBe(700)
			t.expect(#CheckIn.view(p, ctx).pending).toBe(0)
		end)

		t.it("treats an owned pick like any other duplicate", function()
			local ctx = Fixtures.ctx()
			local p = Fixtures.profile(ctx)
			claimDays(p, ctx, 7)
			local function choose(milestone: string, unitId: string): any
				return Meta.run(p, ctx, "CheckIn.choose", { milestone = milestone, unitId = unitId }, true).data.granted
			end
			choose("day2", "crimson_crow")
			choose("day7", "yellow_flash")
			local units = {}
			for _, copy in p.copies do
				units[copy.unitId] = copy.paid
			end
			t.expect(units).toEqual({ crimson_crow = false, yellow_flash = false })
		end)

		t.it("offers engine-test units only in preview", function()
			local ctx = Fixtures.ctx({ previewUnits = true })
			local p = Fixtures.profile(ctx)
			claimDays(p, ctx, 2)
			t.expect(CheckIn.view(p, ctx).pending[1].options[1]).toBe("flame_fist")
		end)

		t.it("starts a new 28-day cycle, paying resources once the cosmetics are owned", function()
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
			-- Two more cycles with looks of their own, then the last one over again.
			for _, look in { "skin_orange_fox_ninja_silver", "skin_jade_empress_charcoal" } do
				t.expect(p.cosmetics[look]).toBe(nil)
				claimDays(p, ctx, 28)
				t.expect(p.cosmetics[look] ~= nil).toBe(true)
			end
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
