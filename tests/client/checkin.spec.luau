--!strict
-- The Check-in screen: one tap for today's gift, and the units of days 2 and 7.

local Page = require("../../tools/ui/preview/Page")

local function open(days: number, edit: ((any) -> ())?): any
	local page = Page.new({
		stubs = true,
		edit = function(state)
			local checkIn = state.profile.checkIn
			checkIn.days = days
			checkIn.lastDay = if days > 0 then state.now // 86400 - 5 else 0
			checkIn.claimed = {}
			if edit then
				edit(state)
			end
		end,
	})
	page:open("CheckIn")
	return page
end

return function(t)
	t.describe("Check-in screen", function()
		t.it("gives today's gift in one tap, once", function()
			local page = open(0)
			page:click("ClaimGift")
			t.expect(page.server.state.profile.checkIn.days).toBe(1)
			t.expect(page:has("Entry1")).toBe(true)
			page:click("Ok")
			t.expect(page:has("ClaimGift")).toBe(false)
		end)

		t.it("carries on after missed days and says that is fine", function()
			local page = open(3)
			local all = string.lower(table.concat(page:texts(), "\n"))
			t.expect(string.find(all, "miss") ~= nil).toBe(true)
			page:click("ClaimGift")
			t.expect(page.server.state.profile.checkIn.days).toBe(4)
		end)

		t.it("lets the player pick a unit on day 2, after seeing the gift", function()
			local page = open(1, function(state)
				state.profile.roster.cherry_blossom_medic = nil
			end)
			page:click("ClaimGift")
			page:click("Ok")
			t.expect(table.concat(page:problems(), "\n")).toBe("")
			page:click("Unit_cherry_blossom_medic")
			t.expect(page:find("Gives").Text).toBe("New for you!")
			page:click("Choose")
			local p = page.server.state.profile
			t.expect(p.roster.cherry_blossom_medic ~= nil).toBe(true)
			t.expect(p.checkIn.claimed.day2).toBe(true)
		end)

		t.it("offers the units you have too: another one raises the grade", function()
			local page = open(1)
			page:click("ClaimGift")
			page:click("Ok")
			page:click("Unit_crimson_crow")
			page:step(0.3)
			t.expect(string.find(page:find("Gives").Text, "grade 1") ~= nil).toBe(true)
			page:click("Choose")
			t.expect(page.server.state.profile.roster.crimson_crow.grade).toBe(1)
			t.expect(table.concat(page:problems(), "\n")).toBe("")
		end)

		t.it("keeps the choice for later when the window is closed", function()
			local page = open(1, function(state)
				state.profile.roster.cherry_blossom_medic = nil
			end)
			page:click("ClaimGift")
			page:click("Ok")
			page:click("Close")
			t.expect(page:module("App/Ready").check("CheckIn")).toBe(true)
			page:click("Gift.Pick")
			t.expect(page:has("Choose")).toBe(true)
		end)
	end)
end
