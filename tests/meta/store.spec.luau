--!strict
-- Purchases, refunds, gifts, vouchers and what the shop shows.

local Calendar = require("../../src/shared/Meta/Calendar")
local Fixtures = require("../lib/MetaFixtures")
local Meta = require("../../src/shared/Meta")
local Products = require("../../src/shared/Data/Products")
local Seasons = require("../../src/shared/Data/Seasons")
local Store = require("../../src/shared/Meta/Domains/Store")
local Table = require("../../src/shared/Meta/Table")

local RECOLOR = "SKIN_RECOLOR_CRIMSON_CROW_SAPPHIRE"
local RECOLOR_ID = "skin_crimson_crow_sapphire"
local EDITION = "SKIN_EDITION_CRIMSON_CROW_PHANTOM"
local EDITION_ID = "skin_crimson_crow_phantom"
local SHOWPIECE = "SKIN_SHOWPIECE_LIGHTNING_AVENGER_TEMPEST"

return function(t)
	local function setup(overrides: { [string]: any }?)
		local ctx = Fixtures.ctx(overrides)
		local p = Fixtures.profile(ctx)
		local function run(name: string, args: any, fromClient: boolean?): any
			return (Meta.run(p, ctx, `Store.{name}`, args, fromClient))
		end
		local function buy(purchaseId: string, skuId: string): any
			return run("grantPurchase", { purchaseId = purchaseId, skuId = skuId, robux = 10 })
		end
		return p, run, buy, ctx
	end

	local function shop(overrides: { [string]: any }?): any
		local ctx: any = {
			now = Fixtures.NOW,
			flags = Fixtures.ctx().flags,
			passes = {},
			restricted = false,
			testPurchases = true,
		}
		for key, value in overrides or {} do
			ctx[key] = value
		end
		return ctx
	end

	local function listPrices(): { [string]: number }
		local prices = {}
		for id, def in Products.byId do
			prices[id] = def.basePrice
		end
		return prices
	end

	local function findCard(sections: any, skuId: string): any
		for _, section in sections do
			for _, card in section.cards do
				if card.skuId == skuId then
					return card
				end
			end
		end
		return nil
	end

	t.describe("Store purchases", function()
		t.it("gives a purchase once, however often the receipt comes", function()
			local p, _, buy = setup()
			t.expect(buy("a", "PRODUCT_XP_5").ok).toBe(true)
			local before = Table.clone(p)
			t.expect(buy("a", "PRODUCT_XP_5").data.duplicate).toBe(true)
			t.expect(p).toEqual(before)
			buy("b", "PRODUCT_XP_15")
			t.expect(p.commerce.xpHelper).toEqual({
				{ purchaseId = "a", winsLeft = 5 },
				{ purchaseId = "b", winsLeft = 15 },
			})
		end)

		t.it("never gives more than the product lists", function()
			for _, skuId in Products.order do
				local def = Products.byId[skuId]
				if def.kind == "DEV_PRODUCT" and def.category ~= "CURRENCY" then
					local p, _, buy = setup()
					local wallet = Table.clone(p.wallet)
					t.expect(buy("a", skuId).ok).toBe(true)
					for resource, amount in if def.giftOf then {} else def.grants.resources or {} do
						wallet[resource] += amount
					end
					t.expect(p.wallet).toEqual(wallet)
					t.expect(p.gear).toEqual({})
					t.expect(p.event.tokens).toBe(0)
				end
			end
		end)

		t.it("honors a payment even when the feature is off", function()
			local p, _, buy = setup({ flags = {} })
			t.expect(buy("a", EDITION).ok).toBe(true)
			t.expect(p.cosmetics[EDITION_ID].purchaseId).toBe("a")
		end)

		t.it("turns things already owned into an equal voucher", function()
			local p, _, buy = setup()
			buy("a", RECOLOR)
			t.expect(buy("b", RECOLOR).data.vouchers).toEqual({ "RECOLOR" })
			buy("e", "SKIN_EDITION_YELLOW_FLASH_LANTERN")
			t.expect(buy("f", "BUNDLE_FESTIVAL_LANTERN").data.vouchers).toEqual({ "EDITION" })
			t.expect(p.cosmetics.skin_limitless_frost_lantern.purchaseId).toBe("f")
			t.expect(p.cosmetics.skin_yellow_flash_lantern.purchaseId).toBe("e")
			t.expect(p.commerce.vouchers).toEqual({ RECOLOR = 1, EDITION = 1 })
		end)

		t.it("refuses passes, unknown SKUs and clients", function()
			local _, run, buy = setup()
			t.expect(buy("a", "PASS_VIP").err).toBe("IS_A_PASS")
			t.expect(buy("a", "nope").err).toBe("UNKNOWN_SKU")
			for name, args in
				{
					grantPurchase = { purchaseId = "x", skuId = RECOLOR, robux = 0 },
					recordGift = { purchaseId = "x", skuId = `GIFT_{EDITION}`, robux = 0 },
					refundPurchase = { purchaseId = "x" },
					syncPasses = {},
				} :: { [string]: any }
			do
				t.expect(run(name, args, true).err).toBe("UNKNOWN_ACTION")
			end
		end)

		t.it("keeps the newest 200 receipts", function()
			local p, _, buy = setup()
			for i = 1, 203 do
				buy(`p{i}`, "PRODUCT_SERVER_CELEBRATION")
			end
			t.expect(#p.commerce.receipts).toBe(200)
			t.expect(p.commerce.receipts[200].purchaseId).toBe("p203")
			t.expect(p.commerce.receipts[1].purchaseId).toBe("p4")
		end)
	end)

	t.describe("Store refunds", function()
		t.it("cosmetic: takes it back and off, once, and can be bought again", function()
			local p, run, buy = setup()
			buy("a", EDITION)
			p.roster.crimson_crow.skin = EDITION_ID
			t.expect(run("refundPurchase", { purchaseId = "a" }).data.lost).toEqual({ EDITION_ID })
			t.expect(p.cosmetics[EDITION_ID]).toBe(nil)
			t.expect(p.roster.crimson_crow.skin).toBe(nil)
			t.expect(p.commerce.inbox[1].kind).toBe("REFUND_NOTICE")
			t.expect(run("refundPurchase", { purchaseId = "a" }).data.lost).toEqual({})
			t.expect(#p.commerce.inbox).toBe(1)
			t.expect(buy("a", EDITION).data.refunded).toBe(true)
			t.expect(p.cosmetics[EDITION_ID]).toBe(nil)
			buy("b", EDITION)
			t.expect(p.cosmetics[EDITION_ID].purchaseId).toBe("b")
		end)

		t.it("a refund that arrives before the purchase cancels it", function()
			local p, run, buy = setup()
			t.expect(run("refundPurchase", { purchaseId = "a" }).ok).toBe(true)
			t.expect(p.commerce.inbox).toEqual({}) -- nothing was taken, so nothing to tell
			t.expect(buy("a", EDITION).data.refunded).toBe(true)
			t.expect(p.cosmetics).toEqual({})
			t.expect(p.commerce.vouchers).toEqual({})
		end)

		t.it("a receipt too old for the list is still taken back", function()
			local p, run, buy = setup()
			buy("a", EDITION)
			p.commerce.receipts = {}
			run("refundPurchase", { purchaseId = "a", skuId = EDITION, at = tostring(Fixtures.NOW) })
			t.expect(p.cosmetics[EDITION_ID]).toBe(nil)
			run("refundPurchase", { purchaseId = "a", skuId = EDITION, at = tostring(Fixtures.NOW) })
			t.expect(#p.commerce.inbox).toBe(1)
		end)

		t.it("a second copy takes back its voucher, not the first copy", function()
			local p, run, buy = setup()
			buy("a", EDITION)
			buy("b", EDITION)
			run("refundPurchase", { purchaseId = "b" })
			t.expect(p.commerce.vouchers).toEqual({})
			t.expect(p.cosmetics[EDITION_ID].purchaseId).toBe("a")
		end)

		t.it("a spent voucher is reported, not taken from something else", function()
			local p, run, buy = setup()
			buy("a", EDITION)
			buy("b", EDITION)
			t.expect(run("useVoucher", { cosmeticId = "skin_yellow_flash_jade" }, true).ok).toBe(true)
			t.expect(#run("refundPurchase", { purchaseId = "b" }).data.review).toBe(1)
			t.expect(p.cosmetics.skin_yellow_flash_jade ~= nil).toBe(true)
		end)

		t.it("XP helper: takes only the wins that are left", function()
			local p, run, buy = setup()
			buy("a", "PRODUCT_XP_5")
			buy("b", "PRODUCT_XP_15")
			p.commerce.xpHelper[1].winsLeft = 2
			p.wallet.UNIT_XP = 500
			t.expect(run("refundPurchase", { purchaseId = "a" }).data.review).toEqual({ "3 helper wins already used" })
			t.expect(p.commerce.xpHelper).toEqual({ { purchaseId = "b", winsLeft = 15 } })
			t.expect(p.wallet.UNIT_XP).toBe(500)
			t.expect(run("refundPurchase", { purchaseId = "b" }).data.review).toEqual({})
			t.expect(p.commerce.xpHelper).toEqual({})
		end)

		t.it("unit: taken back if unused, kept once earned materials went in", function()
			local p, run, buy = setup()
			buy("a", "UNLOCK_LIMITLESS_FROST")
			p.teams.presets[2].slots[3] = "limitless_frost"
			p.teams.showcase = "limitless_frost"
			run("refundPurchase", { purchaseId = "a" })
			t.expect(p.roster.limitless_frost).toBe(nil)
			t.expect(p.teams.presets[2].slots[3]).toBe("")
			t.expect(p.roster[p.teams.showcase] ~= nil).toBe(true)

			buy("b", "UNLOCK_LIMITLESS_FROST")
			p.roster.limitless_frost.level = 2
			t.expect(#run("refundPurchase", { purchaseId = "b" }).data.review).toBe(1)
			t.expect(p.roster.limitless_frost.level).toBe(2)
		end)

		t.it("storage pass: the bag shrinks but nothing in it is lost", function()
			local p, run, _, ctx = setup({ passes = { PASS_GEAR_BAG = true } })
			local gear = {}
			for i = 1, 160 do
				gear[i] = { defId = "weapon_common" }
			end
			p.commerce.inbox[1] = { id = "g", kind = "SYSTEM", title = "", body = "", reward = { gear = gear }, at = 0 }
			t.expect(run("claimInbox", { id = "g" }, true).ok).toBe(true)
			ctx.passes = {}
			run("syncPasses", {})
			local n = 0
			for _ in p.gear do
				n += 1
			end
			t.expect(n).toBe(160)
		end)
	end)

	t.describe("Store seasons", function()
		local season = Seasons.list[1]
		local sku = `{string.upper(season.id)}_PREMIUM`

		t.it("opens premium for the running season and gives a voucher otherwise", function()
			local p, _, buy, ctx = setup({ now = season.startsAt + 5 })
			buy("a", sku)
			t.expect(p.season.premium).toBe(true)
			t.expect(buy("b", sku).data.vouchers).toEqual({ "RECOLOR", "RECOLOR", "RECOLOR" })
			ctx.now = season.endsAt + Calendar.DAY
			t.expect(#buy("c", sku).data.vouchers).toBe(3)
		end)

		t.it("a refund closes premium and takes back its cosmetics only", function()
			local p, run, buy = setup({ now = season.startsAt + 5 })
			buy("a", sku)
			buy("b", sku)
			local prize = (season.tiers[1].paid.cosmetics :: { string })[1]
			p.cosmetics[prize] = { source = "EARNED", at = 0 }
			p.cosmetics.mine = { source = "EARNED", at = 0 }
			p.season.paid = { ["1"] = true }
			p.season.xp = 300
			run("refundPurchase", { purchaseId = "b" })
			t.expect(p.season.premium).toBe(true)
			t.expect(p.commerce.vouchers).toEqual({})
			run("refundPurchase", { purchaseId = "a" })
			t.expect(p.season.premium).toBe(false)
			t.expect(p.season.xp).toBe(300)
			t.expect(p.cosmetics[prize]).toBe(nil)
			t.expect(p.cosmetics.mine ~= nil).toBe(true)
		end)

		t.it("buying it again after a refund is refunded in full too", function()
			local p, run, buy = setup({ now = season.startsAt + 5 })
			for _, purchaseId in { "a", "b" } do
				buy(purchaseId, sku)
				t.expect(p.season.premium).toBe(true)
				run("refundPurchase", { purchaseId = purchaseId })
				t.expect(p.season.premium).toBe(false)
			end
			t.expect(p.commerce.vouchers).toEqual({})
		end)

		t.it("a refund after the season takes back paid rewards still in the mail", function()
			local p, run, buy, ctx = setup({ now = season.startsAt + 5 })
			buy("a", sku)
			p.season.xp = 1e6
			ctx.now = season.endsAt
			Meta.refresh(p, ctx)
			t.expect(#p.commerce.inbox).toBe(2)
			run("refundPurchase", { purchaseId = "a" })
			t.expect(#p.commerce.inbox).toBe(2) -- the free track, and the notice
			t.expect(p.commerce.inbox[1].stack).toBe(nil)
			t.expect(p.commerce.inbox[2].kind).toBe("REFUND_NOTICE")
		end)
	end)

	t.describe("Store switches", function()
		t.it("still sells a pass that is only on trial", function()
			local p = setup()
			local passes, trials = { PASS_VIP = true }, { PASS_VIP = true }
			t.expect(Store.canBuy(p, shop({ passes = passes }), "PASS_VIP").err).toBe("ALREADY_OWNED")
			t.expect(Store.canBuy(p, shop({ passes = passes, trials = trials }), "PASS_VIP").ok).toBe(true)
			local card = findCard(Store.shelf(p, shop({ passes = passes, trials = trials }), listPrices()), "PASS_VIP")
			t.expect(card.owned).toBe(false)
			t.expect(card.err).toBe(nil)
		end)

		t.it("doesn't wish for what is switched off", function()
			local _, run, _, ctx = setup()
			ctx.flags = table.clone(ctx.flags)
			ctx.flags.SHOP_EXPANDED = false
			t.expect(run("wishlist", { cosmeticId = RECOLOR_ID, on = true }, true).err).toBe("NOT_FOR_SALE")
			t.expect(run("wishlist", { cosmeticId = RECOLOR_ID, on = false }, true).ok).toBe(true)
		end)
	end)

	t.describe("Store gifts", function()
		local GIFT = `GIFT_{EDITION}`

		local function receive(run: any, purchaseId: string): any
			return run("grantPurchase", { purchaseId = purchaseId, skuId = GIFT, robux = 0, fromName = "Mika" })
		end

		t.it("waits in the inbox once and is claimed once", function()
			local p, run = setup()
			receive(run, "a")
			t.expect(receive(run, "a").data.duplicate).toBe(true)
			t.expect(#p.commerce.inbox).toBe(1)
			t.expect(p.cosmetics[EDITION_ID]).toBe(nil)
			local id = p.commerce.inbox[1].id
			t.expect(run("claimInbox", { id = id }, true).ok).toBe(true)
			t.expect(p.cosmetics[EDITION_ID].source).toBe("GIFT")
			t.expect(run("claimInbox", { id = id }, true).err).toBe("NOT_FOUND")
		end)

		t.it("becomes a voucher if the friend got it first", function()
			local p, run, buy = setup()
			receive(run, "a")
			buy("b", EDITION)
			local claimed = run("claimInbox", { id = p.commerce.inbox[1].id }, true)
			t.expect(claimed.data.vouchers).toEqual({ "EDITION" })
			run("refundPurchase", { purchaseId = "a" })
			t.expect(p.commerce.vouchers).toEqual({})
			t.expect(p.cosmetics[EDITION_ID].purchaseId).toBe("b")
		end)

		t.it("a refund takes back an unopened or an opened gift", function()
			local p, run = setup()
			receive(run, "a")
			run("refundPurchase", { purchaseId = "a" })
			t.expect(#p.commerce.inbox).toBe(1)
			t.expect(p.commerce.inbox[1].kind).toBe("REFUND_NOTICE")
			receive(run, "b")
			run("claimInbox", { id = p.commerce.inbox[2].id }, true)
			t.expect(p.cosmetics[EDITION_ID] ~= nil).toBe(true)
			run("refundPurchase", { purchaseId = "b" })
			t.expect(p.cosmetics[EDITION_ID]).toBe(nil)
		end)

		t.it("the sender gets a receipt only, or a voucher if no friend is known", function()
			local p, run = setup()
			t.expect(run("recordGift", { purchaseId = "a", skuId = GIFT, robux = 199 }).ok).toBe(true)
			t.expect(p.cosmetics).toEqual({})
			t.expect(p.commerce.vouchers).toEqual({})
			run("grantPurchase", { purchaseId = "b", skuId = GIFT, robux = 199 })
			t.expect(p.commerce.vouchers).toEqual({ EDITION = 1 })
			run("refundPurchase", { purchaseId = "a" }) -- must not touch the voucher
			t.expect(p.commerce.vouchers).toEqual({ EDITION = 1 })
			run("refundPurchase", { purchaseId = "b" })
			t.expect(p.commerce.vouchers).toEqual({})
		end)

		t.it("checks the friend before the prompt", function()
			local p, run, buy = setup()
			local function why(ctx: any, sku: string, fromRestricted: boolean?): string?
				local result = Store.canGift(p, ctx, sku, fromRestricted == true)
				return if result.ok then nil else result.err
			end
			t.expect(why(shop(), GIFT)).toBe(nil)
			t.expect(why(shop(), EDITION)).toBe("UNKNOWN_SKU")
			t.expect(why(shop({ flags = {} }), GIFT)).toBe("NOT_AVAILABLE")
			t.expect(why(shop({ flags = { GIFTS = true } }), GIFT)).toBe("NOT_AVAILABLE")
			t.expect(why(shop({ disabled = { [EDITION] = true } }), GIFT)).toBe("NOT_AVAILABLE")
			t.expect(why(shop(), "GIFT_SKIN_SHOWPIECE_LIMITLESS_FROST_COSMIC")).toBe("FRIEND_NEEDS_UNIT")
			receive(run, "a")
			t.expect(why(shop(), GIFT)).toBe("FRIEND_OWNS_IT")
			buy("b", "SKIN_EDITION_YELLOW_FLASH_JADE")
			t.expect(why(shop(), "GIFT_SKIN_EDITION_YELLOW_FLASH_JADE")).toBe("FRIEND_OWNS_IT")
			t.expect(why(shop(), "GIFT_PASS_VIP")).toBe(nil)
			t.expect(why(shop({ passes = { PASS_VIP = true } }), "GIFT_PASS_VIP")).toBe("FRIEND_OWNS_IT")
			t.expect(why(shop({ passes = { PASS_VIP = true } }), "GIFT_BUNDLE_PASSES")).toBe("FRIEND_OWNS_IT")
			t.expect(why(shop(), "GIFT_PRODUCT_XP_5")).toBe(nil)
			t.expect(why(shop(), "GIFT_UNLOCK_YELLOW_FLASH")).toBe("FRIEND_OWNS_IT")
			p.settings.refuseGifts = true
			t.expect(why(shop(), GIFT)).toBe("GIFTS_REFUSED")
		end)

		t.it("keeps gems away from everyone who may not have them", function()
			local p = setup()
			local function why(ctx: any, sku: string, fromRestricted: boolean): string?
				local result = Store.canGift(p, ctx, sku, fromRestricted)
				return if result.ok then nil else result.err
			end
			local barred = shop({ restricted = true })
			t.expect(why(shop(), "GIFT_PRODUCT_GEMS_199", false)).toBe(nil)
			t.expect(why(barred, "GIFT_PRODUCT_GEMS_199", false)).toBe("GIFT_REGION")
			t.expect(why(shop(), "GIFT_PRODUCT_GEMS_199", true)).toBe("PAID_GEMS_RESTRICTED")
			t.expect(why(shop(), "GIFT_BUNDLE_HERO", true)).toBe("PAID_GEMS_RESTRICTED")
			t.expect(why(shop(), "GIFT_BUNDLE_PASSES", true)).toBe("PAID_GEMS_RESTRICTED")
			t.expect(why(barred, "GIFT_BUNDLE_HERO", true)).toBe(nil) -- that friend gets no gems
			t.expect(why(shop(), "GIFT_PASS_SPEED_3X", true)).toBe(nil)
			t.expect(why(shop({ restricted = true, policyPending = true }), "GIFT_BUNDLE_HERO", false))
				.toBe("NOT_READY")
		end)
	end)

	t.describe("Store inbox, wishlist and vouchers", function()
		t.it("keeps gear in the inbox until it fits", function()
			local p, run = setup()
			for i = 1, 150 do
				p.gear[`g{i}`] = {
					defId = "weapon_common",
					level = 0,
					secondary = "HP",
					origin = "test",
					paidDerived = false,
					bound = true,
					favorite = false,
					createdAt = 0,
				}
			end
			p.commerce.inbox[1] = {
				id = "a",
				kind = "SYSTEM",
				title = "",
				body = "",
				reward = { gear = { { defId = "weapon_common" } } },
				at = 0,
			}
			t.expect(run("claimInbox", { id = "a" }, true).err).toBe("GEAR_BAG_FULL")
			t.expect(#p.commerce.inbox).toBe(1)
			p.gear.g1 = nil
			t.expect(run("claimInbox", { id = "a" }, true).ok).toBe(true)
			t.expect(#p.commerce.inbox).toBe(0)
		end)

		t.it("wishes only for things on sale, and forgets them once owned", function()
			local p, run, buy = setup()
			t.expect(run("wishlist", { cosmeticId = "aura_vip", on = true }, true).err).toBe("NOT_FOR_SALE")
			t.expect(run("wishlist", { cosmeticId = RECOLOR_ID, on = true }, true).ok).toBe(true)
			t.expect(p.commerce.wishlist).toEqual({ [RECOLOR_ID] = true })
			buy("a", RECOLOR)
			t.expect(p.commerce.wishlist).toEqual({})
			t.expect(run("wishlist", { cosmeticId = RECOLOR_ID, on = true }, true).err).toBe("ALREADY_OWNED")
			t.expect(run("wishlist", { cosmeticId = "anything", on = false }, true).ok).toBe(true)
		end)

		t.it("spends a voucher on one item of its tier", function()
			local p, run = setup()
			t.expect(run("useVoucher", { cosmeticId = EDITION_ID }, true).err).toBe("NO_VOUCHER")
			p.commerce.vouchers = { SHOWPIECE = 1, RECOLOR = 2 }
			t.expect(run("useVoucher", { cosmeticId = EDITION_ID }, true).err).toBe("NO_VOUCHER")
			t.expect(run("useVoucher", { cosmeticId = "aura_vip" }, true).err).toBe("NOT_FOR_SALE")
			t.expect(run("useVoucher", { cosmeticId = "skin_limitless_frost_cosmic" }, true).err).toBe("UNIT_NOT_OWNED")
			t.expect(run("useVoucher", { cosmeticId = "skin_lightning_avenger_tempest" }, true).ok).toBe(true)
			t.expect(p.cosmetics.aura_emerald_tempest ~= nil).toBe(true) -- comes with it
			t.expect(run("useVoucher", { cosmeticId = RECOLOR_ID }, true).ok).toBe(true)
			t.expect(run("useVoucher", { cosmeticId = RECOLOR_ID }, true).err).toBe("ALREADY_OWNED")
			t.expect(p.commerce.vouchers).toEqual({ RECOLOR = 1 })
		end)
	end)

	t.describe("Store.canBuy", function()
		local function err(p: any, ctx: any, skuId: string): string?
			local result = Store.canBuy(p, ctx, skuId)
			return if result.ok then nil else result.err
		end

		t.it("knows every reason not to sell", function()
			local p, _, buy = setup()
			t.expect(err(p, shop(), "nope")).toBe("UNKNOWN_SKU")
			t.expect(err(p, shop({ flags = { SHOP_CORE = true } }), "PASS_VIP")).toBe("NOT_AVAILABLE")
			t.expect(err(p, shop({ flags = { SHOP_CORE = true } }), "PASS_COMBO_SOUND")).toBe(nil)
			if Products.byId.PASS_VIP.robloxId == 0 then
				t.expect(err(p, shop({ testPurchases = false }), "PASS_VIP")).toBe("NOT_AVAILABLE")
			end
			t.expect(err(p, shop({ passes = { PASS_VIP = true } }), "PASS_VIP")).toBe("ALREADY_OWNED")
			t.expect(err(p, shop(), `GIFT_{EDITION}`)).toBe("GIFT_NEEDS_FRIEND")
			t.expect(err(p, shop(), "SKIN_RECOLOR_LIMITLESS_FROST_DEEP_SEA")).toBe("UNIT_NOT_OWNED")
			t.expect(err(p, shop(), "BUNDLE_PASSES")).toBe(nil)
			t.expect(err(p, shop({ passes = { PASS_VIP = true } }), "BUNDLE_PASSES")).toBe("PART_OWNED")
			buy("a", "AURA_FIREFLY")
			t.expect(err(p, shop(), "AURA_FIREFLY")).toBe("ALREADY_OWNED")
			t.expect(err(p, shop({ disabled = { AURA_STORM = true } }), "AURA_STORM")).toBe("NOT_AVAILABLE")
			t.expect(err(p, shop({ disabledArt = { crimson_crow = true } }), RECOLOR)).toBe("NOT_AVAILABLE")
			t.expect(err(p, shop({ disabledArt = { yellow_flash = true } }), "UNLOCK_YELLOW_FLASH"))
				.toBe("NOT_AVAILABLE")
			t.expect(err(p, shop(), "BUNDLE_STARTER")).toBe(nil)
			buy("d", "BUNDLE_STARTER")
			t.expect(err(p, shop(), "BUNDLE_STARTER")).toBe("ALREADY_OWNED") -- one for each account
			t.expect(err(p, shop(), "UNLOCK_LIMITLESS_FROST")).toBe(nil)
			buy("b", "UNLOCK_LIMITLESS_FROST")
			t.expect(err(p, shop(), "UNLOCK_LIMITLESS_FROST")).toBe("ALREADY_OWNED")
			buy("c", "PRODUCT_XP_5")
			t.expect(err(p, shop(), "PRODUCT_XP_5")).toBe(nil)
		end)

		t.it("never sells Paid Gems to players Roblox bars from them", function()
			local p = setup()
			local barred = shop({ restricted = true })
			for _, sku in { "PRODUCT_GEMS_79", "PRODUCT_GEMS_199", "PRODUCT_GEMS_399", "PRODUCT_GEMS_999" } do
				t.expect(err(p, shop(), sku)).toBe(nil)
				t.expect(err(p, barred, sku)).toBe("PAID_GEMS_RESTRICTED")
				t.expect(findCard(Store.shelf(p, barred, listPrices()), sku)).toBe(nil)
			end
			-- Until Roblox has answered, nothing that depends on it is sold.
			local pending = shop({ restricted = true, policyPending = true })
			for _, sku in { "PRODUCT_GEMS_79", "BUNDLE_STARTER", "BUNDLE_HERO", "PASS_VIP" } do
				t.expect(err(p, pending, sku)).toBe("NOT_READY")
			end
			t.expect(err(p, pending, RECOLOR)).toBe(nil)
		end)

		t.it("always sells units at a fixed price to those players", function()
			local p = setup()
			local flags = table.clone(Fixtures.ctx().flags)
			flags.DIRECT_UNLOCK = false
			t.expect(err(p, shop({ flags = flags }), "UNLOCK_LIMITLESS_FROST")).toBe("NOT_AVAILABLE")
			t.expect(err(p, shop({ flags = flags, restricted = true }), "UNLOCK_LIMITLESS_FROST")).toBe(nil)
		end)

		t.it("sells no Paid Gems while there is nothing to use them on", function()
			local p = setup()
			local flags = table.clone(Fixtures.ctx().flags)
			flags.PAID_SUMMON = false
			t.expect(err(p, shop({ flags = flags }), "BUNDLE_HERO")).toBe("NOT_AVAILABLE")
			t.expect(err(p, shop({ flags = flags, restricted = true }), "BUNDLE_HERO")).toBe(nil)
			t.expect(err(p, shop({ flags = flags }), "BUNDLE_STARTER")).toBe(nil)
		end)

		t.it("sells a season's premium only while it runs", function()
			local p = setup()
			p.ftue.step, p.story.stars["s3-02"] = "DONE", 1
			local season = Seasons.list[1]
			local sku = `{string.upper(season.id)}_PREMIUM`
			t.expect(err(p, shop({ now = season.startsAt - 1 }), sku)).toBe("NOT_AVAILABLE")
			t.expect(err(p, shop({ now = season.startsAt }), sku)).toBe(nil)
			t.expect(err(p, shop({ now = season.endsAt }), sku)).toBe("NOT_AVAILABLE")
		end)

		t.it("offers a season's premium only to those who can open the Season", function()
			local p = setup()
			local season = Seasons.list[1]
			local sku = `{string.upper(season.id)}_PREMIUM`
			local ctx = shop({ now = season.startsAt })
			local function onShelf(): boolean
				for _, section in Store.shelf(p, ctx, {}) do
					if section.id == "SEASON" then
						return true
					end
				end
				return false
			end
			p.story.stars = { ["s1-10"] = 3 }
			t.expect(err(p, ctx, sku)).toBe("SEASON_LOCKED")
			t.expect(onShelf()).toBe(false)
			local gift = Products.giftFor[sku]
			if gift then
				t.expect(Store.canGift(p, ctx, gift, false).err).toBe("FRIEND_NO_SEASON")
			end
			p.ftue.step, p.story.stars["s3-02"] = "DONE", 1
			t.expect(err(p, ctx, sku)).toBe(nil)
			t.expect(onShelf()).toBe(true)
		end)

		t.it("stops at 45 queued celebration minutes", function()
			local p = setup()
			local sku = "PRODUCT_SERVER_CELEBRATION"
			local function queued(minutes: number): any
				return shop({ celebration = { fromName = "Mika", endsAt = Fixtures.NOW + minutes * 60 } })
			end
			t.expect(err(p, shop(), sku)).toBe(nil)
			t.expect(err(p, queued(30), sku)).toBe(nil)
			t.expect(err(p, queued(31), sku)).toBe("CELEBRATION_FULL")
			t.expect(err(p, queued(-5), sku)).toBe(nil)
		end)

		t.it("guards spending in one session", function()
			t.expect(Store.spendCheck(0, 1999, false)).toBe(nil) -- the first is never held up
			t.expect(Store.spendCheck(300, 498, false)).toBe(nil)
			t.expect(Store.spendCheck(300, 499, false)).toBe("CONFIRM_SPEND")
			t.expect(Store.spendCheck(300, 499, true)).toBe(nil)
			t.expect(Store.spendCheck(1000, 1999, true)).toBe(nil)
			t.expect(Store.spendCheck(9000, 1999, false)).toBe("CONFIRM_SPEND") -- it asks, and never forbids
			t.expect(Store.spendCheck(9000, 1999, true)).toBe(nil)
		end)
	end)

	t.describe("Store.shelf", function()
		t.it("shows only the three test products while the rest is off", function()
			local p = setup()
			local seen = {}
			for _, section in Store.shelf(p, shop({ flags = { SHOP_CORE = true } }), listPrices()) do
				for _, card in section.cards do
					table.insert(seen, card.skuId)
				end
			end
			table.sort(seen)
			t.expect(seen).toEqual({ "BUNDLE_STARTER", "PASS_COMBO_SOUND", "PRODUCT_XP_5" })
		end)

		t.it("hides unregistered products outside preview tests", function()
			local p = setup()
			for _, section in Store.shelf(p, shop({ testPurchases = false }), listPrices()) do
				for _, card in section.cards do
					t.expect(Products.byId[card.skuId].robloxId ~= 0).toBe(true)
				end
			end
		end)

		t.it("works out bundle savings from live prices", function()
			local p = setup()
			local prices = listPrices()
			local id = "BUNDLE_PASSES"
			t.expect(findCard(Store.shelf(p, shop(), prices), id).saving).toBe(196)
			prices.PASS_VIP = 4
			t.expect(findCard(Store.shelf(p, shop(), prices), id).saving).toBe(1)
			prices.PASS_VIP = 3 -- no cheaper than buying the parts
			t.expect(findCard(Store.shelf(p, shop(), prices), id)).toBe(nil)
			prices.PASS_VIP = nil :: any -- unknown, so we can't promise a saving
			t.expect(findCard(Store.shelf(p, shop(), prices), id)).toBe(nil)
			t.expect(findCard(Store.shelf(p, shop({ passes = { PASS_VIP = true } }), listPrices()), id)).toBe(nil)
		end)

		t.it("shows what this buyer really gets", function()
			local p, _, buy = setup()
			local first = findCard(Store.shelf(p, shop(), listPrices()), "PRODUCT_GEMS_399")
			t.expect(first.grants.resources).toEqual({ PAID_GEMS = 1100 })
			t.expect(first.doubled).toBe(true)
			buy("a", "PRODUCT_GEMS_399")
			t.expect(p.wallet.PAID_GEMS).toBe(1100)
			local second = findCard(Store.shelf(p, shop(), listPrices()), "PRODUCT_GEMS_399")
			t.expect(second.grants.resources).toEqual({ PAID_GEMS = 550 })
			t.expect(second.doubled).toBe(false)

			local hero = findCard(Store.shelf(p, shop({ restricted = true }), listPrices()), "BUNDLE_HERO")
			t.expect(hero.grants.resources).toEqual({ GOLD = 25000, UNIT_XP = 6500, GEAR_ORE = 450 })
			t.expect(hero.text).toBe((Products.byId.BUNDLE_HERO.gemFree :: any).text)
			t.expect(findCard(Store.shelf(p, shop(), listPrices()), "BUNDLE_STARTER").waits).toEqual({})
			p.roster.yellow_flash = nil
			local starter = findCard(Store.shelf(p, shop(), listPrices()), "BUNDLE_STARTER")
			t.expect(starter.waits).toEqual({ "yellow_flash" })
			t.expect(starter.err).toBe(nil)
		end)

		t.it("marks what is owned, needed, free elsewhere and giftable", function()
			local p, _, buy = setup()
			buy("a", RECOLOR)
			p.commerce.vouchers = { EDITION = 1 }
			p.commerce.wishlist = { [EDITION_ID] = true }
			local shelf = Store.shelf(p, shop({ passes = { PASS_VIP = true } }), { [EDITION] = 150 })
			t.expect(findCard(shelf, RECOLOR).owned).toBe(true)
			t.expect(findCard(shelf, RECOLOR).price).toBe(nil) -- never a made-up price
			t.expect(findCard(shelf, "PASS_VIP").owned).toBe(true)
			local edition = findCard(shelf, EDITION)
			t.expect(edition.price).toBe(150)
			t.expect(edition.wished).toBe(true)
			t.expect(edition.voucher).toBe("EDITION")
			t.expect(edition.giftSkuId).toBe(`GIFT_{EDITION}`)
			t.expect(findCard(shelf, "UNLOCK_LIMITLESS_FROST").freeRoute).toBe("or 300 Summon Points")
			t.expect(findCard(shelf, "UNLOCK_CHERRY_BLOSSOM_MEDIC")).toBe(nil) -- no art yet
			t.expect(findCard(shelf, SHOWPIECE).voucher).toBe(nil)
			t.expect(findCard(shelf, "SKIN_RECOLOR_LIMITLESS_FROST_DEEP_SEA").needsUnits).toEqual({ "limitless_frost" })
			t.expect(findCard(shelf, `GIFT_{EDITION}`)).toBe(nil)
		end)

		t.it("features four skins for 72 hours without hiding any", function()
			local p = setup()
			local first = Store.shelf(p, shop(), listPrices())[1]
			t.expect(first.id).toBe("FEATURED")
			t.expect(#first.cards).toBe(4)
			local endsAt = first.endsAt :: number
			t.expect(endsAt > Fixtures.NOW and endsAt <= Fixtures.NOW + 72 * Calendar.HOUR).toBe(true)
			local same = Store.shelf(p, shop({ now = endsAt - 1 }), listPrices())[1]
			t.expect(same.cards[1].skuId).toBe(first.cards[1].skuId)
			local later = Store.shelf(p, shop({ now = endsAt }), listPrices())
			t.expect(later[1].cards[1].skuId ~= first.cards[1].skuId).toBe(true)
			table.remove(later, 1)
			for _, card in first.cards do
				t.expect(findCard(later, card.skuId) ~= nil).toBe(true)
			end
		end)
	end)
end
