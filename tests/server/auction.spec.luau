--!strict
-- The auction house on the real server scripts: several servers that share their
-- DataStores and MemoryStore, players who come and go, and outages.

local Ftue = require("../../src/shared/Meta/Domains/Ftue")
local task = require("@lune/task")

local Data = require("../../src/shared/Data/Auction")
local FakeServer = require("../lib/FakeServer")
local Fixtures = require("../lib/MetaFixtures")
local Ledger = require("../../src/shared/Meta/Ledger")
local Table = require("../../src/shared/Meta/Table")
local Units = require("../../src/shared/Data/Units")

local OPENS = Ftue.opensAt("AUCTION") :: string -- the stage that opens them

local MODULES = {
	["Services/CommerceService"] = { start = function() end } :: any,
}
local SELLER, BUYER = 1, 2
local PRICE = 600
local GEAR = { kind = "GEAR", rarity = "", unit = "", slot = "", quality = "", sort = "CHEAP", page = 1 }
local COPIES = { kind = "COPY", rarity = "", unit = "", slot = "", quality = "", sort = "CHEAP", page = 1 }

local function start(cloud: any, flags: any?, policies: any?): any
	cloud.stores.LiveConfig = { config = { flags = flags or { AUCTION = true } } }
	local server = FakeServer.new(cloud, { modules = table.clone(MODULES), startAt = Fixtures.NOW })
	server.policies = policies or {}
	server.boot()
	server.sessions = server.require("Services/SessionService")
	return server
end

-- A save nobody holds, of someone who may trade.
local function seed(cloud: any, userId: number, edit: ((any, any) -> ())?)
	local ctx = Fixtures.ctx()
	local data: any = Fixtures.profile(ctx, { GOLD = 50000 })
	ctx.newId = (function()
		local n = 0
		return function(): string
			n += 1
			return `item-{userId}-{n}`
		end
	end)()
	data.ftue.step = "DONE"
	data.story.stars[OPENS] = 1
	data.counters.life.values.DAYS_PLAYED = Data.MIN_DAYS
	for _ = 1, 4 do
		Ledger.grant(data, ctx, { gear = { { defId = "weapon_refined" } } }, "waves")
	end
	if edit then
		edit(data, ctx)
	end
	cloud.stores.Profiles = cloud.stores.Profiles or {}
	cloud.stores.Profiles[tostring(userId)] = {
		Data = data,
		MetaData = { ProfileCreateTime = 0, SessionLoadCount = 1, MetaTags = {} },
		RobloxMetaData = {},
		UserIds = {},
		GlobalUpdates = { 0, {} },
	}
end

local function enter(server: any, userId: number): any
	local player = server.join(userId)
	server.waitFor("the save to load", function()
		return server.sessions.get(player)
	end)
	server.waitFor("the auction house to notice", function()
		return server.request(player, "Auction.sync", {}).err ~= "NOT_READY"
	end)
	return player
end

local function profile(server: any, player: any): any
	return server.sessions.get(player).profile
end

local function savedOf(cloud: any, userId: number): any
	return cloud.stores.Profiles[tostring(userId)].Data
end

local function sell(server: any, player: any, uid: string, price: number?): any
	return server.request(player, "Auction.sell", { uid = uid, price = price or PRICE })
end

