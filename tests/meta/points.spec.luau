--!strict
-- What Summon Points buy: copies of units the player has, and supplies with a limit.

local ArenaData = require("../../src/shared/Data/Arena")
local Calendar = require("../../src/shared/Meta/Calendar")
local Economy = require("../../src/shared/Data/Economy")
local Fixtures = require("../lib/MetaFixtures")
local Meta = require("../../src/shared/Meta")
local Points = require("../../src/shared/Meta/Domains/Points")

return function(t)
	local function setup(points: number): (any, any)
		local ctx = Fixtures.ctx({ flags = { ARENA = true } })
		local p = Fixtures.profile(ctx, { SUMMON_POINTS = points }, { "yellow_flash", "gale_ronin" })
		return p, ctx
	end
	local function run(p: any, ctx: any, name: string, args: any): any
		return (Meta.run(p, ctx, name, args, true))
	end

	t.describe("Point shop", function()
		t.it("sells copies only while they can be used", function()
			local p, ctx = setup(1000)
			t.expect(run(p, ctx, "Points.copy", { unitId = "nobody" }).err).toBe("UNIT_NOT_OWNED")
			p.roster.gale_ronin.grade = 4
			t.expect(run(p, ctx, "Points.copy", { unitId = "gale_ronin" }).ok).toBe(true)
			t.expect(p.wallet.SUMMON_POINTS).toBe(1000 - Economy.COPY_POINTS.RARE)
			t.expect(run(p, ctx, "Points.copy", { unitId = "gale_ronin" }).err).toBe("ENOUGH_COPIES")
			t.expect(run(p, ctx, "Roster.useCopy", { unitId = "gale_ronin" }).ok).toBe(true)
			t.expect(p.roster.gale_ronin.grade).toBe(5)
			p.wallet.SUMMON_POINTS = 1
			t.expect(run(p, ctx, "Points.copy", { unitId = "yellow_flash" }).err).toBe("NOT_ENOUGH_SUMMON_POINTS")
		end)

		t.it("a copy counts as paid if Robux may have paid for the summons", function()
			for _, robux in { false, true } do
				local p, ctx = setup(1000)
				p.commerce.robuxGems = robux
				run(p, ctx, "Points.copy", { unitId = "yellow_flash" })
				local _, copy = next(p.copies)
				t.expect(copy.paid).toBe(robux)
			end
		end)

		t.it("sells supplies up to a limit that starts over every week", function()
			local p, ctx = setup(1000)
			for _ = 1, 2 do
				t.expect(run(p, ctx, "Points.buy", { itemId = "FREE_GEMS" }).ok).toBe(true)
			end
			t.expect(p.wallet.FREE_GEMS).toBe(200)
			t.expect(run(p, ctx, "Points.buy", { itemId = "FREE_GEMS" }).err).toBe("OUT_OF_STOCK")
			t.expect(p.wallet.SUMMON_POINTS).toBe(980)
			ctx.now += Calendar.WEEK
			t.expect(run(p, ctx, "Points.buy", { itemId = "FREE_GEMS" }).ok).toBe(true)
			t.expect(run(p, ctx, "Points.buy", { itemId = "AWAKEN_MAT" }).err).toBe("NOT_OFFERED")
		end)

		t.it("refills an Arena ticket, once the Arena is open and one was used", function()
			local p, ctx = setup(1000)
			t.expect(run(p, ctx, "Points.buy", { itemId = "TICKET" }).err).toBe("NOT_OFFERED")
			p.ftue.step, p.ftue.seen.ARENA = "DONE", true
			t.expect(run(p, ctx, "Points.buy", { itemId = "TICKET" }).err).toBe("TICKETS_FULL")
			run(p, ctx, "Teams.setActive", { index = 1 }) -- any action: the day's tickets arrive
			p.arena.day, p.arena.tickets = Calendar.day(ctx.now), 0
			t.expect(run(p, ctx, "Points.buy", { itemId = "TICKET" }).ok).toBe(true)
			t.expect(p.arena.tickets).toBe(1)
			t.expect(ArenaData.TICKETS > 1).toBe(true)
		end)

		t.it("never gives back more than a tenth of the Gems, and no Shards", function()
			for _, item in Economy.POINT_SUPPLIES do
				local resources: any = item.resources or {}
				t.expect(resources.AWAKEN_MAT).toBe(nil)
				t.expect((resources.FREE_GEMS or 0) <= item.cost * Economy.PULL_COST / 10).toBe(true)
			end
		end)
	end)
end
