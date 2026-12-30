--!strict
-- The shop: what can be bought, what is said, and what happens after.

local Page = require("../../tools/ui/preview/Page")

local LANTERN = "SKIN_EDITION_YELLOW_FLASH_LANTERN"

type Options = {
	state: string?,
	params: any?,
	edit: ((any) -> ())?,
	-- Pretends these exist on Roblox, sold at what `info` answers.
	info: ((id: number) -> any)?,
	ids: { [string]: number }?,
}

local function launchOnly(state: any)
	state.flags = { SHOP_CORE = true }
end

local function shop(options: Options?): Page.Page
	local opts: Options = options or {}
	local page = Page.new({ state = opts.state, edit = opts.edit })
	if opts.ids then
		local services = page.world.services
		services.MarketplaceService.GetProductInfoAsync = function(_, id)
			return (opts.info :: any)(id)
		end
		local module = services.ReplicatedStorage:FindFirstChild("Products", true)
		local products = page.world:require(module)
		for skuId, id in opts.ids do
			products.byId[skuId].robloxId = id
		end
	end
	page:open("Shop", opts.params)
	page:step(0.8)
	return page
end

local function asked(page: Page.Page, name: string): { any }
	local out = {}
	for _, request in page.server.requests do
		if request.name == name then
			table.insert(out, request)
		end
	end
	return out
end

-- Goes to a section of the shop: its group at the side, then the button above the
-- cards if the group has more of them. False if it isn't there.
local GROUP = { FEATURED = "FEATURED", BUNDLES = "FEATURED", GEMS = "GEMS", SKINS = "SKINS", UNITS = "UNITS" }
local function offers(page: any, section: string): boolean
	local tab = "Tab" .. (GROUP[section] or "MORE")
	if not page:has(tab) then
		return false
	end
	page:click(tab)
	if not page:has("Content.Section") then
		return true
	end
	page:click("Content.Section")
	local there = page:has("Section_" .. section)
	page:click(if there then "Section_" .. section else "Close")
	return there
end

