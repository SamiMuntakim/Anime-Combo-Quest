--!strict
-- The Settings screen: works at once, saved on release, put back on errors.

local Page = require("../../tools/ui/preview/Page")

local function open(state: string, gifts: boolean?): any
	local page = Page.new({
		state = state,
		stubs = true,
		edit = function(it)
			if gifts ~= nil then
				it.flags.GIFTS = gifts
			end
		end,
	})
	page:open("Settings")
	return page
end

return function(t)
	t.describe("Settings screen", function()
		t.it("saves a slider once, when it is let go", function()
			local page = open("midgame")
			local before = #page.server.requests
			page:click("sfx.Slider")
			local settings = page.server.state.profile.settings
			t.expect(math.abs(settings.sfx - 0.5) < 0.1).toBe(true)
			t.expect(page:module("UI").Sound.sfx().group.Volume).toBe(settings.sfx)
			t.expect(#page.server.requests - before).toBe(1)
		end)

		t.it("turns motion off at once", function()
			local page = open("midgame")
			page:click("reducedMotion.Switch")
			t.expect(page:module("UI").Motion.reduced).toBe(true)
			t.expect(page.server.state.profile.settings.reducedMotion).toBe(true)
			t.expect(table.concat(page:problems(), "\n")).toBe("")
		end)

		t.it("has no control for something that does nothing yet", function()
			local page = open("everything")
			t.expect(page:has("music")).toBe(false)
			t.expect(page:has("Quality")).toBe(false)
		end)

		t.it("puts a switch back when saving fails", function()
			local page = open("midgame")
			page.server.failWith = "TIMEOUT"
			page:click("reducedMotion.Switch")
			t.expect(page:module("UI").Motion.reduced).toBe(false)
			t.expect(page:has("Toast")).toBe(true)
		end)

		t.it("asks about gifts only when there are gifts", function()
			t.expect(open("midgame", false):has("refuseGifts")).toBe(false)
			t.expect(open("everything"):has("refuseGifts")).toBe(true)
		end)

		t.it("offers quick summons only with the pass", function()
			for _, owned in { true, false } do
				local page = Page.new({
					edit = function(state: any)
						state.passes.PASS_SKIP_SUMMON = owned
					end,
				})
				page:open("Settings")
				t.expect(page:has("Quick summons")).toBe(owned)
			end
		end)

		t.it("leads to the codes", function()
			local page = open("midgame")
			page:click("Settings.Codes")
			t.expect(page:has("Desk")).toBe(true)
		end)
	end)
end
