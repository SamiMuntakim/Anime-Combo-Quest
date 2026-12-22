--!strict
-- The real CommerceService on a fake Roblox: receipts, crashes and outages in
-- the middle of a purchase, gifts, refunds and pass trials.

local roblox = require("@lune/roblox")
local task = require("@lune/task")

local FakeServer = require("../lib/FakeServer")
local Fixtures = require("../lib/MetaFixtures")
local Products = require("../../src/shared/Data/Products")
local Table = require("../../src/shared/Meta/Table")

local GRANTED = roblox.Enum.ProductPurchaseDecision.PurchaseGranted
local HELPER = "PRODUCT_XP_5"
local GIFT = "GIFT_SKIN_EDITION_YELLOW_FLASH_LANTERN"
local GIFT_ID = "skin_yellow_flash_lantern"

return function(t)
	-- Every product, as if it had been created on Roblox.
	local products: any = table.clone(Products :: any)
	products.byProductId = {}
	local function publish(on: boolean)
		for i, skuId in Products.order do
			local def = Products.byId[skuId]
			def.robloxId = if on then 1000 + i else 0
			if on and def.kind ~= "PASS" then
				products.byProductId[def.robloxId] = def
			end
		end
	end

	local function newCloud(players: number): any
		local cloud = FakeServer.cloud()
		local features = { SHOP_EXPANDED = true, GIFTS = true }
		cloud.stores.LiveConfig = { config = { flags = features } }
		cloud.stores.Profiles = {}
		cloud.stores.Refunds = {}
		for userId = 1, players do
			cloud.stores.Profiles[tostring(userId)] = {
				Data = Fixtures.profile(Fixtures.ctx()),
				MetaData = { ProfileCreateTime = 0, SessionLoadCount = 1, MetaTags = {} },
				RobloxMetaData = {},
				UserIds = {},
				GlobalUpdates = { 0, {} },
			}
		end
		return cloud
	end

	local function start(cloud: any): any
		local server = FakeServer.new(cloud, { shared = { ["Data/Products"] = products } })
		server.boot()
		server.sessions = server.require("Services/SessionService")
		return server
	end

	local function enter(server: any, userId: number): any
		local player = server.join(userId)
		server.waitFor("the save to load", function()
			return server.sessions.get(player)
		end)
		return player
	end

	local function profile(server: any, player: any): any
		return server.sessions.get(player).profile
	end

	-- Roblox telling the server about a payment. True if it was accepted.
	local function pay(server: any, userId: number, skuId: string, purchaseId: string): boolean
		return server.market.ProcessReceipt({
			PlayerId = userId,
			ProductId = Products.byId[skuId].robloxId,
			PurchaseId = purchaseId,
			CurrencySpent = 29,
		}) == GRANTED
	end

	local function wins(p: any): number
		local total = 0
		for _, helper in p.commerce.xpHelper do
			total += helper.winsLeft
		end
		return total
	end

	local function test(name: string, run: () -> ())
		t.it(name, function()
			publish(true)
			local ok, err = pcall(run)
			publish(false)
			assert(ok, err)
		end)
	end

	t.describe("Receipts", function()
		test("gives a purchase once, and only says so when it is saved", function()
			local cloud = newCloud(1)
			local server = start(cloud)
			local player = enter(server, 1)
			t.expect(pay(server, 1, HELPER, "a")).toBe(true)
			t.expect(wins(cloud.stores.Profiles["1"].Data)).toBe(5)
			t.expect(pay(server, 1, HELPER, "a")).toBe(true)
			t.expect(wins(profile(server, player))).toBe(5)
			server.close()
		end)

		test("says not yet while saving fails, then gives it once", function()
			local cloud = newCloud(1)
			local server = start(cloud)
			local player = enter(server, 1)
			cloud.failing = true
			t.expect(pay(server, 1, HELPER, "a")).toBe(false)
			cloud.failing = false
			t.expect(pay(server, 1, HELPER, "a")).toBe(true)
			t.expect(wins(profile(server, player))).toBe(5)
			t.expect(wins(cloud.stores.Profiles["1"].Data)).toBe(5)
			server.close()
		end)

		test("leaving in the middle never loses or doubles it", function()
			for _, delay in { 0, 0.002, 0.004, 0.008 } do
				local cloud = newCloud(1)
				local first = start(cloud)
				local player = enter(first, 1)
				local answered = false
				task.spawn(function()
					pay(first, 1, HELPER, "a")
					answered = true
				end)
				task.wait(delay)
				first.leave(player)
				first.waitFor("an answer", function()
					return answered
				end)
				local second = start(cloud)
				local again = enter(second, 1)
				t.expect(pay(second, 1, HELPER, "a")).toBe(true)
				t.expect(wins(profile(second, again))).toBe(5)
				second.close()
				first.close()
			end
		end)

		test("takes a refund back when the player joins", function()
			local cloud = newCloud(1)
			local server = start(cloud)
			local player = enter(server, 1)
			pay(server, 1, HELPER, "a")
			server.leave(player)
			cloud.stores.Refunds["1"] = { a = true, early = true }
			player = enter(server, 1)
			server.waitFor("the refund", function()
				return wins(profile(server, player)) == 0 and next(cloud.stores.Refunds["1"] or {}) == nil
			end)
			-- Refunded before its receipt ever came: it gives nothing.
			pay(server, 1, HELPER, "early")
			t.expect(wins(profile(server, player))).toBe(0)
			server.close()
		end)
	end)

	t.describe("Gifts", function()
		local function two(): (any, any, any)
			local server = start(newCloud(2))
			local buyer, friend = enter(server, 1), enter(server, 2)
			server.waitFor("the policies", function()
				local gate = server.require("Services/PolicyGate")
				return gate.get(buyer).ready and gate.get(friend).ready
			end)
			return server, buyer, friend
		end
		local function ask(server: any, buyer: any): any
			local result
			server.waitFor("the prompt", function()
				result = server.request(buyer, "Gift.prompt", { skuId = GIFT, userId = 2 })
				return result.err ~= "RATE_LIMITED"
			end)
			return result
		end
		local function cancel(server: any)
			server.market.PromptProductPurchaseFinished:Fire(1, Products.byId[GIFT].robloxId, false)
			task.wait(0.05)
		end
		local function mail(server: any, friend: any): number
			return #profile(server, friend).commerce.inbox
		end

		test("reaches the friend once", function()
			local server, buyer, friend = two()
			t.expect(ask(server, buyer).err).toBe(nil)
			t.expect(pay(server, 1, GIFT, "g")).toBe(true)
			server.waitFor("the gift", function()
				return mail(server, friend) == 1
			end)
			pay(server, 1, GIFT, "g")
			t.expect(mail(server, friend)).toBe(1)
			local item = profile(server, friend).commerce.inbox[1]
			t.expect(server.request(friend, "Store.claimInbox", { id = item.id }).ok).toBe(true)
			t.expect(profile(server, friend).cosmetics[GIFT_ID] ~= nil).toBe(true)
			server.close()
		end)

		test("cancelling a second prompt doesn't redirect a payment on its way", function()
			local server, buyer, friend = two()
			ask(server, buyer) -- paid, but its receipt is late
			t.expect(ask(server, buyer).err).toBe(nil)
			cancel(server)
			t.expect(pay(server, 1, GIFT, "g")).toBe(true)
			server.waitFor("the gift", function()
				return mail(server, friend) == 1
			end)
			t.expect(next(profile(server, buyer).commerce.vouchers)).toBe(nil)
			server.close()
		end)

		test("cancelling the only prompt forgets the friend", function()
			local server, buyer, friend = two()
			ask(server, buyer)
			cancel(server)
			pay(server, 1, GIFT, "g") -- can't happen, but would still be worth its price
			t.expect(mail(server, friend)).toBe(0)
			t.expect(next(profile(server, buyer).commerce.vouchers) ~= nil).toBe(true)
			server.close()
		end)
	end)

	t.describe("Passes", function()
		test("a pass on trial works and can still be bought", function()
			local server = start(newCloud(1))
			local vip = Products.byId.PASS_VIP.robloxId
			server.passes[vip] = { Active = true, Owned = false }
			local player = enter(server, 1)
			server.waitFor("the pass check", function()
				return server.sessions.get(player).passes.PASS_VIP
			end)
			t.expect(server.sessions.get(player).trials).toEqual({ PASS_VIP = true })
			local bought = { skuId = "PASS_VIP", placement = "shop" }
			t.expect(server.request(player, "Shop.prompt", bought).err).toBe(nil)
			server.passes[vip] = { Active = true, Owned = true }
			server.market.PromptGamePassPurchaseFinished:Fire(player, vip, true)
			server.waitFor("the purchase", function()
				return next(server.sessions.get(player).trials) == nil
			end)
			task.wait(0.1)
			t.expect(server.request(player, "Shop.prompt", bought).err).toBe("ALREADY_OWNED")
			t.expect(Table.equal(server.warnings, {})).toBe(true)
			server.close()
		end)
	end)
end
