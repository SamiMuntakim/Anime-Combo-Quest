--!strict
-- The Margins on screen: a whole run with the real client, rules and replays, and every
-- page of it on the devices we care about.

local BattleHost = require("../lib/BattleHost")
local Data = require("../../src/shared/Data/Margins")
local Ftue = require("../../src/shared/Meta/Domains/Ftue")
local Page = require("../../tools/ui/preview/Page")

local OPENS = Ftue.opensAt("MARGINS") :: string

return function(t)
	local function start(device: string?, edit: ((p: any) -> ())?): Page.Page
		local page = BattleHost.page({
			state = "at-5-5",
			device = device,
			edit = function(state: any)
				local p = state.profile
				p.settings.autoBattle = true
				p.margins.run, p.margins.last = nil, nil
				if edit then
					edit(p)
				end
			end,
		} :: any)
		page:step(1)
		assert(page:open("Margins"), "The Margins didn't open")
		page:step(0.6)
		return page
	end

	local function clean(page: Page.Page, at: string)
		local found = table.concat(page:problems(), "\n") .. table.concat(page.world.errors, "\n")
		assert(found == "", `{at}: {found}`)
	end

	-- Puts the run where the test wants it and lets the client know.
	local function set(page: Page.Page, change: (run: any, margins: any) -> ())
		local margins = page.server.state.profile.margins
		change(margins.run, margins)
		page.world:sync(page.server:fullSync(page.world:now()))
		page:step(0.5)
	end

	local function begun(device: string?): Page.Page
		local page = start(device)
		page:click("Start")
		page:step(0.5)
		return page
	end

	local function fight(page: Page.Page)
		for _ = 1, 400 do
			page:step(0.5)
			if page:has("Results") then
				page:step(2)
				return
			end
		end
		error("the battle never ended")
	end

	t.describe("The Margins on screen", function()
		t.it("is played from the first boon to the end, and a new run can begin", function()
			local page = begun()
			local steps = 0
			while page:module("App/Store").profile.margins.run do
				steps += 1
				assert(steps < 60, "a run without an end")
				local run = page:module("App/Store").profile.margins.run
				clean(page, `{run.step} on step {run.row}`)
				if run.step == "PICK" then
					page:click("Take1")
				elseif run.step == "MAP" or run.step == "FIGHT" then
					page:click("Go")
					page:step(1)
					if page:module("App/Router").current() == "Battle" then
						if not page:module("Screens/Battle/Rig").skip then
							page:step(2)
							page:click("Speed")
							page:click("Skip")
						end
						fight(page)
						clean(page, "the result")
						page:click(if page:has("Results.Retry") then "Map" else "GoOn")
					end
				elseif run.step == "EVENT" then
					page:click("Option" .. #Data.events.byId[run.event].options)
				elseif run.step == "RESULT" then
					page:click("GoOn")
				else
					page:click("Heal")
				end
				page:step(1)
			end
			t.expect(page:has("NewRun")).toBe(true)
			clean(page, "the ending")
			page:click("NewRun")
			page:step(0.5)
			t.expect(page:has("Start")).toBe(true)
		end)

		t.it("fits on phones, tablets and desktops, whatever is on the page", function()
			for _, device in { "phone", "tablet", "desktop" } do
				local page = start(device, function(p)
					p.margins.heat, p.margins.pages = #Data.HEATS, 12
					for _, id in Data.bosses.order do
						p.margins.bosses[id] = 2
					end
				end)
				clean(page, `{device} start`)
				page:click("Start")
				page:step(0.5)
				-- All the boons, three at a time.
				local all = table.clone(Data.boons.good)
				for i = 1, #all, 3 do
					set(page, function(run)
						run.step, run.offer = "PICK", { all[i], all[i + 1], all[i + 2] }
						run.boons = { { id = "encore", level = 2 }, { id = "sticker_album", level = 1 } }
					end)
					clean(page, `{device}, boons from {all[i]}`)
				end
				for _, id in Data.events.order do
					set(page, function(run)
						run.offer, run.step, run.event = nil, "EVENT", id
					end)
					clean(page, `{device}, {id}`)
					for _, option in Data.events.byId[id].options do
						for _, result in option.results do
							set(page, function(run)
								run.step = "RESULT"
								run.result = {
									text = result.text,
									boons = { { id = "stain_squeaky", level = 1 }, { id = "loose_thread", level = 2 } },
									lost = { "encore" },
									pages = 1,
								}
							end)
							clean(page, `{device}, {id}: {result.text}`)
						end
					end
				end
				for _, id in Data.bosses.order do
					set(page, function(run)
						run.result, run.event, run.step = nil, nil, "MAP"
						run.row, run.at, run.boss = #run.map - 1, 2, id
					end)
					clean(page, `{device}, {id}`)
				end
				set(page, function(run)
					run.step = "REST"
					run.boons = {}
					for _, boon in all do
						table.insert(run.boons, { id = boon, level = 1 })
					end
				end)
				clean(page, `{device} rest`)
				page:click("Boons")
				page:step(0.5)
				clean(page, `{device} boon list`)
				page:module("App/Router").back()
				set(page, function(run, margins)
					margins.run = nil
					margins.last = {
						won = true,
						heat = 9,
						boss = "double_spread",
						row = 10,
						fights = 8,
						pages = 12,
						team = run.team,
						boons = run.boons,
						opened = 10,
						milestones = { "first", "heat5" },
					}
				end)
				clean(page, `{device} ending`)
			end
		end)

		t.it("asks before a run is thrown away, by hand or by leaving a fight", function()
			local page = begun()
			page:click("Skip")
			page:step(0.5)
			page:click("Quit")
			page:step(0.5)
			t.expect(page:has("END THIS RUN?")).toBe(true)
			page:click("KEEP GOING")
			page:step(0.5)
			page:click("Go")
			page:step(3)
			t.expect(page:module("App/Router").current()).toBe("Battle")
			page:click("Pause")
			page:step(0.5)
			page:click("Leave")
			page:step(0.5)
			t.expect(page:has("Leaving counts as losing this fight, and that ends the run.")).toBe(true)
			clean(page, "leaving")
		end)

		t.it("is on the MODES page, once the story is that far", function()
			local page = start()
			page:open("Modes")
			page:step(0.5)
			t.expect(page:has("MARGINS")).toBe(true)
			clean(page, "MODES")
			local early = BattleHost.page({
				state = "at-2-10",
				edit = function(state: any)
					state.profile.story.stars[OPENS] = nil
				end,
			} :: any)
			early:step(0.5)
			t.expect(early:open("Margins")).toBe(false)
		end)
	end)
end
