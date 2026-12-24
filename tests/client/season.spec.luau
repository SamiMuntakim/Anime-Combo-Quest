--!strict
-- The Season screen: collecting tiers, and what the premium track says.

local Page = require("../../tools/ui/preview/Page")

return function(t)
	t.describe("Season screen", function()
		t.it("collects one tier, then all the rest", function()
			local page = Page.new({
				state = "everything",
				stubs = true,
				edit = function(state)
					state.profile.cosmetics = {}
					state.profile.equipped = {}
				end,
			})
			page:open("Season")
			local p = page.server.state.profile
			page:click("Free3")
			t.expect(p.season.free["3"]).toBe(true)
			page:click("Ok")
			page:click("ClaimAll")
			page:click("Ok")
			t.expect(page:has("ClaimAll")).toBe(false)
			t.expect(page:module("App/Ready").check("Season")).toBe(false)
			t.expect(table.concat(page:problems(), "\n")).toBe("")
		end)

		t.it("shows all of the premium track and leads to its shop page", function()
			local page = Page.new({ state = "everything", stubs = true })
			page:open("Season")
			page:click("SeePremium")
			t.expect(table.concat(page:problems(), "\n")).toBe("")
			local asked: any = nil
			page:module("App/Router").changed:connect(function(id, params)
				asked = { id = id, placement = params.placement }
			end)
			page:click("ToShop")
			t.expect(asked.id).toBe("Shop")
			t.expect(asked.placement).toBe("season")
		end)

		t.it("a lock leaves the first letters of a title alone", function()
			for _, device in { "desktop", "phone" } do
				local page = Page.new({ state = "everything", stubs = true, device = device })
				page:open("Season")
				local titles = 0
				for _, tile in page:find("Track"):GetChildren() do
					local lock, plate = tile:FindFirstChild("Locked"), tile:FindFirstChild("Nameplate")
					if lock and plate then
						titles += 1
						t.expect(lock.AbsolutePosition.Y + lock.AbsoluteSize.Y <= plate.AbsolutePosition.Y + 1)
							.toBe(true)
						local words = tile:FindFirstChild("Text")
						t.expect(plate.AbsolutePosition.Y + plate.AbsoluteSize.Y <= words.AbsolutePosition.Y + 1)
							.toBe(true)
					end
				end
				t.expect(titles > 0).toBe(true)
				t.expect(table.concat(page:problems(), "\n")).toBe("")
			end
		end)

		t.it("never puts pressure on the player", function()
			local page = Page.new({ state = "everything", stubs = true })
			page:open("Season")
			page:click("SeePremium")
			local all = string.lower(table.concat(page:texts(), "\n"))
			for _, word in { "last chance", "hurry", "miss out", "only today", "don't lose" } do
				t.expect(string.find(all, word, 1, true)).toBe(nil)
			end
		end)

		t.it("can't be opened while the feature is off", function()
			local page = Page.new({
				state = "everything",
				stubs = true,
				edit = function(state)
					state.flags.SEASON_PASS = false
				end,
			})
			t.expect(page:open("Season")).toBe(false)
		end)
	end)
end
