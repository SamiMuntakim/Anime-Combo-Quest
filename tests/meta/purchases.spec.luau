--!strict
-- What products hand over and how refunds take it back: gems, bundles, passes
-- as gifts, units, and the daily VIP mail.

local Calendar = require("../../src/shared/Meta/Calendar")
local Economy = require("../../src/shared/Data/Economy")
local Fixtures = require("../lib/MetaFixtures")
local Ledger = require("../../src/shared/Meta/Ledger")
local Meta = require("../../src/shared/Meta")
local Products = require("../../src/shared/Data/Products")
local Purchases = require("../../src/shared/Meta/Purchases")
local Table = require("../../src/shared/Meta/Table")

return function(t)
	local function setup(overrides: { [string]: any }?)
		local ctx = Fixtures.ctx(overrides)
		local p = Fixtures.profile(ctx)
		Meta.refresh(p, ctx) -- into the running season
		local game = {}
		function game.run(name: string, args: any?, fromClient: boolean?): any
			return (Meta.run(p, ctx, name, args or {}, fromClient))
		end
		function game.buy(purchaseId: string, skuId: string): any
			return game.run("Store.grantPurchase", { purchaseId = purchaseId, skuId = skuId, robux = 10 })
		end
		function game.gift(purchaseId: string, skuId: string): any
			return game.run(
				"Store.grantPurchase",
				{ purchaseId = purchaseId, skuId = `GIFT_{skuId}`, robux = 0, fromName = "Mika" }
			)
		end
		function game.refund(purchaseId: string): any
			return game.run("Store.refundPurchase", { purchaseId = purchaseId })
		end
		function game.open(purchaseId: string): any
			for _, item in p.commerce.inbox do
				if item.purchaseId == purchaseId then
					return game.run("Store.claimInbox", { id = item.id }, true)
				end
			end
			return { ok = false, err = "NOT_FOUND" }
		end
		-- As the server does: gifted passes count as passes.
		function game.sync()
			local passes = table.clone((overrides or {}).passes or {})
			for skuId in p.commerce.perks do
				passes[skuId] = true
			end
			ctx.passes = passes
		end
		return p, game, ctx
	end

	-- Everything a player has, without the paper trail.
	local function belongings(p: any): any
		return Table.clone({
			wallet = p.wallet,
			roster = p.roster,
			copies = p.copies,
			cosmetics = p.cosmetics,
			perks = p.commerce.perks,
			vouchers = p.commerce.vouchers,
			xpHelper = p.commerce.xpHelper,
			revives = p.commerce.revives,
			bought = p.commerce.bought,
			debt = p.commerce.gemDebt,
			season = p.season,
		})
	end

	t.describe("Purchases: everything on sale", function()
		t.it("can be refunded right away and leaves nothing behind", function()
			for _, restricted in { false, true } do
				for _, skuId in Products.order do
					if Products.byId[skuId].kind == "PASS" then
						continue
					end
					local p, game = setup({ restricted = restricted })
					local before = belongings(p)
					t.expect(game.buy("a", skuId).ok).toBe(true)
					t.expect(game.refund("a").data.review).toEqual({})
					t.expect(belongings(p)).toEqual(before)
				end
			end
		end)

		t.it("can be given to a friend, opened, and refunded", function()
			for _, restricted in { false, true } do
				for skuId in Products.giftFor do
					local p, game = setup({ restricted = restricted })
					local before = belongings(p)
					t.expect(game.gift("a", skuId).ok).toBe(true)
					t.expect(belongings(p)).toEqual(before) -- it waits in the inbox
					t.expect(game.open("a").ok).toBe(true)
					t.expect(Table.equal(belongings(p), before)).toBe(false)
					t.expect(game.refund("a").data.review).toEqual({})
					t.expect(belongings(p)).toEqual(before)
				end
			end
		end)

		t.it("never gives a restricted player a gem", function()
			for _, skuId in Products.order do
				local p, game = setup({ restricted = true })
				if Products.byId[skuId].kind ~= "PASS" then
					game.buy("a", skuId)
				end
				if Products.giftFor[skuId] then
					game.gift("b", skuId)
					game.open("b")
				end
				t.expect(p.wallet.FREE_GEMS).toBe(0)
				t.expect(p.wallet.PAID_GEMS).toBe(0)
				t.expect(p.commerce.robuxGems).toBe(false)
			end
		end)
	end)

	t.describe("Purchases: gems", function()
		t.it("doubles the first pack of each size, by receipt", function()
			local p, game = setup()
			game.buy("a", "PRODUCT_GEMS_79")
			t.expect(p.wallet.PAID_GEMS).toBe(180)
			t.expect(p.commerce.robuxGems).toBe(true)
			game.buy("a", "PRODUCT_GEMS_79") -- the same receipt again
			t.expect(p.wallet.PAID_GEMS).toBe(180)
			game.buy("b", "PRODUCT_GEMS_79")
			t.expect(p.wallet.PAID_GEMS).toBe(270)
			game.buy("c", "PRODUCT_GEMS_199")
			t.expect(p.wallet.PAID_GEMS).toBe(770)
		end)

		t.it("a gift is never doubled and doesn't use up the double", function()
			local p, game = setup()
			game.gift("a", "PRODUCT_GEMS_79")
			game.open("a")
			t.expect(p.wallet.PAID_GEMS).toBe(90)
			game.buy("b", "PRODUCT_GEMS_79")
			t.expect(p.wallet.PAID_GEMS).toBe(270)
		end)

		t.it("a refunded first pack makes the next one the first again", function()
			local p, game = setup()
			game.buy("a", "PRODUCT_GEMS_79")
			game.refund("a")
			t.expect(p.wallet.PAID_GEMS).toBe(0)
			game.buy("b", "PRODUCT_GEMS_79")
			t.expect(p.wallet.PAID_GEMS).toBe(180)
		end)

		t.it("waits until Roblox has said who may have gems", function()
			local p, game, ctx = setup({ restricted = true, policyPending = true })
			local before = Table.clone(p)
			t.expect(game.buy("a", "PRODUCT_GEMS_79").err).toBe("NOT_READY")
			t.expect(p).toEqual(before)
			t.expect(game.buy("x", "PRODUCT_XP_5").ok).toBe(true) -- no gems, no wait
			t.expect(game.gift("b", "BUNDLE_HERO").ok).toBe(true)
			t.expect(game.open("b").err).toBe("NOT_READY")
			t.expect(p.commerce.inbox[1].skuId).toBe("BUNDLE_HERO")
			ctx.restricted, ctx.policyPending = false, false
			game.buy("a", "PRODUCT_GEMS_79")
			game.open("b")
			t.expect(p.wallet.PAID_GEMS).toBe(680)
		end)

		t.it("a gifted pass waits until Roblox has said which passes they have", function()
			local p, game, ctx = setup({ passesPending = true })
			t.expect(game.gift("a", "PASS_VIP").ok).toBe(true)
			t.expect(game.open("a").err).toBe("NOT_READY")
			ctx.passes, ctx.passesPending = { PASS_VIP = true }, false -- they had it all along
			t.expect(game.open("a").ok).toBe(true)
			t.expect(next(p.commerce.perks)).toBe(nil)
			t.expect(next(p.commerce.vouchers) ~= nil).toBe(true)
		end)

		t.it("a pack paid for by a player who turns out restricted is worth the same", function()
			local p, game = setup({ restricted = true })
			game.buy("a", "PRODUCT_GEMS_199")
			t.expect(p.wallet.GOLD).toBe(15000)
			t.expect(p.wallet.UNIT_XP).toBe(2500)
			t.expect(p.wallet.GEAR_ORE).toBe(250)
		end)
	end)

	t.describe("Purchases: gems already spent when a refund comes", function()
		t.it("takes what is there and the rest off later gems, never below zero", function()
			local p, game, ctx = setup()
			game.buy("a", "PRODUCT_GEMS_199")
			p.wallet.PAID_GEMS -= 450
			t.expect(game.refund("a").data.review).toEqual({})
			t.expect(p.wallet.PAID_GEMS).toBe(0)
			t.expect(p.commerce.gemDebt).toEqual({ PAID_GEMS = 450 })
			t.expect(string.find(p.commerce.inbox[1].body, "450 of the Paid Gems", 1, true) ~= nil).toBe(true)

			local got = Ledger.grant(p, ctx, { resources = { PAID_GEMS = 100, FREE_GEMS = 40 } }, "test")
			t.expect(got.resources).toEqual({ FREE_GEMS = 40 }) -- only the same kind pays back
			t.expect(p.commerce.gemDebt).toEqual({ PAID_GEMS = 350 })
			got = Ledger.grant(p, ctx, { resources = { PAID_GEMS = 500 } }, "test")
			t.expect(got.resources).toEqual({ PAID_GEMS = 150 })
			t.expect(p.wallet.PAID_GEMS).toBe(150)
			t.expect(p.commerce.gemDebt).toEqual({})
		end)

		t.it("a refund of the pack that paid a debt brings the debt back", function()
			local p, game = setup()
			game.buy("a", "PRODUCT_GEMS_79")
			p.wallet.PAID_GEMS = 0
			game.refund("a")
			t.expect(p.commerce.gemDebt.PAID_GEMS).toBe(180)
			game.buy("b", "PRODUCT_GEMS_199")
			t.expect(p.wallet.PAID_GEMS).toBe(320)
			game.refund("b")
			t.expect(p.wallet.PAID_GEMS).toBe(0)
			t.expect(p.commerce.gemDebt.PAID_GEMS).toBe(180)
		end)

		t.it("other things already used are left to a person", function()
			local p, game = setup({ restricted = true })
			game.buy("a", "BUNDLE_STARTER")
			p.wallet.GOLD = 4000
			t.expect(game.refund("a").data.review).toEqual({ "6000 GOLD already used" })
			t.expect(p.wallet.GOLD).toBe(0)
			t.expect(p.commerce.gemDebt).toEqual({})
		end)
	end)

	t.describe("Purchases: passes from gifts and bundles", function()
		t.it("a gifted pass works like a bought one, and a refund ends it", function()
			local p, game, ctx = setup()
			game.gift("a", "PASS_GEAR_BAG")
			t.expect(p.commerce.perks).toEqual({})
			t.expect(game.open("a").data.perks).toEqual({ "PASS_GEAR_BAG" })
			t.expect(p.commerce.perks.PASS_GEAR_BAG.fromName).toBe("Mika")
			game.sync()
			t.expect(Ledger.gearCapacity(ctx)).toBe(Economy.GEAR_SLOTS_FREE + Economy.GEAR_SLOTS_PASS)
			t.expect(game.refund("a").data.passes).toEqual({ "PASS_GEAR_BAG" })
			game.sync()
			t.expect(Ledger.gearCapacity(ctx)).toBe(Economy.GEAR_SLOTS_FREE)
		end)

		t.it("becomes vouchers for someone who has it, but not for a trial", function()
			local p, game = setup({ passes = { PASS_VIP = true } })
			game.gift("a", "PASS_VIP")
			t.expect(game.open("a").data.vouchers).toEqual({ "RECOLOR", "RECOLOR" })
			t.expect(p.commerce.perks).toEqual({})
			game.refund("a")
			t.expect(p.commerce.vouchers).toEqual({})

			p, game = setup({ passes = { PASS_VIP = true }, trials = { PASS_VIP = true } })
			game.gift("a", "PASS_VIP")
			t.expect(game.open("a").data.perks).toEqual({ "PASS_VIP" })
		end)

		t.it("the five pass bundle gives what is missing and vouchers for the rest", function()
			local p, game = setup({ passes = { PASS_SPEED_3X = true } })
			local got = game.buy("a", "BUNDLE_PASSES").data
			t.expect(#got.perks).toBe(4)
			t.expect(p.commerce.perks.PASS_SPEED_3X).toBe(nil)
			t.expect(got.vouchers).toEqual({ "RECOLOR", "RECOLOR" })
			t.expect(game.refund("a").data.review).toEqual({})
			t.expect(p.commerce.perks).toEqual({})
			t.expect(p.commerce.vouchers).toEqual({})
		end)

		t.it("vouchers are worth the price, to within a few Robux", function()
			local worth: { [string]: number } = Products.SKIN_PRICE
			for _, skuId in Products.order do
				local price = Products.byId[skuId].basePrice
				local total = 0
				for _, tier in Purchases.vouchersFor(price) do
					total += worth[tier]
				end
				t.expect(total >= price - 4).toBe(true)
			end
		end)
	end)

	t.describe("Purchases: units", function()
		local SKU = "UNLOCK_CRIMSON_CROW" -- an Epic everyone in these tests has

		t.it("a duplicate raises the grade like any other", function()
			local p, game = setup()
			t.expect(game.gift("a", SKU).ok).toBe(true)
			t.expect(game.open("a").data.granted.units[1].grade).toBe(1)
			t.expect(p.commerce.vouchers).toEqual({})
			game.refund("a")
			t.expect(p.roster.crimson_crow.grade).toBe(0)
		end)

		t.it("a refund takes one duplicate, not the unit somebody plays", function()
			local p, game, ctx = setup()
			game.buy("a", "UNLOCK_LIMITLESS_FROST")
			p.roster.limitless_frost.level = 20
			Ledger.addUnit(p, ctx, "limitless_frost", "summon") -- grade 1
			t.expect(game.refund("a").data.review).toEqual({})
			t.expect(p.roster.limitless_frost.level).toBe(20)
			t.expect(p.roster.limitless_frost.grade).toBe(0)
		end)

		t.it("past the top grade a refund takes the spare copy, or the Gold", function()
			local p, game, ctx = setup()
			game.buy("a", "UNLOCK_LIMITLESS_FROST")
			p.roster.limitless_frost.grade = Economy.GRADE_MAX
			Ledger.addUnit(p, ctx, "limitless_frost", "summon")
			game.buy("b", "UNLOCK_LIMITLESS_FROST")
			game.refund("b")
			local left = {}
			for _, copy in p.copies do
				table.insert(left, copy.originSource)
			end
			t.expect(left).toEqual({ "summon" })

			p.roster.crimson_crow.grade = Economy.GRADE_MAX
			game.buy("c", SKU)
			t.expect(p.wallet.GOLD).toBe(Economy.DUPLICATE_GOLD.EPIC)
			game.refund("c")
			t.expect(p.wallet.GOLD).toBe(0)
			t.expect(p.roster.crimson_crow.grade).toBe(Economy.GRADE_MAX)
		end)

		t.it("a unit that goes leaves every team, the Arena defence too", function()
			local p, game = setup()
			game.buy("a", "UNLOCK_LIMITLESS_FROST")
			p.arena.defence = { "yellow_flash", "limitless_frost" }
			game.refund("a")
			t.expect(p.arena.defence).toEqual({ "yellow_flash" })
		end)
	end)

	t.describe("Store: daily VIP gift", function()
		local VIP = { passes = { PASS_VIP = true } }
		local function mail(p: any): any
			for _, item in p.commerce.inbox do
				if item.stack == "vip" then
					return item
				end
			end
			return nil
		end

		t.it("comes once a day and counts as gems from Robux", function()
			local p, game, ctx = setup(VIP)
			Meta.refresh(p, ctx)
			Meta.refresh(p, ctx)
			t.expect(mail(p).reward.resources).toEqual({ FREE_GEMS = 50 })
			t.expect(p.commerce.robuxGems).toBe(false)
			t.expect(game.run("Store.claimInbox", { id = mail(p).id }, true).ok).toBe(true)
			t.expect(p.wallet.FREE_GEMS).toBe(50)
			t.expect(p.commerce.robuxGems).toBe(true)
			t.expect(mail(p)).toBe(nil)
			ctx.now += Calendar.DAY
			Meta.refresh(p, ctx)
			t.expect(mail(p).reward.resources).toEqual({ FREE_GEMS = 50 })
		end)

		t.it("waits in one letter for a VIP who is away, for up to a week", function()
			local p, _, ctx = setup(VIP)
			Meta.refresh(p, ctx)
			ctx.now += 3 * Calendar.DAY
			Meta.refresh(p, ctx)
			t.expect(mail(p).reward.resources.FREE_GEMS).toBe(200)
			ctx.now += 40 * Calendar.DAY
			Meta.refresh(p, ctx)
			t.expect(mail(p).reward.resources.FREE_GEMS).toBe(550)
			t.expect(#p.commerce.inbox).toBe(1)
		end)

		t.it("isn't for trials, or for days without VIP", function()
			local p, game, ctx = setup({ passes = { PASS_VIP = true }, trials = { PASS_VIP = true } })
			Meta.refresh(p, ctx)
			t.expect(mail(p)).toBe(nil)
			ctx.trials = {}
			Meta.refresh(p, ctx)
			t.expect(mail(p).reward.resources.FREE_GEMS).toBe(50)
			ctx.passes = {} -- refunded, and bought again 5 days later
			ctx.now += 5 * Calendar.DAY
			game.run("Store.syncPasses")
			ctx.passes = { PASS_VIP = true }
			Meta.refresh(p, ctx)
			t.expect(mail(p).reward.resources.FREE_GEMS).toBe(100)
		end)

		t.it("buying VIP again the same day gives no second gift", function()
			local p, game, ctx = setup(VIP)
			Meta.refresh(p, ctx)
			ctx.passes = {}
			game.run("Store.syncPasses")
			ctx.passes = { PASS_VIP = true }
			Meta.refresh(p, ctx)
			t.expect(mail(p).reward.resources.FREE_GEMS).toBe(50)
		end)

		t.it("has no gems in it for restricted players, even if it was written before", function()
			local p, game, ctx = setup({ passes = { PASS_VIP = true }, restricted = true, policyPending = true })
			t.expect(mail(p)).toBe(nil) -- not known yet
			ctx.policyPending = false
			Meta.refresh(p, ctx)
			t.expect(mail(p).reward.resources).toEqual({ GOLD = 500, UNIT_XP = 100, GEAR_ORE = 10 })

			p, game, ctx = setup(VIP)
			Meta.refresh(p, ctx)
			ctx.restricted = true
			game.run("Store.claimInbox", { id = mail(p).id }, true)
			t.expect(p.wallet.FREE_GEMS).toBe(0)
			t.expect(p.wallet.GOLD).toBe(500)
		end)
	end)
end