return function(t)
	t.describe("AuctionService", function()
		t.it("sells between servers and pays the seller", function()
			local cloud = FakeServer.cloud()
			seed(cloud, SELLER)
			seed(cloud, BUYER)
			local one, two = start(cloud), start(cloud)
			local seller, buyer = enter(one, SELLER), enter(two, BUYER)
			local listed = sell(one, seller, "item-1-1")
			t.expect(listed.data.live).toBe(true)
			local id = listed.data.listingId

			local page = two.request(buyer, "Auction.browse", GEAR).data
			t.expect(page.total).toBe(1)
			t.expect(page.cards[1].id).toBe(id)
			t.expect(page.cards[1].price).toBe(PRICE)
			t.expect(page.cards[1].item.id).toBe("weapon_refined")
			t.expect(page.cards[1].sellerName).toBe("Player 1")

			local bought = two.request(buyer, "Auction.buy", { listingId = id })
			t.expect(bought.ok).toBe(true)
			t.expect(profile(two, buyer).gear["item-1-1"] ~= nil).toBe(true)
			t.expect(profile(two, buyer).wallet.GOLD).toBe(50000 - PRICE)
			t.expect(two.request(buyer, "Auction.browse", GEAR).data.total).toBe(0)

			one.skew += 30 -- the message comes with the next save; opening the screen is faster
			one.request(seller, "Auction.sync", {})
			t.expect(profile(one, seller).auction.escrow[id].state).toBe("SOLD")
			local paid = one.request(seller, "Auction.collect", { listingId = id })
			t.expect(paid.data.gold).toBe(Data.payout(PRICE))
			t.expect(profile(one, seller).wallet.GOLD).toBe(50000 - Data.fee(PRICE) + Data.payout(PRICE))
			one.waitFor("both sides to be settled", function()
				local record = cloud.stores.AuctionListings[id]
				return record.sellerDone and record.buyerDone
			end)
			one.close()
			two.close()
		end)

		t.it("tells a seller who was away", function()
			local cloud = FakeServer.cloud()
			seed(cloud, SELLER)
			seed(cloud, BUYER)
			local one = start(cloud)
			local seller = enter(one, SELLER)
			local id = sell(one, seller, "item-1-1").data.listingId
			one.leave(seller)
			one.close()

			local two = start(cloud)
			local buyer = enter(two, BUYER)
			t.expect(two.request(buyer, "Auction.buy", { listingId = id }).ok).toBe(true)
			two.close()

			local three = start(cloud)
			local again = enter(three, SELLER)
			three.waitFor("the news", function()
				return profile(three, again).auction.escrow[id].state == "SOLD"
			end)
			t.expect(three.request(again, "Auction.collect", { listingId = id }).ok).toBe(true)
			t.expect(three.request(again, "Auction.collect", { listingId = id }).err).toBe("ALREADY_CLAIMED")
			three.close()
			t.expect(savedOf(cloud, SELLER).wallet.GOLD).toBe(50000 - Data.fee(PRICE) + Data.payout(PRICE))
		end)

		t.it("works without the index, and fills it again", function()
			local cloud = FakeServer.cloud()
			seed(cloud, SELLER)
			seed(cloud, BUYER)
			local server = start(cloud)
			local other = start(cloud)
			local seller, buyer = enter(server, SELLER), enter(other, BUYER)
			cloud.mapsFailing = true
			local id = sell(server, seller, "item-1-1").data.listingId
			t.expect(other.request(buyer, "Auction.browse", GEAR).err).toBe("MARKET_BUSY")
			cloud.mapsFailing = false
			server.skew += 30
			server.request(seller, "Auction.sync", {})
			other.skew += 60
			t.expect(other.request(buyer, "Auction.browse", GEAR).data.cards[1].id).toBe(id)
			server.close()
			other.close()
		end)

		t.it("keeps one player from using up everybody's turns", function()
			local cloud = FakeServer.cloud()
			seed(cloud, SELLER)
			seed(cloud, BUYER)
			local server = start(cloud)
			local seller, pest = enter(server, SELLER), enter(server, BUYER)
			for i = 1, 60 do
				server.skew += 5
				t.expect(server.request(pest, "Auction.buy", { listingId = `made-up-{i}` }).err).toBe("LISTING_GONE")
			end
			t.expect(sell(server, seller, "item-1-1").ok).toBe(true)
			server.close()
		end)

		t.it("takes a leftover card off when someone taps it", function()
			local cloud = FakeServer.cloud()
			seed(cloud, SELLER)
			seed(cloud, BUYER)
			local server = start(cloud)
			local seller, buyer = enter(server, SELLER), enter(server, BUYER)
			local id = sell(server, seller, "item-1-1").data.listingId
			local map = cloud.maps["Auction:GEAR:weapon_refined"]
			local card = Table.clone(map[id])
			t.expect(server.request(seller, "Auction.takeBack", { listingId = id }).ok).toBe(true)
			map[id] = card
			t.expect(server.request(buyer, "Auction.buy", { listingId = id }).err).toBe("LISTING_GONE")
			t.expect(map[id]).toBe(nil)
			t.expect(server.request(buyer, "Auction.buy", { listingId = "never" }).err).toBe("LISTING_GONE")
			t.expect(profile(server, buyer).wallet.GOLD).toBe(50000)
			t.expect(profile(server, seller).gear["item-1-1"] ~= nil).toBe(true)
			server.close()
		end)

		t.it("keeps the Gold safe through an outage and finishes afterwards", function()
			local cloud = FakeServer.cloud()
			seed(cloud, SELLER)
			seed(cloud, BUYER)
			local server = start(cloud)
			local seller, buyer = enter(server, SELLER), enter(server, BUYER)
			local id = sell(server, seller, "item-1-1").data.listingId
			local result: any = nil
			task.spawn(function()
				result = server.request(buyer, "Auction.buy", { listingId = id })
			end)
			server.waitFor("the order", function()
				return profile(server, buyer).auction.order
			end)
			cloud.failing = true
			server.waitFor("an answer", function()
				return result
			end)
			if result.data.pending then
				t.expect(profile(server, buyer).wallet.GOLD).toBe(50000 - PRICE)
			end
			cloud.failing = false
			server.waitFor("the item", function()
				return profile(server, buyer).gear["item-1-1"]
			end)
			t.expect(profile(server, buyer).auction.order).toBe(nil)
			server.close()
			t.expect(savedOf(cloud, BUYER).wallet.GOLD).toBe(50000 - PRICE)
		end)

		t.it("a server that dies in the middle never loses or doubles anything", function()
			for _, delay in { 0, 0.002, 0.004, 0.006, 0.01, 0.02 } do
				local cloud = FakeServer.cloud()
				seed(cloud, SELLER)
				seed(cloud, BUYER)
				local first, home = start(cloud), start(cloud)
				local seller, buyer = enter(home, SELLER), enter(first, BUYER)
				local id = sell(home, seller, "item-1-1").data.listingId
				task.spawn(first.request, buyer, "Auction.buy", { listingId = id })
				task.wait(delay)
				first.crash()

				local second = start(cloud)
				second.skew = 3600 -- long enough to take the save over
				local again = enter(second, BUYER)
				second.waitFor("the order to end", function()
					return profile(second, again).auction.order == nil
				end)
				local p = profile(second, again)
				local sold = cloud.stores.AuctionListings[id].state == "SOLD"
				t.expect(p.gear["item-1-1"] ~= nil).toBe(sold)
				t.expect(p.wallet.GOLD).toBe(if sold then 50000 - PRICE else 50000)
				local back = home.request(seller, "Auction.takeBack", { listingId = id })
				t.expect(back.ok).toBe(not sold)
				second.close()
				home.close()
			end
		end)

		t.it("shows and sells paid copies only to players Roblox allows", function()
			local cloud = FakeServer.cloud()
			local function withCopies(p: any, ctx: any)
				for _ = 1, 6 do
					Ledger.addUnit(p, ctx, "yellow_flash", "paid_summon")
				end
			end
			seed(cloud, SELLER, withCopies)
			seed(cloud, BUYER)
			seed(cloud, 3)
			seed(cloud, 4)
			seed(cloud, 5, withCopies)
			local free = { ArePaidRandomItemsRestricted = false, IsPaidItemTradingAllowed = true }
			local server = start(cloud, nil, {
				[SELLER] = free,
				[BUYER] = free,
				[3] = { ArePaidRandomItemsRestricted = false, IsPaidItemTradingAllowed = false },
				[4] = { ArePaidRandomItemsRestricted = true, IsPaidItemTradingAllowed = true },
				[5] = { ArePaidRandomItemsRestricted = false, IsPaidItemTradingAllowed = false },
			})
			local seller, buyer = enter(server, SELLER), enter(server, BUYER)
			local barred, restricted, mute = enter(server, 3), enter(server, 4), enter(server, 5)
			local function copyOf(player: any): string
				return next(profile(server, player).copies) :: any
			end
			t.expect(sell(server, mute, copyOf(mute), 10000).err).toBe("TRADE_RESTRICTED")
			local uid = copyOf(seller)
			local id = sell(server, seller, uid, 10000).data.listingId
			for _, player in { barred, restricted } do
				t.expect(server.request(player, "Auction.browse", COPIES).data.total).toBe(0)
				t.expect(server.request(player, "Auction.buy", { listingId = id }).err).toBe("TRADE_RESTRICTED")
			end
			t.expect(server.request(buyer, "Auction.browse", COPIES).data.total).toBe(1)
			local bought = server.request(buyer, "Auction.buy", { listingId = id })
			t.expect(bought.data.added.copy).toBe(uid)
			server.close()
		end)

		t.it("has a kill switch that still gives everything back", function()
			local cloud = FakeServer.cloud()
			seed(cloud, SELLER)
			seed(cloud, BUYER)
			local server = start(cloud)
			local seller = enter(server, SELLER)
			local id = sell(server, seller, "item-1-1").data.listingId
			server.close()

			local closed = start(cloud, { AUCTION = true, AUCTION_OPEN = false })
			local again, buyer = enter(closed, SELLER), enter(closed, BUYER)
			t.expect(sell(closed, again, "item-1-2").err).toBe("MARKET_CLOSED")
			t.expect(closed.request(buyer, "Auction.buy", { listingId = id }).err).toBe("MARKET_CLOSED")
			t.expect(closed.request(buyer, "Auction.browse", GEAR).err).toBe("MARKET_CLOSED")
			t.expect(closed.request(again, "Auction.takeBack", { listingId = id }).ok).toBe(true)
			t.expect(profile(closed, again).gear["item-1-1"] ~= nil).toBe(true)
			closed.close()
		end)

		t.it("doesn't exist while the feature is off", function()
			local cloud = FakeServer.cloud()
			seed(cloud, SELLER)
			local server = start(cloud, { AUCTION = false })
			local player = enter(server, SELLER)
			for name, args in
				{
					["Auction.browse"] = GEAR,
					["Auction.price"] = { kind = "GEAR", id = "weapon_refined" },
					["Auction.sync"] = {},
					["Auction.sell"] = { uid = "item-1-1", price = PRICE },
					["Auction.buy"] = { listingId = "x" },
					["Auction.takeBack"] = { listingId = "x" },
					["Auction.collect"] = { listingId = "x" },
				} :: { [string]: any }
			do
				t.expect(server.request(player, name, args).err).toBe("FEATURE_OFF")
			end
			server.close()
		end)

		t.it("learns the usual price from sales", function()
			local cloud = FakeServer.cloud()
			seed(cloud, SELLER)
			for userId = 2, 4 do
				seed(cloud, userId)
			end
			local server = start(cloud)
			local seller = enter(server, SELLER)
			local ask = { kind = "GEAR", id = "weapon_refined" }
			for n = 1, 3 do
				local id = sell(server, seller, `item-1-{n}`, 750).data.listingId
				t.expect(server.request(enter(server, n + 1), "Auction.buy", { listingId = id }).ok).toBe(true)
			end
			server.waitFor("the sales to be noted", function()
				local sales = (cloud.stores.AuctionPrices or {})["GEAR:weapon_refined"]
				return sales and #sales == 3
			end)
			local percent = server.request(seller, "Auction.price", ask).data.percent
			t.expect(Data.suggest({ kind = "GEAR", id = "weapon_refined", paid = false, level = 0 }, percent)).toBe(750)
			-- A unique item is priced by its shared shelf.
			t.expect(server.request(seller, "Auction.price", { kind = "GEAR", id = "rusty_hook_legendary" }).err)
				.toBe(nil)
			t.expect(server.request(seller, "Auction.price", { kind = "GEAR", id = "nothing" }).err).toBe("BAD_ARGS")
			server.close()
		end)

		t.it("works in Studio without DataStores", function()
			local cloud = FakeServer.cloud()
			local server = FakeServer.new(cloud, { modules = table.clone(MODULES), studio = true, apiAccess = false })
			server.boot()
			server.sessions = server.require("Services/SessionService")
			local function trader(userId: number): any
				local player = enter(server, userId)
				local p = profile(server, player)
				p.ftue.step = "DONE"
				p.story.stars[OPENS] = 1
				p.counters.life.values.DAYS_PLAYED = Data.MIN_DAYS
				p.wallet.GOLD = 5000
				return player
			end
			local seller, buyer = trader(SELLER), trader(BUYER)
			local uid = Ledger.grant(
				profile(server, seller),
				Fixtures.ctx(),
				{ gear = { { defId = "weapon_refined" } } },
				"waves"
			).gear[1]
			t.expect(sell(server, seller, uid).data.live).toBe(true)
			local card = server.request(buyer, "Auction.browse", GEAR).data.cards[1]
			t.expect(server.request(buyer, "Auction.buy", { listingId = card.id }).ok).toBe(true)
			t.expect(profile(server, buyer).gear[uid] ~= nil).toBe(true)
			server.close()
		end)
	end)

	t.describe("AuctionIndex", function()
		local Index = FakeServer.new(FakeServer.cloud()).require("Lib/AuctionIndex")
		local function card(id: string, price: number, expiresAt: number?): any
			return {
				id = id,
				sellerId = 1,
				sellerName = "A",
				price = price,
				expiresAt = expiresAt or 100,
				item = { kind = "GEAR", id = "weapon_common", paid = id == "paid" },
			}
		end

		t.it("finds the shelves of a filter", function()
			local function shelves(filter: any): number
				local full = table.clone(GEAR) :: any
				for key, value in filter do
					full[key] = value
				end
				return #Index.shelves(full)
			end
			t.expect(shelves({})).toBe(20) -- 12 plain ones, and unique ones by slot and quality
			t.expect(shelves({ slot = "WEAPON" })).toBe(8)
			t.expect(shelves({ slot = "CHARM", quality = "EPIC" })).toBe(3)
			local mythics = 0
			for _, unitId in Units.roster do
				mythics += if Units.byId[unitId].rarity == "MYTHIC" then 1 else 0
			end
			t.expect(shelves({ kind = "COPY", rarity = "MYTHIC" })).toBe(mythics)
			t.expect(shelves({ kind = "COPY", unit = "yellow_flash" })).toBe(1)
			t.expect(shelves({ kind = "COPY", rarity = "RARE" })).toBe(0)
			t.expect(shelves({ kind = "PET" })).toBe(0)
		end)

		t.it("puts shelves together, without what is over or not allowed", function()
			local lists = { { card("a", 5), card("b", 2), card("old", 1, 10) }, { card("c", 3), card("paid", 4) } }
			local function ids(page: any): string
				local out = {}
				for i, item in page.cards do
					out[i] = item.id
				end
				return table.concat(out, " ")
			end
			local function allowed(item: any): boolean
				return not item.item.paid
			end
			t.expect(ids(Index.page(lists, false, 1, 50, allowed))).toBe("b c a")
			t.expect(ids(Index.page(lists, true, 1, 50, allowed))).toBe("a c b")
			local many = {}
			for i = 1, 30 do
				many[i] = card(`{100 + i}`, i)
			end
			local last = Index.page({ many }, false, 99, 50, allowed)
			t.expect(last.page).toBe(3)
			t.expect(last.pages).toBe(3)
			t.expect(#last.cards).toBe(6)
			t.expect(last.total).toBe(30)
		end)

		t.it("packs a card small and gets it back whole", function()
			local packed = Index.pack({
				id = "x",
				sellerId = 7,
				sellerName = "MoonRunner",
				price = 90,
				expiresAt = 500,
				item = { kind = "GEAR", id = "charm_hp_common", uid = "u", level = 4, secondary = "ATK", paid = false },
			})
			local back = Index.unpack("GEAR:charm_hp_common", "x", 90, packed)
			t.expect(back.item.id).toBe("charm_hp_common")
			t.expect(back.item.level).toBe(4)
			t.expect(back.item.paid).toBe(false)
			t.expect(back.sellerName).toBe("MoonRunner")
		end)

		t.it("keeps the unique items of a kind on one shelf, and knows them apart", function()
			local shelf = "GEAR:item_WEAPON_LEGENDARY"
			for _, id in { "rusty_hook_legendary", "bell_blade_legendary" } do
				local item: any = { kind = "GEAR", id = id, uid = "u", level = 2, secondary = "HP", paid = false }
				t.expect(Data.shelf(item)).toBe(shelf)
				local packed = Index.pack({
					id = "x",
					sellerId = 7,
					sellerName = "MoonRunner",
					price = 90,
					expiresAt = 500,
					item = item,
				})
				t.expect(Index.unpack(shelf, "x", 90, packed).item.id).toBe(id)
				t.expect(Index.known(Index.unpack(shelf, "x", 90, packed))).toBe(true)
				packed.i = "weapon_from_next_year"
				t.expect(Index.known(Index.unpack(shelf, "x", 90, packed))).toBe(false)
			end
			t.expect(Data.shelf({ kind = "GEAR", id = "weapon_astral" } :: any)).toBe("GEAR:weapon_astral")
		end)

		t.it("notes a sale once and keeps the newest", function()
			local sales: any = nil
			for i = 1, 25 do
				sales = Index.addSale(sales, {
					id = tostring(i),
					price = 500,
					item = { kind = "GEAR", id = "weapon_refined", level = 0 },
				})
			end
			t.expect(#sales).toBe(Data.SALES_KEPT)
			t.expect(sales[1].id).toBe("25")
			t.expect(Index.addSale(sales, { id = "25" })).toBe(nil)
			t.expect(Index.usual(sales)).toBe(100)
		end)
	end)
end
