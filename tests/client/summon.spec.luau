--!strict
-- The summon altar, driven like a player would.

local Economy = require("../../src/shared/Data/Economy")
local Page = require("../../tools/ui/preview/Page")

local function altar(gems: number, edit: ((any) -> ())?): Page.Page
	local page = Page.new({
		edit = function(state)
			state.profile.wallet.FREE_GEMS = gems
			if edit then
				edit(state)
			end
		end,
	})
	-- Always a Rare, so no Mythic's cutscene gets in between.
	page.server.ctx.roll = function(): number
		return 0
	end
	page:open("Summon")
	page:step(0.6)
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

local function clean(t: any, page: Page.Page)
	t.expect(table.concat(page:problems(), "\n")).toBe("")
end

return function(t)
	t.describe("Summon", function()
		t.it("summons one, plays the reveal and ends on the result", function()
			local page = altar(5000)
			page:click("Pull1")
			page:step(0.1)
			t.expect(#asked(page, "Summon.pull")).toBe(1)
			-- Paid and saved before anything moves, and skippable from the start.
			t.expect(page.server.state.profile.wallet.FREE_GEMS).toBe(5000 - Economy.PULL_COST)
			t.expect(page:has("SKIP")).toBe(true)
			t.expect(page:has("Done")).toBe(false)
			page:step(2.2)
			t.expect(page:has("Done")).toBe(true)
			t.expect(page:has("SKIP")).toBe(false)
			clean(t, page)
			page:click("Done")
			page:step(0.3)
			t.expect(page:has("Done")).toBe(false)
		end)

		t.it("leads to the new unit's page", function()
			local page = altar(5000)
			page:click("Pull1")
			page:step(2.2)
			page:click("SeeUnit")
			local id, params = page:module("App/Router").current()
			t.expect(id).toBe("Units")
			t.expect(params.unitId).toBe(asked(page, "Summon.pull")[1].result.data.pulls[1].unitId)
		end)

		t.it("summons ten in about five seconds and shows them all", function()
			local page = altar(5000)
			page:click("Pull10")
			page:step(5)
			for i = 1, 10 do
				t.expect(page:has("Pull" .. i)).toBe(true)
			end
			clean(t, page)
			page:click("Again")
			page:step(0.2)
			t.expect(#asked(page, "Summon.pull")).toBe(2)
			t.expect(page:has("SKIP")).toBe(true)
		end)

		t.it("skips to the result, by tap or by setting", function()
			local page = altar(5000)
			page:click("Pull10")
			page:step(0.1)
			page:click("SKIP")
			page:step(0.1)
			t.expect(page:has("Done")).toBe(true)

			-- The setting only counts with the pass.
			for _, owned in { true, false } do
				local quick = altar(5000, function(state)
					state.profile.settings.skipSummonReveal = true
					state.profile.pity.main = { epic = 0, legendary = 0, mythic = 0 }
					state.passes.PASS_SKIP_SUMMON = owned
				end)
				quick:click("Pull1")
				quick:step(0.1)
				t.expect(quick:has("Done")).toBe(owned)
				t.expect(quick:has("SKIP")).toBe(not owned)
			end
		end)

		t.it("gives a Legendary among ten its moment, and a tap still moves on", function()
			local rare = { unitId = "gale_ronin", rarity = "RARE", new = false, copy = "c1" }
			local gold = { unitId = "yellow_flash", rarity = "LEGENDARY", new = true }
			local function play(legendary: number?): (Page.Page, number)
				local page = altar(5000)
				local pulls: { any } = table.create(10, rare)
				if legendary then
					pulls[legendary] = gold
				end
				page:module("Screens/Summon/Reveal").play(pulls, {})
				local seconds = 0
				while not page:has("Done") and seconds < 10 do
					page:step(0.1)
					seconds += 0.1
				end
				page:step(0.5) -- the cards have popped up
				clean(t, page)
				return page, seconds
			end
			local _, plain = play()
			for _, place in { 1, 5, 10 } do
				local _, long = play(place)
				t.expect(math.abs(long - plain - 0.9) < 0.25).toBe(true)
			end

			local page = altar(5000)
			local pulls: { any } = table.create(10, rare)
			pulls[3] = gold
			page:module("Screens/Summon/Reveal").play(pulls, {})
			page:step(0.8 + 0.36 * 2 + 0.2) -- the white shape
			t.expect(page:has("YELLOW FLASH")).toBe(false)
			page:step(0.4)
			t.expect(page:has("YELLOW FLASH")).toBe(true)
			t.expect(page:has("RarityPlate")).toBe(true)
			page:step(0.4)
			t.expect(page:has("RarityPlate")).toBe(true)
			page:click("Hurry")
			page:step(0.1)
			t.expect(page:has("RarityPlate")).toBe(false)
			t.expect(page:has("GALE RONIN")).toBe(true)
			page:click("SKIP")
			page:step(0.1)
			t.expect(page:has("Pull10")).toBe(true)
			clean(t, page)
		end)

		t.it("hurries along with a tap anywhere", function()
			local page = altar(5000)
			page:click("Pull1")
			page:step(0.1)
			page:click("Hurry") -- to the burst
			page:step(1.3)
			t.expect(page:has("Done")).toBe(true)
		end)

		t.it("plays a Mythic's cutscene even when skipping", function()
			local page = altar(5000)
			local done = false
			page:module("Screens/Summon/Reveal")
				.play({ { unitId = "limitless_frost", rarity = "MYTHIC", new = true } }, {
					skip = true,
					onClose = function()
						done = true
					end,
				})
			page:step(1)
			t.expect(page:has("Cutscene")).toBe(true)
			t.expect(page:has("Done")).toBe(false)
			page:step(7)
			t.expect(page:has("Cutscene")).toBe(false)
			t.expect(page:has("NEW UNIT!")).toBe(true)
			clean(t, page)
			page:click("Done")
			t.expect(done).toBe(true)
		end)

		t.it("holds a still picture for less motion, and a tap moves on", function()
			local page = altar(5000)
			page:module("UI").Motion.reduced = true
			page:module("Screens/Summon/Reveal")
				.play({ { unitId = "limitless_frost", rarity = "MYTHIC", new = false, copy = "c1" } }, {})
			page:step(1)
			t.expect(page:has("LIMITLESS FROST")).toBe(true)
			page:click("CutsceneTap")
			page:step(0.3)
			t.expect(page:has("Extra copy! It's in your bag")).toBe(true)
			t.expect(page:has("GRADE UP!")).toBe(false)
		end)

		t.it("sells the paid summon for Paid Gems only", function()
			local page = altar(5000, function(state)
				state.flags.PAID_SUMMON = true
				state.profile.wallet.PAID_GEMS = 750
			end)
			page:click("PAID 10X")
			page:step(0.4)
			t.expect(page:has("Pull1")).toBe(false)
			t.expect(page:has("Exchange")).toBe(false)
			clean(t, page)
			page:click("Pull10")
			page:step(0.1)
			t.expect(asked(page, "Summon.pull")[1].result.ok).toBe(true)
			local p = page.server.state.profile
			t.expect(p.wallet.PAID_GEMS).toBe(250)
			t.expect(p.wallet.FREE_GEMS).toBe(5000)
			t.expect(p.wallet.SUMMON_POINTS).toBe(0)
		end)

		t.it("leads to Paid Gems only from the paid summon", function()
			local page = altar(0, function(state)
				state.flags.PAID_SUMMON = true
			end)
			t.expect(page:has("GetPaidGems")).toBe(false)
			page:click("PAID 10X")
			page:step(0.4)
			page:click("Pull10")
			page:step(0.6)
			t.expect(#asked(page, "Summon.pull")).toBe(0)
			local sold = page:module("App/ShopLink").can("PRODUCT_GEMS_79")
			t.expect((page:module("App/Router").current())).toBe(if sold then "Shop" else "Summon")
			t.expect(page:has("GET PAID GEMS")).toBe(not sold)
		end)

		t.it("never shows the paid summon where it isn't allowed", function()
			for _, why in { "flag", "policy" } do
				local page = altar(5000, function(state)
					state.flags.PAID_SUMMON = why == "policy"
					state.flags.FEATURED_BANNER = true
					state.restricted = why == "policy"
				end)
				t.expect(page:has("PAID 10X")).toBe(false)
				t.expect(page:has("Pull10")).toBe(true)
				page:click("Details")
				t.expect(string.find(table.concat(page:texts(), "\n"), "Paid Gems")).toBe(nil)
			end
		end)

		t.it("shows how to earn gems when there aren't enough, never the shop", function()
			local page = altar(Economy.PULL_COST - 1)
			page:click("Pull1")
			page:step(0.3)
			t.expect(#asked(page, "Summon.pull")).toBe(0)
			t.expect(page:has("GET GEMS")).toBe(true)
			t.expect((page:module("App/Router").current())).toBe("Summon")
		end)

		t.it("keeps the altar when the server says no", function()
			local page = altar(5000)
			page.server.failWith = "TRY_AGAIN"
			page:click("Pull1")
			page:step(0.3)
			t.expect(page:has("That didn't go through. Please try again.")).toBe(true)
			t.expect(page:has("SKIP")).toBe(false)
		end)

		t.it("says what you got when the answer is lost, and asks only once", function()
			for _, arrived in { true, false } do
				local page = altar(5000)
				local owned: { [string]: boolean } = {}
				for unitId in page.server.state.profile.roster do
					owned[unitId] = true
				end
				local handle = page.server.handle
				page.server.handle = function(self: any, world: any, name: string, args: any): any
					if name == "Summon.pull" and not arrived then
						error("never got there")
					end
					local result = handle(self, world, name, args)
					if name == "Summon.pull" then
						error("the answer got lost")
					end
					return result
				end
				page:click("Pull10")
				page:step(4)
				local words = table.concat(page:texts(), "\n")
				t.expect(string.find(words, "try again")).toBe(nil)
				t.expect(string.find(words, "your summon went through") ~= nil).toBe(arrived)
				t.expect(string.find(words, "Check your gems") ~= nil).toBe(not arrived)
				t.expect(#asked(page, "Summon.pull")).toBe(if arrived then 1 else 0)
				t.expect(page.server.state.profile.wallet.FREE_GEMS)
					.toBe(if arrived then 5000 - Economy.PULL_COST * 10 else 5000)
				clean(t, page)
				if arrived then
					for unitId in page.server.state.profile.roster do
						if not owned[unitId] then
							t.expect(page:has("New! " .. require("../../src/shared/Data/Units").byId[unitId].name))
								.toBe(true)
						end
					end
					page:click("Ok")
				end
				-- The altar works as before.
				page.server.handle = handle
				page:click("Pull1")
				page:step(0.2)
				t.expect(page:has("SKIP")).toBe(true)
			end
		end)

		t.it("says the odds and the rules", function()
			local page = altar(5000)
			page:click("Details")
			page:step(0.4)
			local words = table.concat(page:texts(), "\n")
			t.expect(string.find(words, "%d%%") ~= nil).toBe(true)
			clean(t, page)
		end)

		t.it("trades points for the unit you pick", function()
			local page = altar(0, function(state)
				state.profile.wallet.SUMMON_POINTS = 1000
			end)
			page:click("Exchange")
			page:step(0.4)
			clean(t, page)
			page:click("Trade")
			page:step(2.4)
			local request = asked(page, "Roster.exchange")[1]
			t.expect(request.result.ok).toBe(true)
			t.expect(page.server.state.profile.roster[request.args.unitId] ~= nil).toBe(true)
			t.expect(page:has("NEW UNIT!")).toBe(true)
		end)

		t.it("points also buy an extra copy and supplies, and the window stays for more", function()
			local page = altar(0, function(state)
				state.profile.wallet.SUMMON_POINTS = 100
				state.profile.wallet.GOLD = 0
			end)
			page:click("Exchange")
			page:click("copies")
			page:step(0.4)
			clean(t, page)
			page:click("Trade")
			page:step(0.4)
			local copied = asked(page, "Points.copy")[1]
			t.expect(copied.result.ok).toBe(true)
			local _, copy = next(page.server.state.profile.copies)
			t.expect(copy.unitId).toBe(copied.args.unitId)
			page:click("supplies")
			page:step(0.4)
			clean(t, page)
			page:click("Supply_GOLD.Buy")
			page:step(0.4)
			t.expect(page.server.state.profile.wallet.GOLD).toBe(4000)
			t.expect(page:has("4 of 5 left this week")).toBe(true)
		end)
	end)
end
