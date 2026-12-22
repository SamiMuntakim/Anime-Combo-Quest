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
			page:step(1.4)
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
			page:step(1.4)
			page:click("SeeUnit")
			local id, params = page:module("App/Router").current()
			t.expect(id).toBe("Units")
			t.expect(params.unitId).toBe(asked(page, "Summon.pull")[1].result.data.pulls[1].unitId)
		end)

		t.it("summons ten in about three seconds and shows them all", function()
			local page = altar(5000)
			page:click("Pull10")
			page:step(3)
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

			local quick = altar(5000, function(state)
				state.profile.settings.skipSummonReveal = true
			end)
			quick:click("Pull1")
			quick:step(0.1)
			t.expect(quick:has("Done")).toBe(true)
			t.expect(quick:has("SKIP")).toBe(false)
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

		t.it("says the odds and the rules", function()
			local page = altar(5000)
			page:click("Details")
			page:step(0.4)
			local words = table.concat(page:texts(), "\n")
			t.expect(string.find(words, "%d%%") ~= nil).toBe(true)
			clean(t, page)
		end)

		t.it("trades shards for the unit you pick", function()
			local page = altar(0, function(state)
				state.profile.wallet.AWAKEN_MAT = 1000
			end)
			page:click("Exchange")
			page:step(0.4)
			clean(t, page)
			page:click("Trade")
			page:step(1.6)
			local request = asked(page, "Roster.exchange")[1]
			t.expect(request.result.ok).toBe(true)
			t.expect(page.server.state.profile.roster[request.args.unitId] ~= nil).toBe(true)
			t.expect(page:has("NEW UNIT!")).toBe(true)
		end)
	end)
end
