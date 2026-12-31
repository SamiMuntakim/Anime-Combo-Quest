--!strict
-- The auction house's rules for one player: what may be sold and bought, prices,
-- limits, and what every step does to the profile.

local Auction = require("../../src/shared/Meta/Domains/Auction")
local Data = require("../../src/shared/Data/Auction")
local Economy = require("../../src/shared/Data/Economy")
local Fixtures = require("../lib/MetaFixtures")
local Ftue = require("../../src/shared/Meta/Domains/Ftue")
local Gear = require("../../src/shared/Data/Gear")
local Ledger = require("../../src/shared/Meta/Ledger")
local Meta = require("../../src/shared/Meta")
local Types = require("../../src/shared/Meta/Types")
local Units = require("../../src/shared/Data/Units")

local OPENS = Ftue.opensAt("AUCTION") :: string -- the stage that opens them

local ME, SELLER = 1, 2 ^ 33

return function(t)
	local function trader(ctx: Types.Ctx, gold: number?): Types.Profile
		local p = Fixtures.profile(ctx, { GOLD = gold or 100000 })
		p.ftue.step = "DONE"
		p.story.stars[OPENS] = 1
		p.counters.life.values.DAYS_PLAYED = Data.MIN_DAYS
		return p
	end

	local function run(p: Types.Profile, ctx: Types.Ctx, action: string, args: any): any
		return (Meta.run(p, ctx, action, args))
	end

	local function drop(p: Types.Profile, ctx: Types.Ctx, source: string?, options: any?): string
		return Ledger.grant(p, ctx, { gear = { { defId = "weapon_refined" } } }, source or "waves", options).gear[1]
	end

	local function copies(p: Types.Profile, ctx: Types.Ctx, unitId: string, source: string): string
		if not p.roster[unitId] then
			Ledger.addUnit(p, ctx, unitId, source)
		end
		return Ledger.addUnit(p, ctx, unitId, source).copy :: string
	end

	local function goods(id: string, paid: boolean?): any
		return {
			kind = if Units.byId[id] then "COPY" else "GEAR",
			id = id,
			uid = "sold-1",
			origin = "paid_summon",
			paid = paid == true,
			createdAt = 77,
			level = if Gear.byId[id] then 3 else nil,
			secondary = if Gear.byId[id] then "HP" else nil,
		}
	end

	local function reserve(p: Types.Profile, ctx: Types.Ctx, item: any, price: number, seller: number?): any
		return run(p, ctx, "Auction.reserve", {
			userId = ME,
			sellerId = seller or SELLER,
			listingId = "listing",
			item = item,
			price = price,
		})
	end

	t.describe("Auction items", function()
		t.it("lets repeat drops be sold and keeps one-time gear", function()
			local ctx = Fixtures.ctx()
			local p = trader(ctx)
			for source, bound in
				{
					waves = false,
					event = false,
					raid = false,
					story = true,
					check_in = true,
					event_shop = true,
					star_chest = true,
					inbox = true,
				}
			do
				t.expect(p.gear[drop(p, ctx, source)].bound).toBe(bound)
			end
			t.expect(Auction.keeps(p, ctx, drop(p, ctx, "story"))).toBe("ITEM_BOUND")
			t.expect(Auction.keeps(p, ctx, drop(p, ctx))).toBe(nil)
		end)

		t.it("marks what 2x Drops added as paid for", function()
			local ctx = Fixtures.ctx({ passes = { PASS_DOUBLE_DROPS = true } })
			local p = trader(ctx)
			local got = Ledger.grant(p, ctx, { gear = { { defId = "weapon_refined" } } }, "waves").gear
			t.expect(#got).toBe(2)
			t.expect(p.gear[got[1]].paidDerived).toBe(false)
			t.expect(p.gear[got[2]].paidDerived).toBe(true)
		end)

		t.it("keeps what is worn, loved or somebody else's", function()
			local ctx = Fixtures.ctx()
			local p = trader(ctx)
			local uid = drop(p, ctx)
			p.gear[uid].favorite = true
			t.expect(Auction.keeps(p, ctx, uid)).toBe("GEAR_FAVORITE")
			p.gear[uid].favorite = false
			p.roster.yellow_flash.weapon = uid
			t.expect(Auction.keeps(p, ctx, uid)).toBe("GEAR_EQUIPPED")
			t.expect(Auction.keeps(p, ctx, "yellow_flash")).toBe("ITEM_NOT_FOUND")
			t.expect(run(p, ctx, "Auction.list", { uid = "yellow_flash", price = 10000 }).err).toBe("ITEM_NOT_FOUND")
			t.expect(#Auction.sellable(p, ctx)).toBe(0)
		end)

		t.it("asks Roblox about things Robux may have paid for", function()
			local ctx = Fixtures.ctx()
			local p = trader(ctx)
			local paid = copies(p, ctx, "yellow_flash", "paid_summon")
			local free = copies(p, ctx, "lightning_avenger", "summon")
			t.expect(Auction.keeps(p, ctx, paid)).toBe(nil)
			local barred = Fixtures.ctx({ canTrade = false })
			t.expect(Auction.keeps(p, barred, paid)).toBe("TRADE_RESTRICTED")
			t.expect(Auction.keeps(p, barred, free)).toBe(nil)
			t.expect(run(p, barred, "Auction.list", { uid = paid, price = 10000 }).err).toBe("TRADE_RESTRICTED")

			local item, plain = goods("yellow_flash", true), goods("yellow_flash", false)
			t.expect(reserve(p, barred, item, 10000).err).toBe("TRADE_RESTRICTED")
			t.expect(reserve(p, Fixtures.ctx({ restricted = true }), item, 10000).err).toBe("TRADE_RESTRICTED")
			t.expect(reserve(p, Fixtures.ctx({ restricted = true, canTrade = false }), plain, 10000).ok).toBe(true)
		end)
	end)

	t.describe("Auction prices", function()
		t.it("stay in a sensible range for every item", function()
			for _, id in { "yellow_flash", "limitless_frost", table.unpack(Gear.order) } do
				local item = goods(id)
				local low, high = Data.range(item)
				t.expect(low > 0 and low % 1 == 0 and high % 1 == 0).toBe(true)
				local suggested = Data.suggest(item)
				t.expect(low < suggested and suggested < high).toBe(true)
				t.expect(Data.suggest(item, 1)).toBe(low)
				t.expect(Data.suggest(item, 100000)).toBe(high)
				t.expect(Data.payout(low) + Data.payout(low) % 1).toBe(Data.payout(low))
			end
		end)

		t.it("grow with the upgrades that went in", function()
			local item = goods("weapon_common")
			item.level = 0
			local base = Data.worth(item)
			item.level = Economy.GEAR_MAX_LEVEL
			local spent = 0
			for _, step in Economy.GEAR_UPGRADE do
				spent += step.gold + step.ore * Data.ORE_WORTH
			end
			t.expect(Data.worth(item)).toBe(base + spent)
		end)

		t.it("follow the middle of recent sales, not one odd sale", function()
			t.expect(Data.middle({ 90, 110 })).toBe(nil)
			t.expect(Data.middle({ 300, 80, 90, 100, 300 })).toBe(100)
			local item = goods("weapon_refined")
			t.expect(Data.percent(item, Data.suggest(item, 150))).toBe(150)
		end)

		t.it("take 2% (at least 10) for listing and 8% of the sale", function()
			t.expect(Data.fee(100)).toBe(10)
			t.expect(Data.fee(10000)).toBe(200)
			t.expect(Data.payout(10000)).toBe(9200)
			t.expect(Data.payout(75)).toBe(69)
		end)
	end)

	t.describe("Auction selling", function()
		t.it("moves the item into escrow and takes the fee in one step", function()
			local ctx = Fixtures.ctx()
			local p = trader(ctx, 1000)
			local uid = drop(p, ctx)
			p.gear[uid].level = 2
			local _, high = Data.range(Ledger.item(p, uid) :: any)
			for _, bad in { 0, -5, 1, high + 1, 600.5 } do
				t.expect(run(p, ctx, "Auction.list", { uid = uid, price = bad }).err).toBe("BAD_PRICE")
			end
			t.expect(p.wallet.GOLD).toBe(1000)
			local id = run(p, ctx, "Auction.list", { uid = uid, price = 900 }).data.listingId
			local listing = p.auction.escrow[id]
			t.expect(p.gear[uid]).toBe(nil)
			t.expect(p.wallet.GOLD).toBe(1000 - Data.fee(900))
			t.expect(listing.item.uid).toBe(uid)
			t.expect(listing.item.level).toBe(2)
			t.expect(listing.payout).toBe(Data.payout(900))
			t.expect(run(p, ctx, "Auction.list", { uid = uid, price = 900 }).err).toBe("ITEM_NOT_FOUND")
			t.expect(run(p, ctx, "Auction.collect", { listingId = id }).err).toBe("NOT_FINISHED")

			run(p, ctx, "Auction.mark", { listingId = id, state = "EXPIRED" })
			run(p, ctx, "Auction.mark", { listingId = id, state = "SOLD" }) -- the first end stands
			t.expect(run(p, ctx, "Auction.collect", { listingId = id }).ok).toBe(true)
			t.expect(p.gear[uid].level).toBe(2)
			t.expect(p.gear[uid].bound).toBe(false)
			t.expect(p.gear[uid].origin).toBe("waves")
			t.expect(run(p, ctx, "Auction.collect", { listingId = id }).err).toBe("ALREADY_CLAIMED")
		end)

		t.it("needs the Gold for the fee", function()
			local ctx = Fixtures.ctx()
			local p = trader(ctx, 9)
			local uid = drop(p, ctx)
			t.expect(run(p, ctx, "Auction.list", { uid = uid, price = 500 }).err).toBe("NOT_ENOUGH_GOLD")
			t.expect(p.gear[uid] ~= nil).toBe(true)
		end)

		t.it("has room for 5 at once and 10 a day", function()
			local ctx = Fixtures.ctx()
			local p = trader(ctx)
			for n = 1, Data.DAY_LISTINGS do
				local id = run(p, ctx, "Auction.list", { uid = drop(p, ctx), price = 500 }).data.listingId
				if n % Data.MAX_LISTINGS == 0 then
					local full = run(p, ctx, "Auction.list", { uid = drop(p, ctx), price = 500 })
					t.expect(full.err).toBe("LISTINGS_FULL")
					for listingId in table.clone(p.auction.escrow) do
						run(p, ctx, "Auction.mark", { listingId = listingId, state = "CANCELLED" })
						run(p, ctx, "Auction.collect", { listingId = listingId })
					end
				end
				t.expect(id ~= nil).toBe(true)
			end
			t.expect(run(p, ctx, "Auction.list", { uid = drop(p, ctx), price = 500 }).err).toBe("SELL_LIMIT")
			ctx.now += 86400
			t.expect(run(p, ctx, "Auction.list", { uid = drop(p, ctx), price = 500 }).ok).toBe(true)
		end)

		t.it("says what waits: Gold first, then items, then what is still up", function()
			local ctx = Fixtures.ctx()
			local p = trader(ctx)
			local ids = {}
			for i = 1, 3 do
				ids[i] = run(p, ctx, "Auction.list", { uid = drop(p, ctx), price = 500 }).data.listingId
			end
			t.expect(Auction.waiting(p, ctx.now)).toBe(false)
			run(p, ctx, "Auction.mark", { listingId = ids[2], state = "CANCELLED" })
			run(p, ctx, "Auction.mark", { listingId = ids[3], state = "SOLD" })
			t.expect(Auction.waiting(p, ctx.now)).toBe(true)
			t.expect(table.concat(Auction.listings(p, ctx.now), " ")).toBe(`{ids[3]} {ids[2]} {ids[1]}`)
			t.expect(Auction.status(p.auction.escrow[ids[1]], ctx.now + Data.HOURS * 3600)).toBe("BACK")
		end)
	end)

	t.describe("Auction buying", function()
		t.it("sets the Gold aside, and gives it back if it falls through", function()
			local ctx = Fixtures.ctx()
			local p = trader(ctx, 1000)
			local order = reserve(p, ctx, goods("weapon_refined"), 700)
			t.expect(p.wallet.GOLD).toBe(300)
			t.expect(p.counters.life.values.GOLD_SPENT).toBe(nil)
			t.expect(reserve(p, ctx, goods("weapon_refined"), 100).err).toBe("ORDER_PENDING")
			t.expect(run(p, ctx, "Auction.release", { orderId = "other" }).ok).toBe(false)
			t.expect(run(p, ctx, "Auction.release", { orderId = order.data.orderId }).ok).toBe(true)
			t.expect(p.wallet.GOLD).toBe(1000)
			t.expect(p.auction.today.bought).toBe(0)
			t.expect(run(p, ctx, "Auction.release", { orderId = order.data.orderId }).ok).toBe(false)
			t.expect(run(p, ctx, "Auction.deliver", { orderId = order.data.orderId }).ok).toBe(false)
			t.expect(p.wallet.GOLD).toBe(1000)
		end)

		t.it("does with a copy what it said it would", function()
			local ctx = Fixtures.ctx()
			local p = trader(ctx, 1000000)
			local function buy(unitId: string): any
				p.auction.today.sellers = {}
				local expected = Auction.outcome(p, goods(unitId))
				local order = reserve(p, ctx, goods(unitId, true), 10000)
				local added = run(p, ctx, "Auction.deliver", { orderId = order.data.orderId }).data.added
				t.expect(expected.kind == "NEW").toBe(added.new)
				t.expect(expected.kind == "COPY").toBe(added.copy ~= nil)
				return added
			end
			t.expect(buy("limitless_frost").new).toBe(true)
			t.expect(Auction.outcome(p, goods("limitless_frost")).useful).toBe(true)
			local uid = buy("limitless_frost").copy
			local copy = p.copies[uid]
			t.expect(uid).toBe("sold-1") -- the same copy, with its history
			t.expect(copy.paid).toBe(true)
			t.expect(copy.originSource).toBe("paid_summon")
			t.expect(copy.createdAt).toBe(77)
			p.roster.limitless_frost.grade = Economy.GRADE_MAX
			t.expect(Auction.outcome(p, goods("limitless_frost")).useful).toBe(false)
		end)

		t.it("never sells Rare or Epic copies", function()
			local ctx = Fixtures.ctx()
			local p = trader(ctx)
			local epic = Ledger.addUnit(p, ctx, "crimson_crow", "summon").copy :: string
			local legendary = Ledger.addUnit(p, ctx, "yellow_flash", "summon").copy :: string
			t.expect(Auction.keeps(p, ctx, epic)).toBe("COPY_NOT_SOLD")
			t.expect(Auction.keeps(p, ctx, legendary)).toBe(nil)
			t.expect(#Auction.sellable(p, ctx)).toBe(1)
		end)

		t.it("brings gear as it was", function()
			local ctx = Fixtures.ctx()
			local p = trader(ctx)
			local order = reserve(p, ctx, goods("weapon_refined", true), 700)
			run(p, ctx, "Auction.deliver", { orderId = order.data.orderId })
			local item = p.gear["sold-1"]
			t.expect(item.level).toBe(3)
			t.expect(item.secondary).toBe("HP")
			t.expect(item.paidDerived).toBe(true)
			t.expect(item.favorite).toBe(false)
		end)

		t.it("has limits, so accounts can't pour Gold into one", function()
			local ctx = Fixtures.ctx()
			local p = trader(ctx, 1000000)
			local function buyFrom(seller: number): any
				local order = reserve(p, ctx, goods("charm_hp_common"), 150, seller)
				if order.ok then
					run(p, ctx, "Auction.deliver", { orderId = order.data.orderId })
				end
				return order
			end
			t.expect(buyFrom(ME).err).toBe("OWN_LISTING")
			for _ = 1, Data.DAY_SAME_SELLER do
				t.expect(buyFrom(SELLER).ok).toBe(true)
			end
			t.expect(buyFrom(SELLER).err).toBe("SELLER_LIMIT")
			for n = Data.DAY_SAME_SELLER + 1, Data.DAY_PURCHASES do
				t.expect(buyFrom(SELLER + n).ok).toBe(true)
			end
			t.expect(buyFrom(SELLER + 100).err).toBe("BUY_LIMIT")
			ctx.now += 86400
			t.expect(buyFrom(SELLER).ok).toBe(true)
		end)

		t.it("needs room and Gold", function()
			local ctx = Fixtures.ctx()
			local p = trader(ctx, 100)
			t.expect(reserve(p, ctx, goods("weapon_refined"), 101).err).toBe("NOT_ENOUGH_GOLD")
			for _ = 1, Ledger.gearCapacity(ctx) do
				drop(p, ctx)
			end
			t.expect(reserve(p, ctx, goods("weapon_refined"), 50).err).toBe("GEAR_BAG_FULL")
		end)
	end)

	t.describe("Auction doors", function()
		t.it("open after chapter 2 and some days of playing", function()
			local ctx = Fixtures.ctx()
			local p = trader(ctx)
			local uid = drop(p, ctx)
			local function list(with: Types.Ctx): any
				return run(p, with, "Auction.list", { uid = uid, price = 500 }).err
			end
			p.counters.life.values.DAYS_PLAYED = Data.MIN_DAYS - 2
			t.expect(Auction.daysLeft(p)).toBe(2)
			t.expect(list(ctx)).toBe("TRADER_TOO_NEW")
			p.counters.life.values.DAYS_PLAYED = Data.MIN_DAYS
			p.story.stars[OPENS] = nil
			t.expect(list(ctx)).toBe("AUCTION_LOCKED")
			p.story.stars[OPENS] = 1
			ctx.flags.AUCTION = false
			t.expect(list(ctx)).toBe("FEATURE_OFF")
		end)

		t.it("close with the kill switch, but let everyone collect", function()
			local ctx = Fixtures.ctx()
			local p = trader(ctx)
			local id = run(p, ctx, "Auction.list", { uid = drop(p, ctx), price = 500 }).data.listingId
			local order = reserve(p, ctx, goods("weapon_refined"), 700)
			ctx.flags.AUCTION_OPEN = false
			t.expect(run(p, ctx, "Auction.list", { uid = drop(p, ctx), price = 500 }).err).toBe("MARKET_CLOSED")
			run(p, ctx, "Auction.mark", { listingId = id, state = "SOLD" })
			t.expect(run(p, ctx, "Auction.collect", { listingId = id }).ok).toBe(true)
			t.expect(run(p, ctx, "Auction.release", { orderId = order.data.orderId }).ok).toBe(true)
			t.expect(reserve(p, ctx, goods("weapon_refined"), 700).err).toBe("MARKET_CLOSED")
		end)

		t.it("aren't there for a client to push by itself", function()
			local ctx = Fixtures.ctx()
			local p = trader(ctx)
			for name in Auction.actions do
				local result = Meta.run(p, ctx, `Auction.{name}`, {}, true)
				t.expect((result :: any).err).toBe("UNKNOWN_ACTION")
			end
		end)
	end)
end