return function(t)
	local function clean(page: Page.Page)
		t.expect(table.concat(page:problems(), "\n")).toBe("")
	end

	t.describe("Shop", function()
		t.it("shows the three launch products with live prices and no tabs", function()
			local page = shop({ edit = launchOnly })
			for _, skuId in { "BUNDLE_STARTER", "PASS_COMBO_SOUND", "PRODUCT_XP_5" } do
				t.expect(page:has(skuId .. ".Face.Price")).toBe(true)
			end
			t.expect(page:has("TabFEATURED")).toBe(false)
			clean(page)
		end)

		t.it("buys the starter bundle, shows it, and puts everything on", function()
			local page = shop({ edit = launchOnly, params = { placement = "season" } })
			page:click("BUNDLE_STARTER.Face.ItemName")
			t.expect(#asked(page, "Shop.prompt")).toBe(0) -- the story first
			page:click("Buy")
			local request = asked(page, "Shop.prompt")[1]
			t.expect(request.args.skuId).toBe("BUNDLE_STARTER")
			t.expect(request.args.placement).toBe("season")
			t.expect(page:has("IT'S YOURS!")).toBe(true)
			clean(page)
			page:click("PutOn")
			local profile = page.server.state.profile
			t.expect(profile.commerce.receipts[1].gave).toEqual({ FREE_GEMS = 1000 })
			t.expect(profile.roster.yellow_flash.skin).toBe("skin_yellow_flash_midnight")
			t.expect(profile.equipped.FRAME).toBe("frame_midnight")
			t.expect(profile.equipped.TRAIL).toBe("trail_midnight")
			t.expect(page:has("IT'S YOURS!")).toBe(false)
			t.expect(page:has("TAKE IT OFF")).toBe(true) -- the item, still open
			page:click("Equip")
			t.expect(profile.equipped.FRAME).toBe(nil)
			t.expect(profile.roster.yellow_flash.skin).toBe(nil)
		end)

		t.it("buys a helper again and again, and says how many wins are left", function()
			local page = shop({ params = { skuId = "PRODUCT_XP_5" } })
			page:click("Buy")
			t.expect(page:has("IT'S YOURS!")).toBe(true)
			page:click("Done")
			t.expect(page:has("You have 5 wins with double XP left.")).toBe(true)
			page:click("Buy")
			page:click("Done")
			t.expect(page:has("You have 10 wins with double XP left.")).toBe(true)
		end)

		t.it("makes no fuss when Roblox's prompt is closed", function()
			local page = shop({
				ids = { PRODUCT_XP_5 = 77 },
				info = function()
					return { PriceInRobux = 21, IsForSale = true }
				end,
				params = { skuId = "PRODUCT_XP_5" },
			})
			t.expect(page:has("21 ROBUX")).toBe(true) -- this player's own price
			t.expect(page:has("Test")).toBe(false)
			page.server.prompt = function(_, args)
				return { ok = true, data = { skuId = args.skuId } }
			end
			page:click("Buy")
			local before = table.concat(page:texts(), "\n")
			local Players = page.world.services.Players
			page.world.services.MarketplaceService.PromptProductPurchaseFinished:Fire(
				Players.LocalPlayer.UserId,
				77,
				false
			)
			page:step(30)
			t.expect(table.concat(page:texts(), "\n")).toBe(before)
			-- Paid this time, but the item takes a while.
			page:click("Buy")
			page.world.services.MarketplaceService.PromptProductPurchaseFinished:Fire(
				Players.LocalPlayer.UserId,
				77,
				true
			)
			page:step(21)
			t.expect(page:has("Roblox is still finishing up. Your item will show up soon.")).toBe(true)
			page.server:run(
				page.world,
				"Store.grantPurchase",
				{ purchaseId = "late", skuId = "PRODUCT_XP_5", robux = 21 },
				false
			)
			page:step(0.6)
			t.expect(page:has("IT'S YOURS!")).toBe(true)
		end)

		t.it("can't buy what has no price, and can ask again", function()
			local answers = 0
			local page = shop({
				ids = { PRODUCT_XP_5 = 77 },
				info = function()
					answers += 1
					if answers <= 3 then
						error("no answer")
					end
					return { PriceInRobux = 29 }
				end,
				params = { skuId = "PRODUCT_XP_5" },
			})
			t.expect(page:has("Buy")).toBe(true)
			page:click("Buy") -- still waiting for a price
			t.expect(#asked(page, "Shop.prompt")).toBe(0)
			page:step(4)
			t.expect(page:has("Buy")).toBe(false)
			t.expect(page:has("We couldn't get the price, so you can't buy this right now.")).toBe(true)
			page:click("Retry")
			page:step(0.5)
			t.expect(page:has("29 ROBUX")).toBe(true)
		end)

		t.it("asks once more after a few purchases, then buys", function()
			local page = shop({ params = { skuId = "PRODUCT_XP_5" } })
			local calls = {}
			page.server.prompt = function(_, args)
				table.insert(calls, page.world.clock)
				if #calls == 1 then
					return { ok = false, err = "CONFIRM_SPEND" }
				end
				return { ok = true, data = { skuId = args.skuId } }
			end
			page:click("Buy")
			t.expect(#calls).toBe(1)
			page:click("Yes")
			page:step(1)
			t.expect(#calls).toBe(2)
			t.expect(calls[2] - calls[1] >= 0.7).toBe(true) -- faster ones don't count
		end)

		t.it("saying no to that question asks for nothing", function()
			local page = shop({ params = { skuId = "PRODUCT_XP_5" } })
			page.server.prompt = function()
				return { ok = false, err = "CONFIRM_SPEND" }
			end
			page:click("Buy")
			page:click("No")
			page:step(1)
			t.expect(#asked(page, "Shop.prompt")).toBe(1)
		end)

		t.it("gives a gift after saying who gets what", function()
			local page = shop({ state = "rich", params = { skuId = LANTERN } })
			page:click("Gift")
			page:click("Person2.Give")
			t.expect(#asked(page, "Gift.prompt")).toBe(0)
			local words = table.concat(page:texts(), "\n")
			t.expect(string.find(words, "Your friend gets Lantern Flash in their inbox.", 1, true) ~= nil).toBe(true)
			clean(page)
			page:click("Yes")
			local request = asked(page, "Gift.prompt")[1]
			t.expect(request.args.userId).toBe(2)
			t.expect(request.args.skuId).toBe("GIFT_" .. LANTERN)
			t.expect(page:has("GIFT SENT!")).toBe(true)
			t.expect(page.server.state.profile.cosmetics.skin_yellow_flash_lantern).toBe(nil)
		end)

		t.it("says why a friend can't get a gift", function()
			local page = shop({ state = "rich", params = { skuId = LANTERN } })
			page.server.prompt = function()
				return { ok = false, err = "FRIEND_OWNS_IT" }
			end
			page:click("Gift")
			page:click("Person2.Give")
			page:click("Yes")
			t.expect(page:has("Your friend already has that, or part of it.")).toBe(true)
			t.expect(page:has("GIFT SENT!")).toBe(false)
		end)

		t.it("trades a voucher for a skin of that kind", function()
			local page = shop({
				state = "rich",
				params = { tab = "VOUCHERS" },
				edit = function(state)
					state.profile.commerce.vouchers = { EDITION = 1 }
				end,
			})
			page:click(LANTERN .. ".Face.ItemName")
			page:click("Voucher")
			page:click("Yes")
			local profile = page.server.state.profile
			t.expect(profile.cosmetics.skin_yellow_flash_lantern ~= nil).toBe(true)
			t.expect(profile.commerce.vouchers.EDITION).toBe(nil)
			t.expect(#asked(page, "Shop.prompt")).toBe(0)
			t.expect(page:has("IT'S YOURS!")).toBe(true)
			page:click("PutOn")
			t.expect(profile.roster.yellow_flash.skin).toBe("skin_yellow_flash_lantern")
			t.expect(offers(page, "VOUCHERS")).toBe(false)
		end)

		t.it("keeps a wishlist", function()
			local page = shop({ state = "rich", params = { skuId = LANTERN } })
			page:click("Wish")
			t.expect(page.server.state.profile.commerce.wishlist.skin_yellow_flash_lantern).toBe(true)
			page:click("Wish")
			t.expect(page.server.state.profile.commerce.wishlist.skin_yellow_flash_lantern).toBe(nil)
			page:click("Wish")
			page:click("Close")
			t.expect(offers(page, "WISHLIST")).toBe(true)
		end)

		t.it("opens at an item, or says it isn't sold", function()
			local page = shop({ state = "rich", params = { skuId = "BUNDLE_FESTIVAL_LANTERN" } })
			t.expect(page:has("LANTERN FESTIVAL SET")).toBe(true)
			t.expect(page:has("One by one these cost 2,495 Robux. The set saves you 496.")).toBe(true)
			local closed = shop({ edit = launchOnly, params = { skuId = "PASS_VIP" } })
			t.expect(closed:has("That isn't in the shop right now.")).toBe(true)
			t.expect(closed:has("Buy")).toBe(false)
		end)

		t.it("shows the amount this player really gets, the first time and after", function()
			local page = shop({ state = "rich", params = { skuId = "PRODUCT_GEMS_399" } })
			t.expect(page:has("1,100")).toBe(true)
			t.expect(page:has("Twice as many, only this first time. After that this pack gives 550.")).toBe(true)
			page:click("Buy")
			t.expect(page:has("You got 1,100 Paid Gems!")).toBe(true)
			clean(page)
			page:click("Done")
			t.expect(page.server.state.profile.wallet.PAID_GEMS >= 1100).toBe(true)
			t.expect(page:has("Twice as many, only this first time. After that this pack gives 550.")).toBe(false)
			t.expect(
				page:has(
					"Paid Gems can only be used for the paid summon: 500 for 10 units. Enough for 1 paid summon, with 50 left over."
				)
			).toBe(true)
		end)

		t.it("shows players who may not have gems their own version, and no gems", function()
			local page = shop({
				state = "rich",
				params = { skuId = "BUNDLE_HERO" },
				edit = function(state)
					state.restricted = true
				end,
			})
			t.expect(page:has("TabGEMS")).toBe(false)
			t.expect(page:has("25,000 Gold")).toBe(true)
			for _, text in page:texts() do
				t.expect(string.find(text, "Paid Gems", 1, true)).toBe(nil)
			end
			page:click("Buy")
			t.expect(page.server.state.profile.commerce.receipts[1].gave.GOLD).toBe(25000)
			clean(page)
		end)

		t.it("says that the starter skin waits for its unit", function()
			local page = shop({
				params = { skuId = "BUNDLE_STARTER" },
				edit = function(state)
					state.profile.roster.yellow_flash = nil
				end,
			})
			t.expect(page:has("The skin is for Yellow Flash. It waits until that unit joins you.")).toBe(true)
			page:click("Buy")
			page:click("PutOn") -- the frame and the trail fit already
			t.expect(page.server.state.profile.equipped.FRAME).toBe("frame_midnight")
			clean(page)
		end)

		t.it("tells a gift giver that some friends get no gems", function()
			local page = shop({ state = "rich", params = { skuId = "BUNDLE_HERO" } })
			page:click("Gift")
			local words = table.concat(page:texts(), "\n")
			t.expect(string.find(words, "Some players can't have Gems from Robux", 1, true) ~= nil).toBe(true)
			clean(page)
		end)

		t.it("sends you to summon for a skin whose unit you don't have", function()
			local page = shop({
				state = "rich",
				params = { skuId = "SKIN_EDITION_CRIMSON_CROW_LANTERN" },
				edit = function(state)
					state.profile.roster.crimson_crow = nil
				end,
			})
			t.expect(page:has("Buy")).toBe(false)
			page:click("GoSummon")
			t.expect((page:module("App/Router").current())).toBe("Summon")
		end)

		t.it("every section and every product opens cleanly", function()
			for _, state in { "rich", "everything" } do
				local page = shop({ state = state })
				local sections = page:module("Screens/Shop/Shelf").sections()
				local Detail = page:module("Screens/Shop/Detail")
				local found = {}
				for _, section in sections do
					offers(page, section.id)
					for _, problem in page:problems() do
						table.insert(found, `{section.id}: {problem}`)
					end
					for _, card in section.cards do
						page:run(function()
							Detail.open(card.skuId, "shop")
						end)
						page:step(0.3)
						for _, problem in page:problems() do
							table.insert(found, `{card.skuId}: {problem}`)
						end
						page:run(page:module("App/Router").back)
					end
				end
				t.expect(table.concat(found, "\n")).toBe("")
			end
		end)
	end)
end
