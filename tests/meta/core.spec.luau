--!strict
-- The meta foundation: calendar, ledger, profile upgrades, the action runner.

local Calendar = require("../../src/shared/Meta/Calendar")
local Counters = require("../../src/shared/Meta/Counters")
local Economy = require("../../src/shared/Data/Economy")
local Fixtures = require("../lib/MetaFixtures")
local Gear = require("../../src/shared/Data/Gear")
local Ledger = require("../../src/shared/Meta/Ledger")
local Meta = require("../../src/shared/Meta")
local Profile = require("../../src/shared/Meta/Profile")
local Seasons = require("../../src/shared/Data/Seasons")
local Table = require("../../src/shared/Meta/Table")
local Upgrades = require("../../src/shared/Meta/Upgrades")

return function(t)
	t.describe("Calendar", function()
		t.it("turns UTC dates into unix time", function()
			t.expect(Calendar.utc(1970, 1, 1)).toBe(0)
			t.expect(Calendar.utc(2027, 1, 2)).toBe(Fixtures.NOW)
			t.expect(Calendar.utc(2024, 3, 1) - Calendar.utc(2024, 2, 28)).toBe(2 * Calendar.DAY)
		end)

		t.it("starts weeks on Monday", function()
			local monday = Calendar.utc(2027, 1, 4)
			t.expect(Calendar.week(monday)).toBe(Calendar.week(monday - 1) + 1)
			t.expect(Calendar.nextWeek(Fixtures.NOW)).toBe(monday)
			t.expect(Calendar.nextWeek(monday)).toBe(monday + Calendar.WEEK)
		end)
	end)

	t.describe("Ledger", function()
		t.it("spends every cost or none", function()
			local ctx = Fixtures.ctx()
			local p = Fixtures.profile(ctx, { GOLD = 100, GEAR_ORE = 5 })
			t.expect(Ledger.spend(p, ctx, { GOLD = 50, GEAR_ORE = 10 }, "test")).toBe(false)
			t.expect(p.wallet.GOLD).toBe(100)
			t.expect(Ledger.spend(p, ctx, { GOLD = 50, GEAR_ORE = 5 }, "test")).toBe(true)
			t.expect(p.wallet.GOLD).toBe(50)
			t.expect(#ctx.log).toBe(2)
		end)

		t.it("turns duplicates into grades, then spare copies or Gold", function()
			local ctx = Fixtures.ctx()
			local p = Fixtures.profile(ctx)
			t.expect(Ledger.addUnit(p, ctx, "limitless_frost", "test").new).toBe(true)
			t.expect(Counters.get(p, "life", "UNITS_OWNED")).toBe(5)
			for grade = 1, 5 do
				t.expect(Ledger.addUnit(p, ctx, "yellow_flash", "test").grade).toBe(grade)
				Ledger.addUnit(p, ctx, "crimson_crow", "test")
			end
			t.expect(next(p.copies)).toBe(nil)
			t.expect(Ledger.addUnit(p, ctx, "crimson_crow", "test")).toEqual({
				id = "crimson_crow",
				new = false,
				gold = 400,
			})
			t.expect(p.wallet.GOLD).toBe(400)
			local uid = Ledger.addUnit(p, ctx, "yellow_flash", "summon").copy :: string
			t.expect(p.copies[uid].unitId).toBe("yellow_flash")
			t.expect(p.copies[uid].paid).toBe(false)
			p.commerce.robuxGems = true
			uid = Ledger.addUnit(p, ctx, "yellow_flash", "summon").copy :: string
			t.expect(p.copies[uid].paid).toBe(true)
			t.expect(p.roster.yellow_flash.grade).toBe(5)
			t.expect(p.wallet.AWAKEN_MAT).toBe(0)
		end)

		t.it("VIP adds gems from playing, and Gold instead where gems from Robux are barred", function()
			local ctx = Fixtures.ctx({ passes = { PASS_VIP = true } })
			local p = Fixtures.profile(ctx)
			t.expect(Ledger.grant(p, ctx, { resources = { FREE_GEMS = 100 } }, "code").resources.FREE_GEMS).toBe(100)
			t.expect(p.commerce.robuxGems).toBe(false)
			t.expect(Ledger.grant(p, ctx, { resources = { FREE_GEMS = 100 } }, "quest").resources.FREE_GEMS).toBe(125)
			t.expect(p.commerce.robuxGems).toBe(true)
			ctx.trials = { PASS_VIP = true }
			t.expect(Ledger.grant(p, ctx, { resources = { FREE_GEMS = 100 } }, "quest").resources.FREE_GEMS).toBe(100)
			ctx.trials, ctx.restricted = {}, true
			local granted = Ledger.grant(p, ctx, { resources = { FREE_GEMS = 100, GOLD = 40 } }, "quest")
			t.expect(granted.resources).toEqual({ FREE_GEMS = 100, GOLD = 50 })
		end)

		t.it("2x Drops doubles gear and ore from battles only", function()
			local ctx = Fixtures.ctx({ passes = { PASS_DOUBLE_DROPS = true } })
			local p = Fixtures.profile(ctx)
			local reward: any = { resources = { GEAR_ORE = 10, GOLD = 5 }, gear = { { defId = "weapon_common" } } }
			local granted = Ledger.grant(p, ctx, reward, "waves")
			t.expect(granted.resources).toEqual({ GEAR_ORE = 20, GOLD = 5 })
			t.expect(#granted.gear).toBe(2)
			t.expect(#reward.gear).toBe(1)
			t.expect(#Ledger.grant(p, ctx, reward, "check_in").gear).toBe(1)
			-- Robux never brings unique items.
			t.expect(#Ledger.grant(p, ctx, { gear = { { defId = "life_ring_rare" } } }, "story").gear).toBe(1)
		end)

		t.it("keeps gear that doesn't fit in the inbox", function()
			local ctx = Fixtures.ctx()
			local p = Fixtures.profile(ctx)
			local gear = {}
			for i = 1, 152 do
				gear[i] = { defId = "weapon_common" }
			end
			local granted = Ledger.grant(p, ctx, { gear = gear }, "test")
			t.expect(Ledger.gearCount(p)).toBe(150)
			t.expect(granted.toInbox).toBe(2)
			t.expect(#p.commerce.inbox).toBe(2)
		end)

		t.it("turns gear into ore once enough is waiting", function()
			local ctx = Fixtures.ctx()
			local p = Fixtures.profile(ctx)
			local defId = Table.sortedKeys(Gear.byId)[1]
			local gear = {}
			for i = 1, 150 + Economy.GEAR_MAIL_MAX + 3 do
				gear[i] = { defId = defId }
			end
			local granted = Ledger.grant(p, ctx, { gear = gear }, "test")
			t.expect(#p.commerce.inbox).toBe(Economy.GEAR_MAIL_MAX)
			t.expect(p.wallet.GEAR_ORE).toBe(3 * Upgrades.salvageOre(defId))
			t.expect(granted.resources.GEAR_ORE).toBe(p.wallet.GEAR_ORE)
		end)
	end)

	t.describe("Profile", function()
		t.it("fills in fields missing from old saves and keeps the rest", function()
			local old: any = Profile.new(1)
			old.wallet = { GOLD = 7 }
			old.commerce = nil
			local p = Profile.upgrade(old, 2)
			t.expect(p.wallet.GOLD).toBe(7)
			t.expect(p.wallet.FREE_GEMS).toBe(0)
			t.expect(#p.commerce.inbox).toBe(0)
			t.expect(p.createdAt).toBe(1)
		end)

		t.it("refuses saves from a newer version", function()
			local future: any = Profile.new(1)
			future.schemaVersion = 999
			t.expect(function()
				Profile.upgrade(future, 2)
			end).toThrow()
		end)
	end)

	t.describe("Meta.run", function()
		t.it("refuses unknown actions without touching the profile", function()
			local ctx = Fixtures.ctx()
			local p = Fixtures.profile(ctx)
			local before = Table.clone(p)
			local result, changed = Meta.run(p, ctx, "Nope.nope", {}, true)
			t.expect(result.ok).toBe(false)
			t.expect(#changed).toBe(0)
			t.expect(p).toEqual(before)
		end)

		t.it("starts a new day bucket without touching lifetime counts", function()
			local ctx = Fixtures.ctx()
			local p = Fixtures.profile(ctx)
			Meta.refresh(p, ctx)
			Counters.add(p, "BATTLES_WON", 3)
			ctx.now += Calendar.DAY
			Meta.refresh(p, ctx)
			t.expect(Counters.get(p, "day", "BATTLES_WON")).toBe(0)
			t.expect(Counters.get(p, "life", "BATTLES_WON")).toBe(3)
		end)

		t.it("keeps season progress when the flag drops out, and pays it out at the end", function()
			local def = Seasons.list[1]
			local ctx = Fixtures.ctx({ now = def.startsAt + 1 })
			local p = Fixtures.profile(ctx)
			Meta.refresh(p, ctx)
			t.expect(p.season.id).toBe(def.id)
			p.season.xp, p.season.premium = 1e6, true
			ctx.flags = table.clone(ctx.flags)
			ctx.flags.SEASON_PASS = false
			Meta.refresh(p, ctx)
			t.expect(p.season.premium).toBe(true)
			t.expect(p.season.xp).toBe(1e6)
			t.expect(#p.commerce.inbox).toBe(0)
			ctx.now = def.endsAt
			Meta.refresh(p, ctx)
			t.expect(p.season.id).toBe("")
			t.expect(#p.commerce.inbox).toBe(2) -- the free track, and the paid one
			Meta.refresh(p, ctx)
			t.expect(#p.commerce.inbox).toBe(2)
		end)
	end)
end
