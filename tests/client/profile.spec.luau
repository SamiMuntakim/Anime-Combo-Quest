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
			t.expect(page:has("Battles won")).toBe(true)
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
			page:open("Profile", { tab = "looks" })
			page:click("frame_midnight.Tile")
			t.expect(page:has("PutOn")).toBe(false)
			t.expect(page:has("Source")).toBe(true)
			t.expect(page.server.state.profile.equipped.FRAME).toBe(nil)
		end)

		t.it("shows only looks that can be had in this version", function()
			local page = Page.new({
				state = "midgame",
				stubs = true,
				edit = function(state)
					state.flags.SHOP_EXPANDED = false
				end,
			})
			page:open("Profile", { tab = "looks" })
			page:click("Kind")
			page:click("Kind_VICTORY_POSE")
			t.expect(page:has("pose_raid_party.Tile")).toBe(true) -- raids are live
			t.expect(page:has("pose_vip.Tile")).toBe(false)
			page:click("Kind")
			page:click("Kind_AURA")
			t.expect(page:has("aura_vip.Tile")).toBe(false)
		end)

		t.it("lists what the player owns, and who gave it", function()
			local page = Page.new({
				state = "rich",
				edit = function(state)
					state.passes = { PASS_VIP = true }
					local commerce = state.profile.commerce
					commerce.perks.PASS_SPEED_3X = { purchaseId = "a", at = 0, fromName = "MoonRunner" }
					commerce.xpHelper = { { purchaseId = "b", winsLeft = 8 } }
					commerce.revives = 2
					commerce.vouchers = { EDITION = 1, RECOLOR = 3 }
					commerce.gemDebt = { PAID_GEMS = 450 }
				end,
			})
			page:open("Profile", { tab = "owned" })
			for _, words in
				{
					"VIP pass",
					"A gift from MoonRunner",
					"For your next 8 wins",
					"2 Wave Revives",
					"3x Recolor voucher",
					"The next 450 Paid Gems you get go toward a refund",
				}
			do
				t.expect(page:has(words)).toBe(true)
			end
			t.expect(table.concat(page:problems(), "\n")).toBe("")
			local empty = Page.new({ state = "new" })
			empty:open("Profile", { tab = "owned" })
			t.expect(empty:has("NOTHING HERE YET")).toBe(true)
			t.expect(table.concat(empty:problems(), "\n")).toBe("")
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
