--!strict
-- The Combo Trials screen and its battles: the real client against the server's
-- real rules and replays (tests/lib/BattleHost).

local BattleHost = require("../lib/BattleHost")
local Data = require("../../src/shared/Data/Trials")
local Page = require("../../tools/ui/preview/Page")

return function(t)
	local function open(trial: string?, state: string?, device: string?, edit: ((p: any) -> ())?): Page.Page
		local page = BattleHost.page({ state = state or "midgame", device = device } :: any)
		if edit then
			edit(page.server.state.profile)
		end
		page:step(1)
		assert(page:open("Trials", { trial = trial }), "the Trials screen didn't open")
		page:step(0.6)
		return page
	end

	local function clean(page: Page.Page)
		t.expect(table.concat(page.world.errors, "\n")).toBe("")
		t.expect(table.concat(page:problems(), "\n")).toBe("")
	end

	-- `fast` taps Speed on the way; it stays on for the battles after it.
	local function finish(page: Page.Page, fast: boolean?)
		local tapped = not fast
		for _ = 1, 600 do
			if page:has("Results") then
				page:step(3)
				return
			end
			if not tapped and page:has("Speed") then
				page:click("Speed")
				tapped = true
			end
			page:step(0.5)
		end
		error("the battle never ended")
	end

	local function asked(page: Page.Page, name: string): number
		local n = 0
		for _, request in page.server.requests do
			n += if request.name == name then 1 else 0
		end
		return n
	end

	t.describe("Combo Trials screen", function()
		t.it("shows every trial cleanly on a phone, and each set on the others", function()
			for _, device in { "desktop", "phone", "tablet" } do
				local page = open(nil, "rich", device)
				for _, id in Data.order do
					local trial = Data.byId[id]
					if device ~= "phone" and trial.index ~= trial.set then
						continue
					end
					page:click("Set" .. trial.set)
					page:click("Trial_" .. id)
					page:step(0.2)
					t.expect(page:has(string.upper(trial.name))).toBe(true)
					page:click("ShowHint")
					page:click("ShowHint")
					page:step(0.1)
					t.expect(page:has(Data.byId[id].hints[2])).toBe(true)
					clean(page)
				end
			end
		end)

		t.it("explains a borrowed hero, enemies and a locked set", function()
			local page = open("t1-02")
			page:click("About2")
			page:step(0.6)
			t.expect(page:has("BORROWED") and page:has("Part_PASSIVE")).toBe(true)
			clean(page)
			page:run(page:module("App/Router").back)
			page:step(0.6)
			page:click("Enemy1")
			page:step(0.4)
			clean(page)
			page:click("Tip.Catcher")
			page:step(0.3)
			page:click("Set5")
			page:step(0.4)
			t.expect(page:has("Beat Stage 6-6 to open this set.")).toBe(true)
		end)

		t.it("stays shut while it is locked or switched off", function()
			local page = BattleHost.page({ state = "new" })
			t.expect(page:open("Trials")).toBe(false)
			page = BattleHost.page({ state = "midgame" })
			page:step(1)
			t.expect(page:module("Screens").canOpen("Trials")).toBe(true)
			page.server.state.flags.COMBO_TRIALS = false
			page:run(function()
				page:module("App/Store").session.flags.COMBO_TRIALS = false
			end)
			t.expect(page:open("Trials")).toBe(false)
		end)

		t.it("is two taps away from the Stages screen", function()
			local page = BattleHost.page({ state = "midgame" })
			page:step(1)
			page:open("Stages")
			page:step(0.6)
			page:click("TabRow.Modes")
			page:step(0.6)
			page:click("TRIALS")
			page:step(0.8)
			t.expect(page:has("COMBO TRIALS")).toBe(true)
			clean(page)
		end)
	end)

	t.describe("Combo Trials battle", function()
		t.it("the order: a miss, another order right on the result, solved, on to the next", function()
			local page = open("t1-01")
			local gold = page.server.state.profile.wallet.GOLD
			page:click("Start")
			page:step(1)
			t.expect(page:has("TrialGoal")).toBe(true)
			t.expect(page:has("Hud.Auto")).toBe(false) -- nothing to pick
			finish(page, true)
			t.expect(page:has("SO CLOSE!")).toBe(true)
			clean(page)
			page:click("Hint")
			t.expect(page:has(Data.byId["t1-01"].hints[1])).toBe(true)
			page:click("Place1")
			page:step(0.1)
			page:click("Place2")
			page:step(0.1)
			page:click("Retry")
			finish(page)
			t.expect(page:has("SOLVED!")).toBe(true)
			t.expect(page.server.state.profile.wallet.GOLD).toBe(gold + 200)
			clean(page)
			page:click("Next")
			page:step(1)
			t.expect(page:has(string.upper(Data.byId["t1-02"].name)) and page:has("Start")).toBe(true)
			t.expect(page:has("Trial_t1-01.Solved")).toBe(true)
			clean(page)
		end)

		t.it("the moves: the player is asked, and the end comes as soon as it is decided", function()
			local page = open("t1-02")
			page:click("Start")
			page:step(3)
			t.expect(page:has("TrialGoal")).toBe(true)
			local before = asked(page, "Battle.finish")
			page:step(5)
			t.expect(page:has("Results")).toBe(false) -- it waits for a move, Auto is off
			t.expect(asked(page, "Battle.finish")).toBe(before)
			page:click("Auto")
			finish(page, true)
			t.expect(page:has("SOLVED!")).toBe(true)
			clean(page)
		end)

		t.it("can start over, and leaving costs nothing", function()
			local page = open("t1-02")
			page:click("Start")
			page:step(3)
			page:click("Pause")
			page:step(0.4)
			clean(page)
			page:click("Restart")
			page:step(3)
			t.expect(asked(page, "Battle.begin")).toBe(2)
			page:click("Pause")
			page:step(0.4)
			page:click("Leave")
			page:step(1)
			t.expect(page:has("COMBO TRIALS")).toBe(true)
			clean(page)
		end)

		t.it("ends in style on a phone, also with the last trial of all", function()
			local page = open("t5-01", "rich", "phone", function(p)
				for _, id in Data.order do
					p.trials.solved[id] = id ~= "t5-01" or nil
				end
			end)
			page:click("Start")
			finish(page, true)
			clean(page)
			page:click("Place1")
			page:click("Place3")
			page:click("Place2")
			page:click("Place3")
			page:click("Retry") -- 3124
			finish(page)
			t.expect(page:has("SOLVED!")).toBe(true)
			t.expect(page:has("Next")).toBe(false)
			clean(page)
			t.expect(page.server.state.profile.cosmetics.title_puzzle_master ~= nil).toBe(true)
		end)
	end)
end
