--!strict
-- Season pass: tiers, tracks, premium, pacing and leftovers.

local Calendar = require("../../src/shared/Meta/Calendar")
local Data = require("../../src/shared/Data/Seasons")
local Fixtures = require("../lib/MetaFixtures")
local Meta = require("../../src/shared/Meta")
local Quests = require("../../src/shared/Meta/Domains/Quests")
local Season = require("../../src/shared/Meta/Domains/Season")

local SEASON = Data.list[1]

local function start(xp: number?): (any, any)
	local ctx = Fixtures.ctx({ now = SEASON.startsAt })
	local p = Fixtures.profile(ctx)
	Meta.refresh(p, ctx)
	p.season.xp = xp or 0
	return p, ctx
end

local function claim(p: any, ctx: any, tier: number, track: string): any
	return Meta.run(p, ctx, "Season.claim", { tier = tier, track = track }, true)
end

-- Days of ordinary play until the last tier: 3 daily quests a day, and the 3
-- weekly ones by the fourth day played that week.
local function daysToFinish(daysAWeek: number): number
	local p, ctx = start()
	local function xp(track: any): number
		return 3 * track.tasks[1].reward.seasonXp + track.track.reward.seasonXp
	end
	local played, total = 0, 0
	for day = 0, 27 do
		if day % 7 < daysAWeek then
			local view = Quests.view(p, ctx)
			played += 1
			total += xp(view.daily) + (if day % 7 == 3 then xp(view.weekly) else 0)
			if total >= Data.TIERS * Data.TIER_XP then
				return played
			end
		end
		ctx.now += Calendar.DAY
	end
	return math.huge
end

return function(t)
	t.describe("Season", function()
		t.it("opens tiers by season XP", function()
			local p, ctx = start(Data.TIER_XP * 2 + 50)
			t.expect(claim(p, ctx, 3, "FREE").err).toBe("NOT_REACHED")
			t.expect(claim(p, ctx, 1, "FREE").ok).toBe(true)
			t.expect(p.wallet.GOLD).toBe(1000)
			t.expect(claim(p, ctx, 1, "FREE").err).toBe("ALREADY_CLAIMED")
			local view = Season.view(p, ctx) :: Season.View
			t.expect(view.tier).toBe(2)
			t.expect(view.tierXp).toBe(50)
			t.expect(view.tiers[1].free.claimed).toBe(true)
			t.expect(view.tiers[2].free.ready).toBe(true)
			t.expect(view.tiers[2].paid.ready).toBe(false)
		end)

		t.it("refuses bad tiers and tracks", function()
			local p, ctx = start(1e6)
			for _, tier in { 0, 11, -1, 1.5 } do
				t.expect(claim(p, ctx, tier, "FREE").err).toBe("UNKNOWN_TIER")
			end
			t.expect(claim(p, ctx, 1, "free").err).toBe("UNKNOWN_TRACK")
			t.expect(claim(p, ctx, 1, "PAID").err).toBe("PREMIUM_REQUIRED")
		end)

		t.it("gives everything already reached when premium is bought late", function()
			local p, ctx = start(Data.TIER_XP * 10)
			t.expect(#Meta.run(p, ctx, "Season.claimAll", {}, true).data.claimed).toBe(10)
			t.expect(p.cosmetics.title_night_runner).toBe(nil)
			t.expect(Meta.run(p, ctx, "Season.claimAll", {}, true).err).toBe("NOTHING_TO_CLAIM")
			local wallet = table.clone(p.wallet)
			p.season.premium = true
			local result = Meta.run(p, ctx, "Season.claimAll", {}, true)
			t.expect(#result.data.claimed).toBe(10)
			t.expect(#result.data.granted.cosmetics).toBe(11)
			t.expect(p.cosmetics.title_night_runner.source).toBe("PRODUCT")
			t.expect(p.wallet).toEqual(wallet) -- looks only
		end)

		t.it("takes about 17 ordinary days", function()
			for _, daysAWeek in { 5, 6, 7 } do
				local days = daysToFinish(daysAWeek)
				assert(days >= 15 and days <= 18, `{daysAWeek} days a week: {days}`)
			end
		end)

		t.it("mails what was earned but never collected", function()
			local p, ctx = start(Data.TIER_XP * 3)
			claim(p, ctx, 1, "FREE")
			Season.settle(p, ctx)
			t.expect(#p.commerce.inbox).toBe(1)
			t.expect(p.commerce.inbox[1].reward.resources).toEqual({ UNIT_XP = 500 })
			t.expect(p.commerce.inbox[1].reward.cosmetics).toEqual({ "frame_city_skyline" })
			Season.settle(p, ctx) -- nothing twice
			t.expect(#p.commerce.inbox).toBe(1)
		end)

		t.it("is gone in the rest week and when the flag is off", function()
			local p, ctx = start(1e4)
			ctx.flags.SEASON_PASS = false
			t.expect(Season.view(p, ctx)).toBe(nil)
			t.expect(claim(p, ctx, 1, "FREE").err).toBe("NO_SEASON")
			ctx.flags.SEASON_PASS = true
			ctx.now = SEASON.endsAt
			t.expect(Season.view(p, ctx)).toBe(nil)
			t.expect(Meta.run(p, ctx, "Season.claimAll", {}, true).err).toBe("NO_SEASON")
		end)
	end)
end
