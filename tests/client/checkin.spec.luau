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

		t.it("is one tap from the hub, where the guide points at it until it is taken", function()
			local page = Page.new({ state = "at-1-1" })
			page:step(0.6)
			local go, ring = page:find("Objective.Go"), page:find("Guide.Ring")
			t.expect(page:find("Go.Face.Text").Text).toBe("Open today's free gift!")
			t.expect((ring.AbsolutePosition - go.AbsolutePosition).Magnitude < 4).toBe(true)
			page:click("Objective.Go")
			page:step(0.6)
			t.expect((page:module("App/Router").current())).toBe("CheckIn")
			page:click("ClaimGift")
			page:step(1)
			page:run(page:module("App/Router").home)
			page:step(0.6)
			t.expect(string.find(page:find("Go.Face.Text").Text, "gift")).toBe(nil)
			ring = page:find("Guide.Ring")
			t.expect(ring.AbsolutePosition.Y > 150).toBe(true) -- back at the guide's own button
			t.expect(table.concat(page:problems(), "\n")).toBe("")
		end)

		t.it("opens by itself on the hub, once a day, but not on the very first day", function()
			for days, opens in { [0] = false, [3] = true } do
				local page = Page.new({
					state = "at-1-5",
					edit = function(state)
						state.profile.checkIn.days = days
						state.profile.checkIn.lastDay = if days > 0 then state.now // 86400 - 1 else -1
					end,
				})
				local Router = page:module("App/Router")
				page:run(page:module("App/DailyGift").start)
				page:run(Router.home)
				page:step(0.6)
				t.expect(Router.current()).toBe(if opens then "CheckIn" else "Home")
				page:run(Router.home) -- not taken: it doesn't push
				page:step(0.6)
				t.expect(Router.current()).toBe("Home")
				t.expect(page.world.errors).toEqual({})
			end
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
				state.profile.roster.tidebreaker = nil
			end)
			page:click("ClaimGift")
			page:click("Ok")
			t.expect(table.concat(page:problems(), "\n")).toBe("")
			page:click("Unit_tidebreaker")
			t.expect(page:find("Gives").Text).toBe("New for you!")
			page:click("Choose")
			local p = page.server.state.profile
			t.expect(p.roster.tidebreaker ~= nil).toBe(true)
			t.expect(p.checkIn.claimed.day2).toBe(true)
		end)

		t.it("offers the units you have too: another one is an extra copy", function()
			local page = open(1)
			page:click("ClaimGift")
			page:click("Ok")
			page:click("Unit_crimson_crow")
			page:step(0.3)
			t.expect(string.find(page:find("Gives").Text, "extra copy") ~= nil).toBe(true)
			page:click("Choose")
			local _, copy = next(page.server.state.profile.copies)
			t.expect(copy.unitId).toBe("crimson_crow")
			t.expect(table.concat(page:problems(), "\n")).toBe("")
		end)

		t.it("keeps the choice for later when the window is closed", function()
			local page = open(1, function(state)
				state.profile.roster.tidebreaker = nil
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
