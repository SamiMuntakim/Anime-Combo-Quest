--!strict
-- The Profile screen: opened from the hub, looks on and off, and the way to
-- the ones that are missing.

local Page = require("../../tools/ui/preview/Page")

return function(t)
	t.describe("Profile screen", function()
		t.it("opens from the player plate on the hub", function()
			local page = Page.new({ stubs = true })
			page:click("OpenProfile")
			t.expect(page:has("Screens.Profile")).toBe(true)
			t.expect(table.concat(page:problems(), "\n")).toBe("")
		end)

		t.it("puts a look on and takes it off", function()
			local page = Page.new({ state = "everything", stubs = true })
			page:open("Profile", { picked = "frame_midnight" })
			page:click("frame_midnight.Tile")
			page:click("PutOn")
			t.expect(page.server.state.profile.equipped.FRAME).toBe("frame_midnight")
			page:click("TakeOff")
			t.expect(page.server.state.profile.equipped.FRAME).toBe(nil)
			t.expect(page:has("PutOn")).toBe(true)
		end)

		t.it("lets the player try on a look they don't have, and leads to it", function()
			local page = Page.new({ state = "new", stubs = true })
			page:open("Profile")
			page:click("frame_midnight.Tile")
			t.expect(page:has("PutOn")).toBe(false)
			t.expect(page:has("Source")).toBe(true)
			t.expect(page.server.state.profile.equipped.FRAME).toBe(nil)
		end)

		t.it("shows only looks that can be had in this version", function()
			local page = Page.new({ state = "midgame", stubs = true })
			page:open("Profile")
			t.expect(page:has("Kind_VICTORY_POSE")).toBe(false)
			page:click("Kind_AURA")
			t.expect(page:has("aura_vip.Tile")).toBe(false)
		end)

		t.it("counts what the player has done", function()
			local page = Page.new({
				stubs = true,
				edit = function(state)
					state.profile.counters.life.values.BATTLES_WON = 321
				end,
			})
			page:open("Profile", { tab = "stats" })
			t.expect(page:has("321")).toBe(true)
			t.expect(table.concat(page:problems(), "\n")).toBe("")
		end)
	end)
end
