--!strict
-- The app shell on a simulated client: requests, the profile mirror, moving
-- between screens, and the first-session guide.

local Page = require("../../tools/ui/preview/Page")

return function(t)
	t.describe("App", function()
		t.it("answers TIMEOUT when the server stays silent, and only once", function()
			local page = Page.new()
			page.server.handle = function()
				return coroutine.yield()
			end :: any
			local results = {}
			page:run(function()
				table.insert(results, page:module("App/Net").request("CheckIn.claim"))
			end)
			page:step(11)
			t.expect(#results).toBe(0)
			page:step(2)
			t.expect(#results).toBe(1)
			t.expect(results[1].err).toBe("TIMEOUT")
		end)

		t.it("answers TIMEOUT when the call itself fails", function()
			local page = Page.new()
			page.server.handle = function()
				error("connection lost")
			end :: any
			local result: any = nil
			page:run(function()
				result = page:module("App/Net").request("CheckIn.claim")
			end)
			page:step(0.5)
			t.expect(result.err).toBe("TIMEOUT")
		end)

		t.it("tells listeners about changed sections only, once per message", function()
			local page = Page.new()
			local Store = page:module("App/Store")
			local wallet, both, roster = 0, 0, 0
			local stop = Store.on({ "wallet" }, function()
				wallet += 1
			end)
			Store.on({ "wallet", "checkIn" }, function()
				both += 1
			end)
			Store.on({ "roster" }, function()
				roster += 1
			end)
			local oldRoster = Store.profile.roster
			page:run(function()
				Store.apply({ sections = { wallet = { GOLD = 77 }, checkIn = Store.profile.checkIn } })
			end)
			t.expect(Store.profile.wallet.GOLD).toBe(77)
			t.expect(Store.profile.roster == oldRoster).toBe(true)
			t.expect(wallet).toBe(1)
			t.expect(both).toBe(1)
			t.expect(roster).toBe(0)
			stop()
			page:run(function()
				Store.apply({ sections = { wallet = { GOLD = 78 } } })
			end)
			t.expect(wallet).toBe(1)
			t.expect(both).toBe(2)
		end)

		t.it("updates the hub when the server pays out", function()
			local page = Page.new({
				edit = function(state)
					state.profile.wallet.GOLD = 1111
				end,
			})
			t.expect(page:has("1,111")).toBe(true)
			page:run(function()
				local Store = page:module("App/Store")
				local wallet = table.clone(Store.profile.wallet)
				wallet.GOLD = 2222
				Store.apply({ sections = { wallet = wallet } })
			end)
			page:step(1)
			t.expect(page:has("2,222")).toBe(true)
		end)

		t.it("never hands the client dice or ids", function()
			local page = Page.new()
			local ctx = page:module("App/Store").ctx()
			t.expect(pcall(ctx.roll, 1)).toBe(false)
			t.expect(pcall(ctx.newId)).toBe(false)
		end)

		t.it("goes forward and back, keeping what each screen was opened with", function()
			local page = Page.new({ stubs = true })
			local Router = page:module("App/Router")
			t.expect((Router.current())).toBe("Home")
			t.expect(page:open("Settings", { tab = "sound" })).toBe(true)
			t.expect(page:open("Inbox")).toBe(true)
			page:run(Router.back)
			local id, params = Router.current()
			t.expect(id).toBe("Settings")
			t.expect(params.tab).toBe("sound")
			page:step(0.6)
			page:click("Left.Back")
			t.expect((Router.current())).toBe("Home")
			page:run(Router.back)
			t.expect((Router.current())).toBe("Home")
		end)

		t.it("skips a replaced screen on the way back", function()
			local page = Page.new({ stubs = true })
			local Router = page:module("App/Router")
			page:open("Settings")
			page:open("Battle")
			page:run(function()
				Router.replace("Inbox")
			end)
			page:run(Router.back)
			t.expect((Router.current())).toBe("Settings")
		end)

		t.it("closes the top window before leaving a screen", function()
			local page = Page.new({ stubs = true })
			local Router = page:module("App/Router")
			page:open("Settings")
			page:run(function()
				Router.modal("Inbox")
			end)
			page:step(0.5)
			t.expect(page:module("UI/Overlay").top() ~= nil).toBe(true)
			page:run(Router.back)
			page:step(0.5)
			t.expect((Router.current())).toBe("Settings")
			t.expect(page:module("UI/Overlay").top()).toBe(nil)
		end)

		t.it("won't open a screen that is missing, locked or switched off", function()
			local page = Page.new({ state = "new", stubs = true })
			t.expect(page:open("Nowhere")).toBe(false)
			t.expect(page:open("Quests")).toBe(false) -- opens after Stage 1-1
			t.expect(page:has("Small.Quests")).toBe(true)
			local off = Page.new({
				stubs = true,
				edit = function(state)
					state.flags.SHOP_CORE = false
				end,
			})
			t.expect(off:open("Shop")).toBe(false)
			t.expect(off:has("Main.Shop")).toBe(false)
			t.expect(off:has("Main.Heroes")).toBe(true)
			t.expect(off:has("Main.Team")).toBe(false)
			t.expect(off:has("Main.Units")).toBe(false)
		end)

		t.it("shares one Heroes history entry and remembers the last tab", function()
			local page = Page.new({ state = "midgame" })
			local router = page:module("App/Router")
			page:click("Main.Heroes")
			page:step(0.5)
			t.expect(router.current()).toBe("Team")
			t.expect(page:has("BuildChain")).toBe(true)
			page:click("HeroTabs.Units")
			page:step(0.4)
			t.expect(router.current()).toBe("Units")
			t.expect(page:has("LevelUp")).toBe(true)
			page:click("Tabs.kit")
			page:click("HeroTabs.Team")
			page:click("HeroTabs.Units")
			page:step(0.4)
			t.expect(page:has("Part_CHASE")).toBe(true)
			page:click("Left.Back")
			page:step(0.5)
			t.expect(router.current()).toBe("Home")
			page:click("Main.Heroes")
			page:step(0.5)
			t.expect(router.current()).toBe("Units")
			t.expect(table.concat(page:problems(), "\n")).toBe("")
		end)

		t.it("opens the guided Units tab from Heroes before the first level up", function()
			local page = Page.new({
				state = "new",
				edit = function(state)
					state.profile.story.stars["s1-01"] = 1
					state.profile.ftue.step = "LEVEL_UP"
					state.profile.wallet.UNIT_XP, state.profile.wallet.GOLD = 500, 500
				end,
			})
			page:click("Main.Heroes")
			page:step(0.5)
			t.expect(page:has("Guide.Ring")).toBe(true)
			t.expect(page:has("LevelUp")).toBe(true)
		end)

		t.it("points a new player at Summon until they skip", function()
			local page = Page.new({ state = "new", stubs = true })
			page:step(0.5)
			t.expect(page:has("Guide.Ring")).toBe(true)
			page:click("SkipGuide")
			page:click("Body.No")
			page:step(0.5)
			t.expect(page.server.state.profile.ftue.skipped).toBe(false)
			t.expect(page:has("Guide.Ring")).toBe(true)
			page:click("SkipGuide")
			page:click("Body.Yes")
			page:step(0.5)
			t.expect(page.server.state.profile.ftue.skipped).toBe(true)
			t.expect(page:has("Guide.Ring")).toBe(false)
		end)

		t.it("shows where to earn a currency when + is tapped", function()
			local page = Page.new()
			page:click("Plus")
			t.expect((page:module("App/Router").current())).toBe("Home")
			t.expect(table.concat(page:problems(), "\n")).toBe("")
			local found = false
			for _, line in page:texts() do
				found = found or string.find(line, "quests") ~= nil
			end
			t.expect(found).toBe(true)
		end)

		t.it("starts someone who hasn't fought yet in the prologue", function()
			local page = Page.new({
				state = "new",
				stubs = true,
				edit = function(state)
					state.profile.ftue.step = "PROLOGUE"
				end,
			})
			local id, params = page:module("App/Router").current()
			t.expect(id).toBe("Battle")
			t.expect(params.stageId).toBe("prologue")
		end)
	end)
end
