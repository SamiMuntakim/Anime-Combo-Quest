--!strict
-- The auction house screen: looking, filtering, buying, selling, and the stalls.

local Auction = require("../../src/shared/Data/Auction")
local Page = require("../../tools/ui/preview/Page")
local Upgrades = require("../../src/shared/Meta/Upgrades")

local function open(params: any?, edit: ((any) -> ())?): any
	local page = Page.new({ stubs = true, state = "rich", edit = edit })
	assert(page:open("Auction", params))
	page:step(1)
	return page
end

local function count(list: { [any]: any }): number
	local n = 0
	for _ in list do
		n += 1
	end
	return n
end

local function says(page: any, words: string): boolean
	return string.find(string.lower(table.concat(page:texts(), "\n")), string.lower(words), 1, true) ~= nil
end

return function(t)
	local function clean(page: any)
		t.expect(table.concat(page:problems(), "\n")).toBe("")
	end

	t.describe("Auction screen: the market", function()
		t.it("shows twelve stalls a page and turns pages", function()
			local page = open()
			t.expect(page:has("Card12")).toBe(true)
			t.expect(page:find("Pager.Page").Text).toBe("1/2")
			page:click("After")
			page:step(0.5)
			t.expect(page:find("Pager.Page").Text).toBe("2/2")
			clean(page)
		end)

		t.it("filters by unit, and shows all again", function()
			local page = open()
			page:click("Filter")
			page:click("Unit")
			page:click("Pick_limitless_frost")
			page:click("Done")
			page:step(0.5)
			t.expect(says(page, "limitless frost")).toBe(true)
			t.expect(page:has("Card4")).toBe(false)
			page.server.market = {}
			page:click("Filter")
			page:click("Dearest")
			page:click("Done")
			page:step(0.5)
			t.expect(says(page, "nothing like that")).toBe(true)
			clean(page)
			page:click("SHOW ALL")
			page:step(0.5)
			t.expect(says(page, "the stalls are empty")).toBe(true)
		end)

		t.it("says what a copy does, and asks before a big buy", function()
			local page = open({ unit = "limitless_frost" })
			local before = page.server.state.profile
			local function copies(p: any): number
				return Upgrades.copies(p, "limitless_frost")
			end
			local gold, had = before.wallet.GOLD, copies(before)
			t.expect(says(page, "extra copy")).toBe(true)
			page:click("Buy")
			page:step(0.5)
			t.expect(page:has("BUY THIS?")).toBe(true)
			t.expect(page.server.state.profile.wallet.GOLD).toBe(gold)
			page:click("GO BACK")
			page:step(0.5)
			t.expect(page.server.state.profile.wallet.GOLD).toBe(gold)
			page:click("Buy")
			page:step(0.5)
			page:click("BUY IT")
			page:step(1)
			local after = page.server.state.profile
			t.expect(copies(after)).toBe(had + 1)
			t.expect(after.wallet.GOLD < gold).toBe(true)
			t.expect(page:has("IT'S YOURS!")).toBe(true)
			clean(page)
		end)

		t.it("shows bought gear with its real level", function()
			local page = open({ kind = "GEAR", slot = "WEAPON", quality = "COMMON", sort = "DEAR" })
			local bag = count(page.server.state.profile.gear)
			page:click("Buy")
			page:step(0.5)
			if page:has("BUY IT") then
				page:click("BUY IT")
			end
			page:step(1)
			t.expect(count(page.server.state.profile.gear)).toBe(bag + 1)
			t.expect(page:has("Training Blade +5")).toBe(true)
		end)

		t.it("sends a player without the Gold to where Gold comes from", function()
			local page = open({ sort = "DEAR" }, function(state)
				state.profile.wallet.GOLD = 900
			end)
			t.expect(says(page, "get more gold")).toBe(true)
			page:click("Buy")
			page:step(0.5)
			t.expect(page.server.state.profile.wallet.GOLD).toBe(900)
			t.expect(page:has("BUY THIS?")).toBe(false)
		end)

		t.it("offers another try when the market is busy", function()
			local page = Page.new({ stubs = true, state = "rich" })
			page.server.failWith = "MARKET_BUSY"
			page:open("Auction")
			page:step(1)
			t.expect(page:has("TRY AGAIN")).toBe(true)
			clean(page)
			page.server.failWith = nil
			page:click("TRY AGAIN")
			page:step(0.5)
			t.expect(page:has("Card1")).toBe(true)
		end)
	end)

	t.describe("Auction screen: selling", function()
		t.it("puts something up at the price that was shown", function()
			local page = open({ tab = "sell" })
			local before = page.server.state.profile
			local stalls, gold = count(before.auction.escrow), before.wallet.GOLD
			page:click("More")
			local text = page:find("Asking.Gold").Text
			local price = tonumber((string.gsub(text, ",", ""))) :: number
			t.expect(says(page, page:find("Payout").Text)).toBe(true)
			page:click("List")
			page:step(0.5)
			local after = page.server.state.profile
			t.expect(count(after.auction.escrow)).toBe(stalls + 1)
			t.expect(after.wallet.GOLD).toBe(gold - Auction.fee(price))
			t.expect(page:has("Stall5.TakeBack")).toBe(true)
			clean(page)
			page:click("SELL")
			page:step(0.5)
			t.expect(page:has("STALLS FULL")).toBe(true)
		end)

		t.it("explains where things to sell come from", function()
			local page = open({ tab = "sell" }, function(state)
				state.profile.gear, state.profile.copies = {}, {}
			end)
			t.expect(page:has("NOTHING TO SELL YET")).toBe(true)
			clean(page)
		end)

		t.it("lets a new player look, but not trade", function()
			local page = open({ tab = "sell" }, function(state)
				state.profile.counters.life.values.DAYS_PLAYED = 3
			end)
			t.expect(says(page, "2 more days")).toBe(true)
			page:click("LOOK AROUND")
			page:step(0.5)
			t.expect(page:has("NOT YET")).toBe(true)
			clean(page)
		end)
	end)

	t.describe("Auction screen: my stalls", function()
		t.it("pays out a sale once and hands back what didn't sell", function()
			local page = open({ tab = "sales" })
			local gold = page.server.state.profile.wallet.GOLD
			clean(page)
			page:click("Collect")
			page:step(1)
			t.expect(page:has("SOLD!")).toBe(true)
			t.expect(page.server.state.profile.wallet.GOLD > gold).toBe(true)
			page:click("Ok")
			page:step(0.5)
			t.expect(page:has("Collect")).toBe(false)
			local stalls = count(page.server.state.profile.auction.escrow)
			page:click("Stall1.TakeBack")
			page:step(0.5)
			t.expect(count(page.server.state.profile.auction.escrow)).toBe(stalls - 1)
		end)

		t.it("asks before a stall closes early", function()
			local page = open({ tab = "sales" })
			local stalls = count(page.server.state.profile.auction.escrow)
			page:click("Stall3.TakeBack")
			page:step(0.5)
			t.expect(page:has("TAKE IT BACK?")).toBe(true)
			t.expect(count(page.server.state.profile.auction.escrow)).toBe(stalls)
		end)

		t.it("stays open when the market is closed", function()
			local page = open(nil, function(state)
				state.flags.AUCTION_OPEN = false
			end)
			t.expect(page:has("TAKING A BREAK")).toBe(true)
			page:click("MY STALLS")
			page:step(0.5)
			t.expect(page:has("Collect")).toBe(true)
		end)
	end)
end
