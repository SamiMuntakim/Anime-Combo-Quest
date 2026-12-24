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
		local features = { SHOP_EXPANDED = true, GIFTS = true, PAID_SUMMON = true }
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

	t.describe("Gems and who may have them", function()
		local GEMS = "PRODUCT_GEMS_199"
		local BARRED = { ArePaidRandomItemsRestricted = true }

		local function placements(server: any, name: string): { string }
			local out = {}
			for _, call in server.analytics do
				if call.kind == "custom" and call[1] == name then
					local fields = {}
					for _, text in call[3] do
						table.insert(fields, text)
					end
					table.sort(fields)
					table.insert(out, table.concat(fields, ", "))
				end
			end
			return out
		end

		test("a payment waits until Roblox has said who may have gems", function()
			local cloud = newCloud(1)
			local server = start(cloud)
			server.policies[1] = "FAIL"
			local player = enter(server, 1)
			local accepted: boolean? = nil
			task.spawn(function()
				accepted = pay(server, 1, GEMS, "a")
			end)
			task.wait(0.1)
			t.expect(accepted).toBe(nil)
			t.expect(profile(server, player).commerce.receipts).toEqual({})
			local asked = server.request(player, "Shop.prompt", { skuId = GEMS, placement = "shop" })
			t.expect(asked.err).toBe("NOT_READY")
			t.expect(pay(server, 1, HELPER, "b")).toBe(true) -- everything else goes on
			server.policies[1] = BARRED
			server.waitFor("the answer", function()
				return accepted ~= nil
			end)
			t.expect(accepted).toBe(true)
			t.expect(profile(server, player).wallet.PAID_GEMS).toBe(0)
			t.expect(profile(server, player).wallet.GOLD).toBe(15000)
			server.close()
		end)

		test("leaving while it waits leaves the payment for next time", function()
			local cloud = newCloud(1)
			local server = start(cloud)
			server.policies[1] = "FAIL"
			local player = enter(server, 1)
			local accepted: boolean? = nil
			task.spawn(function()
				accepted = pay(server, 1, GEMS, "a")
			end)
			task.wait(0.05)
			server.leave(player)
			server.waitFor("an answer", function()
				return accepted ~= nil
			end)
			t.expect(accepted).toBe(false)
			server.policies[1] = nil
			player = enter(server, 1)
			t.expect(pay(server, 1, GEMS, "a")).toBe(true)
			t.expect(profile(server, player).wallet.PAID_GEMS).toBe(500)
			server.close()
		end)

		test("a crash in the middle never doubles the first-pack bonus", function()
			for _, delay in { 0, 0.002, 0.004, 0.008 } do
				local cloud = newCloud(1)
				local first = start(cloud)
				local player = enter(first, 1)
				local answered = false
				task.spawn(function()
					pay(first, 1, GEMS, "a")
					answered = true
				end)
				task.wait(delay)
				first.leave(player)
				first.waitFor("an answer", function()
					return answered
				end)
				local second = start(cloud)
				local again = enter(second, 1)
				t.expect(pay(second, 1, GEMS, "a")).toBe(true)
				t.expect(profile(second, again).wallet.PAID_GEMS).toBe(500)
				t.expect(pay(second, 1, GEMS, "b")).toBe(true)
				t.expect(profile(second, again).wallet.PAID_GEMS).toBe(750)
				second.close()
				first.close()
			end
		end)

		test("the gift prompt asks what Roblox allows the friend", function()
			local server = start(newCloud(2))
			server.policies[2] = BARRED
			local buyer, friend = enter(server, 1), enter(server, 2)
			server.waitFor("the policies", function()
				local gate = server.require("Services/PolicyGate")
				return gate.get(buyer).ready and gate.get(friend).ready
			end)
			local function ask(from: any, to: number, skuId: string): string?
				local result
				server.waitFor("the prompt", function()
					result = server.request(from, "Gift.prompt", { skuId = skuId, userId = to })
					return result.err ~= "RATE_LIMITED"
				end)
				return result.err
			end
			t.expect(ask(buyer, 2, GEMS)).toBe("GIFT_REGION")
			t.expect(ask(friend, 1, GEMS)).toBe("PAID_GEMS_RESTRICTED")
			t.expect(ask(buyer, 2, "BUNDLE_HERO")).toBe(nil)
			t.expect(pay(server, 1, "GIFT_BUNDLE_HERO", "g")).toBe(true)
			server.waitFor("the gift", function()
				return #profile(server, friend).commerce.inbox == 1
			end)
			local item = profile(server, friend).commerce.inbox[1]
			t.expect(server.request(friend, "Store.claimInbox", { id = item.id }).ok).toBe(true)
			t.expect(profile(server, friend).wallet.PAID_GEMS).toBe(0)
			t.expect(profile(server, friend).wallet.GOLD).toBe(25000)
			server.close()
		end)

		test("notes where every purchase came from", function()
			local server = start(newCloud(1))
			local player = enter(server, 1)
			server.waitFor("the policy", function()
				return server.require("Services/PolicyGate").get(player).ready
			end)
			server.request(player, "Shop.prompt", { skuId = GEMS, placement = "summon" })
			pay(server, 1, GEMS, "a")
			server.request(player, "Shop.prompt", { skuId = HELPER, placement = "<made up by a client>" })
			pay(server, 1, HELPER, "b")
			pay(server, 1, "PRODUCT_XP_15", "c") -- from Roblox's own page
			t.expect(profile(server, player).commerce.receipts[1].placement).toBe("summon")
			server.waitFor("the calls", function()
				return #placements(server, "purchase_granted") == 3
			end)
			t.expect(placements(server, "purchase_granted")).toEqual({
				`placement: summon, sku: {GEMS}`,
				`placement: other, sku: {HELPER}`,
				"placement: unknown, sku: PRODUCT_XP_15",
			})
			t.expect(#placements(server, "shop_prompt")).toBe(2)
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

		test("the same gift twice in a row reaches the friend twice", function()
			local server, buyer, friend = two()
			t.expect(ask(server, buyer).err).toBe(nil)
			t.expect(ask(server, buyer).err).toBe(nil) -- before the first receipt
			t.expect(pay(server, 1, GIFT, "one")).toBe(true)
			t.expect(pay(server, 1, GIFT, "two")).toBe(true)
			server.waitFor("both gifts", function()
				return mail(server, friend) == 2
			end)
			t.expect(next(profile(server, buyer).commerce.vouchers)).toBe(nil)
			pay(server, 1, GIFT, "three") -- nobody asked for this one
			t.expect(mail(server, friend)).toBe(2)
			server.close()
		end)

		test("a payment a day late still reaches its friend, after a gift to another", function()
			local cloud = newCloud(3)
			local server = start(cloud)
			local buyer, one, two = enter(server, 1), enter(server, 2), enter(server, 3)
			server.waitFor("the policies", function()
				local gate = server.require("Services/PolicyGate")
				return gate.get(buyer).ready and gate.get(one).ready and gate.get(two).ready
			end)
			local function prompt(to: number): string?
				local result
				server.waitFor("the prompt", function()
					result = server.request(buyer, "Gift.prompt", { skuId = GIFT, userId = to })
					return result.err ~= "RATE_LIMITED"
				end)
				return result.err
			end
			local function closed(purchased: boolean)
				server.market.PromptProductPurchaseFinished:Fire(1, Products.byId[GIFT].robloxId, purchased)
				task.wait(0.05)
			end
			for _ = 1, 2 do
				t.expect(prompt(2)).toBe(nil)
			end
			closed(false)
			closed(false)
			t.expect(prompt(3)).toBe(nil) -- nothing left to finish
			closed(false)
			t.expect(prompt(2)).toBe(nil)
			t.expect(prompt(3)).toBe("GIFT_PENDING") -- one prompt at a time
			t.expect(prompt(2)).toBe(nil)
			closed(true) -- paid, but its receipt doesn't come
			server.skew += 86400
			t.expect(prompt(3)).toBe(nil)
			closed(true)
			t.expect(pay(server, 1, GIFT, "new")).toBe(true)
			t.expect(pay(server, 1, GIFT, "late")).toBe(true)
			server.waitFor("both gifts", function()
				return mail(server, one) == 1 and mail(server, two) == 1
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
		test("a gifted pass works at once and ends with its refund", function()
			local cloud = newCloud(2)
			local server = start(cloud)
			local buyer, friend = enter(server, 1), enter(server, 2)
			server.request(friend, "Session.hello")
			local key = `1:{Products.byId.GIFT_PASS_VIP.robloxId}`
			cloud.stores.GiftIntents = {
				[key] = { { id = "x", friendId = 2, fromName = "Mika", at = os.time(), paid = true } },
			}
			t.expect(pay(server, 1, "GIFT_PASS_VIP", "g")).toBe(true)
			server.waitFor("the gift", function()
				return #profile(server, friend).commerce.inbox == 1
			end)
			local item = profile(server, friend).commerce.inbox[1]
			t.expect(server.request(friend, "Store.claimInbox", { id = item.id }).ok).toBe(true)
			local last = friend.messages[#friend.messages]
			t.expect(last.session.passes.PASS_VIP).toBe(true)
			t.expect(server.request(friend, "Loadout.equip", { cosmeticId = "aura_vip" }).ok).toBe(true)

			cloud.stores.Refunds["1"] = { g = true }
			server.leave(buyer)
			enter(server, 1)
			server.waitFor("the refund", function()
				return profile(server, friend).equipped.AURA == nil
			end)
			t.expect(profile(server, friend).commerce.perks).toEqual({})
			server.close()
		end)

		test("a pass bought on Roblox counts as owned when the bundle's receipt comes", function()
			local server = start(newCloud(1))
			local player = enter(server, 1)
			task.wait(0.05)
			server.passes[Products.byId.PASS_VIP.robloxId] = { Active = true, Owned = true }
			t.expect(pay(server, 1, "BUNDLE_PASSES", "a")).toBe(true)
			t.expect(profile(server, player).commerce.perks.PASS_VIP).toBe(nil)
			t.expect(profile(server, player).commerce.perks.PASS_SPEED_3X ~= nil).toBe(true)
			t.expect(profile(server, player).commerce.vouchers).toEqual({ RECOLOR = 2 })
			server.close()
		end)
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
