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
			local page = open("everything")
			t.expect(page:has("Allow gifts")).toBe(true)
			-- Saved as "refuse", shown the other way round.
			t.expect(page.server.state.profile.settings.refuseGifts).toBe(false)
			t.expect(page:has("refuseGifts.Switch")).toBe(true)
			page:click("refuseGifts.Switch")
			t.expect(page.server.state.profile.settings.refuseGifts).toBe(true)
			page:click("refuseGifts.Switch")
			t.expect(page.server.state.profile.settings.refuseGifts).toBe(false)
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

		t.it("sets the battle speed, 3X only with its pass", function()
			for _, owned in { false, true } do
				local page = Page.new({
					edit = function(state: any)
						state.passes.PASS_SPEED_3X = owned
						state.profile.settings.battleSpeed = "3"
					end,
				})
				page:open("Settings")
				t.expect(page:has("Speeds.3")).toBe(owned)
				page:click("Speeds.1")
				t.expect(page.server.state.profile.settings.battleSpeed).toBe("1")
				t.expect(table.concat(page:problems(), "\n")).toBe("")
			end
		end)

		t.it("explains fights, and brings back tips that were skipped", function()
			local page = Page.new({
				state = "new",
				edit = function(state: any)
					state.profile.ftue.step, state.profile.ftue.skipped = "DONE", true
				end,
			})
			page:open("Settings")
			page:click("HowFights")
			page:step(0.5)
			t.expect(page:has("HOW FIGHTS WORK")).toBe(true)
			page:run(page:module("App/Router").back)
			page:step(0.5)
			page:click("ShowTips")
			page:step(0.5)
			t.expect(page.server.state.profile.ftue.skipped).toBe(false)
			t.expect(page:has("ShowTips")).toBe(false)
			t.expect(page:module("App/Guide").step() ~= nil).toBe(true)
			t.expect(table.concat(page:problems(), "\n")).toBe("")
		end)
	end)
end
