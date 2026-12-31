--!strict
-- The Arena screen and its battles on the Battle screen: the real client
-- against the server's real rules (tests/lib/BattleHost).

local BattleHost = require("../lib/BattleHost")
local Data = require("../../src/shared/Data/Arena")
local Page = require("../../tools/ui/preview/Page")

return function(t)
	local function open(edit: ((arena: any, profile: any) -> ())?, params: any?): (Page.Page, BattleHost.Host)
		local page, host = BattleHost.page({
			state = "rich",
			edit = function(state: any)
				state.profile.arena.history = {}
				if edit then
					edit(state.profile.arena, state.profile)
				end
			end,
		})
		assert(page:open("Arena", params), "the Arena didn't open")
		page:step(0.5)
		return page, host
	end

	local function arenaOf(page: Page.Page): any
		return page.server.state.profile.arena
	end

	local function count(page: Page.Page, name: string): number
		local total = 0
		for _, request in page.server.requests do
			total += if request.name == name then 1 else 0
		end
		return total
	end

	local function finish(page: Page.Page, up: string)
		page:click("Speed")
		for _ = 1, 600 do
			page:step(0.5)
			if page:has(up) then
				page:step(3)
				return
			end
		end
		error("the battle never ended")
	end

	local function back(page: Page.Page)
		page:run(function()
			page:module("App/Router").back()
		end)
		page:step(1)
	end

	local function clean(page: Page.Page)
		t.expect(table.concat(page.world.errors, "\n")).toBe("")
		t.expect(table.concat(page:problems(), "\n")).toBe("")
	end

	t.describe("Arena screen", function()
		t.it("is closed while the flag is off", function()
			local page = BattleHost.page({ state = "midgame" })
			t.expect(page:open("Arena")).toBe(false)
		end)

		t.it("finds three rivals by itself, once", function()
			local page = open()
			t.expect(page:has("Rival1") and page:has("Rival2") and page:has("Rival3")).toBe(true)
			t.expect(count(page, "Arena.find")).toBe(1)
			clean(page)
		end)

		t.it("says what went wrong and tries again", function()
			local page = Page.new({
				state = "rich",
				serve = function(server: any)
					local plain = server.handle
					local down = true
					server.handle = function(self: any, world: any, name: string, args: any)
						if name == "Arena.find" and down then
							down = false
							return { ok = false, err = "TRY_AGAIN" }
						end
						return plain(self, world, name, args)
					end
				end,
			})
			page:open("Arena")
			page:step(0.5)
			clean(page)
			page:click("TRY AGAIN")
			page:step(1)
			t.expect(page:has("Rival1")).toBe(true)
		end)

		t.it("every tab is clean on every device", function()
			for _, device in { "desktop", "phone", "tablet" } do
				local page = BattleHost.page({ state = "rich", device = device })
				page:open("Arena")
				for _, tab in { "DEFENCE", "HISTORY", "REWARDS", "RANKING", "RIVALS" } do
					page:click(tab)
					page:step(0.8)
					clean(page)
				end
			end
		end)

		t.it("without tickets nothing starts", function()
			local page, host = open(function(arena)
				arena.tickets = 0
			end)
			page:click("Rival2.Fight")
			page:step(1)
			t.expect(#host.tickets).toBe(0)
			t.expect(page:has("Rival2")).toBe(true)
			clean(page)
		end)

		t.it("a defence can be picked, but not emptied", function()
			local page = open(nil, { tab = "defence" })
			for _ = 1, 3 do
				page:click("Guard1")
				page:step(0.5)
			end
			t.expect(#arenaOf(page).defence).toBe(1)
			page:click("Guard1")
			page:step(0.5)
			t.expect(#arenaOf(page).defence).toBe(1)
			page:click("Follow")
			page:step(0.5)
			t.expect(#arenaOf(page).defence).toBe(0)
			clean(page)
		end)

		t.it("looking at the history clears its red dot", function()
			local page = open(function(arena)
				arena.unseen = 2
			end)
			t.expect(page:module("App/Ready").check("Arena")).toBe(true)
			page:click("HISTORY")
			page:step(0.5)
			t.expect(page:module("App/Ready").check("Arena")).toBe(false)
		end)
	end)

	t.describe("Arena battles", function()
		t.it("a ranked battle is played, paid and shown", function()
			local page, host = open()
			page:click("Rival2.Fight")
			page:step(1)
			t.expect(arenaOf(page).tickets).toBe(2)
			finish(page, "Results")
			t.expect(#host.replays).toBe(1)
			t.expect(host.replays[1].ok).toBe(true)
			local record = arenaOf(page).history[1]
			t.expect(record.won).toBe(host.replays[1].won)
			t.expect(page:has(if record.change > 0 then `+{record.change}` else tostring(record.change))).toBe(true)
			t.expect(page:has("YOU GOT")).toBe(true)
			t.expect(page:has("Again")).toBe(false)
			clean(page)
			page:click("Arena") -- NEXT RIVAL
			page:step(1)
			t.expect(page:has("Rival2")).toBe(true)

			-- And watched again, without asking the server.
			page:click("HISTORY")
			page:step(0.5)
			page:click("Watch")
			page:step(1)
			finish(page, "Curtain")
			t.expect(page:has(if record.won then "You won this one!" else `{record.rival.name} won this one.`))
				.toBe(true)
			t.expect(#host.tickets).toBe(1)
			back(page)
			t.expect(count(page, "Battle.abandon")).toBe(0)
			clean(page)
		end)

		t.it("walking out asks first, and is a loss", function()
			local page = open()
			page:click("Rival1.Fight")
			page:step(3)
			page:click("Pause")
			page:step(0.4)
			t.expect(page:has("Restart")).toBe(false)
			page:click("Leave")
			page:step(0.4)
			t.expect(page:has("LEAVE BATTLE?")).toBe(true)
			page:click("LEAVE")
			page:step(1)
			t.expect(arenaOf(page).battle).toBe(nil)
			t.expect(arenaOf(page).losses).toBe(10)
			clean(page)
		end)

		t.it("a result that got lost is not a loss", function()
			local page, host = open()
			page:click("Rival1.Fight")
			page:step(1)
			host.refuse = { "TIMEOUT", "TIMEOUT", "TIMEOUT" } -- it asks three times by itself
			finish(page, "Results")
			page:step(5)
			t.expect(page:has("Trouble")).toBe(true)
			back(page)
			t.expect(count(page, "Battle.abandon")).toBe(0)
			t.expect(arenaOf(page).battle ~= nil).toBe(true)
			-- The Arena offers to go on with it.
			t.expect(page:has("Continue")).toBe(true)
			clean(page)
			page:click("Continue")
			page:step(1)
			t.expect(arenaOf(page).tickets).toBe(2)
			finish(page, "Results")
			t.expect(arenaOf(page).battle).toBe(nil)
		end)

		t.it("a new tier and the weekly bonus are celebrated", function()
			local page = open(nil, { tab = "rewards" })
			local from = Data.TIERS[4].from
			page:run(function()
				page:module("Screens/Arena/BattleMode").result(page:find("Page"), {}, {
					change = 17,
					rating = from + 5,
					tier = 4,
					tierBefore = 3,
					weekly = true,
				}, 0, 0, 520)
			end)
			page:step(2)
			t.expect(page:has("NEW TIER!") and page:has("+17")).toBe(true)
			t.expect(page:has("1,405  ACE")).toBe(true)
			t.expect(page:has("5 wins this week! Your bonus is below.")).toBe(true)
		end)

		t.it("a friendly fight costs and changes nothing", function()
			local page = open(nil, { tab = "defence" })
			page:click("Try")
			page:step(1)
			finish(page, "Results")
			local arena = arenaOf(page)
			t.expect(arena.tickets).toBe(3)
			t.expect(#arena.history).toBe(0)
			t.expect(page:has("YOU GOT")).toBe(false)
			clean(page)
			back(page)
			t.expect(page:has("Guard1")).toBe(true)
		end)
	end)

	t.describe("Battle screen", function()
		t.it("can be left in the middle and entered again", function()
			local page = BattleHost.page({ state = "midgame" })
			for _ = 1, 2 do
				page:open("Battle", { stageId = "s1-01" })
				page:step(3)
				page:run(function()
					page:module("App/Router").home()
				end)
				page:step(1)
			end
			t.expect(table.concat(page.world.errors, "\n")).toBe("")
		end)
	end)
end
