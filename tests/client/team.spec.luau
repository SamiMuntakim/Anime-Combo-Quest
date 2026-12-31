--!strict
-- The Team Builder: swapping, the live chain, BUILD A CHAIN, presets, and
-- never showing a team that wasn't saved.

local BattleHost = require("../lib/BattleHost")
local Page = require("../../tools/ui/preview/Page")
local Snapshot = require("../../src/shared/Content/Snapshot")
local TeamChain = require("../../src/shared/Meta/TeamChain")

return function(t)
	local function open(options: any): Page.Page
		local page = Page.new(options)
		assert(page:open("Team"), "Team didn't open")
		return page
	end
	local function saved(page: Page.Page, index: number?): { string }
		return page.server.state.profile.teams.presets[index or 1].slots
	end

	t.describe("Team", function()
		t.it("swaps with place then unit, unit then place, and place then place", function()
			-- Only a few units, so that all of them are on screen however many the game has.
			local page = open({
				state = "rich",
				edit = function(state)
					local p = state.profile
					local keep = { limitless_frost = p.roster.limitless_frost }
					for _, unitId in p.teams.presets[1].slots do
						keep[unitId] = p.roster[unitId]
					end
					p.roster = keep
				end,
			})
			local a, b, c, d = table.unpack(saved(page))
			page:click("Place1")
			page:click("Unit_limitless_frost")
			page:step(0.3)
			t.expect(saved(page)).toEqual({ "limitless_frost", b, c, d })
			page:click("Unit_" .. a)
			page:click("Place2")
			page:step(0.3)
			t.expect(saved(page)).toEqual({ "limitless_frost", a, c, d })
			page:click("Place3")
			page:click("Place4")
			page:step(0.3)
			t.expect(saved(page)).toEqual({ "limitless_frost", a, d, c })
			-- Moving a unit that is already in the team swaps the two.
			page:click("Place1")
			page:click("Unit_" .. d)
			page:step(0.3)
			t.expect(saved(page)).toEqual({ d, a, "limitless_frost", c })
			t.expect(table.concat(page:problems(), "\n")).toBe("")
		end)

		t.it("taking a unit out leaves a gap that one tap fills", function()
			local page = open({ state = "midgame" })
			local before = table.clone(saved(page))
			page:click("Place3")
			page:click("Remove")
			page:step(0.3)
			t.expect(saved(page)[3]).toBe("")
			page:click("Unit_" .. before[3])
			page:step(0.3)
			t.expect(saved(page)).toEqual(before)
		end)

		t.it("the hit count is the simulator's", function()
			local page = open({ state = "midgame" })
			local p = page.server.state.profile
			local play: any = TeamChain.best(Snapshot.teamFromProfile(p, saved(page)))
			t.expect(page:find("Hits").Text).toBe(tostring(play.hits))
		end)

		t.it("shows on every card and place the chain a swap would make", function()
			-- Five units, so that all of them are on screen.
			local page = open({
				state = "rich",
				edit = function(state)
					local p = state.profile
					local slots = { "orange_fox_ninja", "crimson_crow", "tidebreaker", "lightning_avenger" }
					local keep = { yellow_flash = p.roster.yellow_flash }
					for _, unitId in slots do
						keep[unitId] = p.roster[unitId]
					end
					p.roster = keep
					p.teams.presets[1].slots = slots
				end,
			})
			local function said(query: string): string?
				local text = page:find(query .. ".SwapHits.Text")
				return if text then string.lower(text.Text) else nil
			end
			local base = tonumber(page:find("ChainArea.Chain.Hits").Text) :: number
			t.expect(page:has("SwapHits")).toBe(false)
			page:click("Unit_yellow_flash")
			page:step(1)
			local seen: { [string]: boolean } = {}
			local promised: { string } = {}
			for i = 1, 4 do
				promised[i] = said("Place" .. i) :: string
				seen[promised[i]] = true
				local hits = tonumber(string.match(promised[i], "%d+")) or 0
				local plate = page:find("Place" .. i .. ".SwapHits.Text")
				t.expect(plate.TextColor3 == page:module("UI").Theme.TEXT).toBe(hits > base)
			end
			local kinds = 0
			for _ in seen do
				kinds += 1
			end
			t.expect(kinds > 1).toBe(true) -- the place matters
			page:click("Unit_yellow_flash") -- put down again
			t.expect(page:has("SwapHits")).toBe(false)
			-- The card in the grid promises the same, and the chain strip then shows it.
			page:click("Place2")
			page:step(1)
			t.expect(said("Unit_yellow_flash")).toBe(promised[2])
			t.expect(said("Unit_crimson_crow")).toBe(nil) -- it stands there already
			page:click("Unit_yellow_flash")
			page:step(0.5)
			local strip = page:find("ChainArea.Chain.Hits")
			t.expect(if strip then strip.Text .. " hits" else "no chain").toBe(promised[2])
			t.expect(page:has("SwapHits")).toBe(false)
			t.expect(table.concat(page:problems(), "\n")).toBe("")
		end)

		t.it("BUILD A CHAIN makes it longer and can be undone", function()
			local page = open({
				state = "rich",
				edit = function(state) -- two units, a short chain
					state.profile.teams.presets[1].slots = { "yellow_flash", "lightning_avenger", "", "" }
				end,
			})
			local before = table.clone(saved(page))
			local hits = tonumber(page:find("Hits").Text) :: number
			page:click("BuildChain")
			for _ = 1, 20 do -- it thinks for a moment
				page:step(1)
				if page:has("Undo") then
					break
				end
			end
			t.expect(tonumber(page:find("Hits").Text) :: number > hits).toBe(true)
			t.expect(table.concat(saved(page)) ~= table.concat(before)).toBe(true)
			page:click("Undo")
			page:step(0.5)
			t.expect(saved(page)).toEqual(before)
		end)

		t.it("goes back to the saved team when the server says no", function()
			local page = open({ state = "midgame" })
			local before = table.clone(saved(page))
			page.server.failWith = "RATE_LIMITED"
			page:click("Place1")
			page:click("Place2")
			page:step(0.5)
			page.server.failWith = nil
			t.expect(saved(page)).toEqual(before)
			t.expect(page:has("Name1")).toBe(true)
			local Units = require("../../src/shared/Data/Units")
			t.expect(page:find("Name1").Text).toBe(Units.byId[before[1]].name)
		end)

		t.it("quick taps end with the last team saved", function()
			local page = open({ state = "midgame" })
			local a, b, c, d = table.unpack(saved(page))
			for _, place in { "Place1", "Place2", "Place2", "Place3", "Place3", "Place4" } do
				page:click(place)
			end
			page:step(1)
			t.expect(saved(page)).toEqual({ b, c, d, a })
		end)

		t.it("everyone has six teams, each with its own name", function()
			local page = open({ state = "rich" })
			page:click("Teams")
			page:click("Preset2")
			page:step(0.5)
			t.expect(page.server.state.profile.teams.active).toBe(2)
			page:click("Unit_limitless_frost")
			page:step(0.3)
			t.expect(saved(page, 2)[1]).toBe("limitless_frost")
			page:click("Teams")
			page:click("Rename")
			page:click("BOSS")
			page:step(0.5)
			t.expect(page.server.state.profile.teams.presets[2].name).toBe("Boss")
			page:click("Teams")
			t.expect(page:has("Preset7")).toBe(false)
			page:click("Preset6")
			page:step(0.5)
			t.expect(page.server.state.profile.teams.active).toBe(6)
			t.expect(page:module("App/Router").current()).toBe("Team")
		end)

		t.it("filters by chase state, and always offers a way back", function()
			local page = open({ state = "rich" })
			page:click("Filter")
			page:click("chases_LOW_FLOAT")
			page:click("Done")
			t.expect(page:has("Unit_gale_ronin")).toBe(true)
			t.expect(page:has("Unit_iron_monk")).toBe(false)
			page:click("Filter")
			page:click("element_WATER")
			page:click("rarity_RARE")
			page:click("Done")
			t.expect(page:has("NOBODY FITS")).toBe(true)
			page:click("SHOW ALL")
			t.expect(page:has("Unit_limitless_frost")).toBe(true)
		end)

		t.it("finds a healer by role, and names the role of the hero in hand", function()
			local page = open({ state = "rich" })
			page:click("Filter")
			page:click("role_HEALER")
			t.expect(table.concat(page:problems(), "\n")).toBe("")
			page:click("Done")
			local Units = require("../../src/shared/Data/Units")
			local shown = 0
			for unitId in page.server.state.profile.roster do
				if page:has("Unit_" .. unitId) then
					shown += 1
					t.expect(Units.byId[unitId].role).toBe("HEALER")
				end
			end
			t.expect(shown > 0).toBe(true)
			page:click("Unit_cherry_blossom_medic")
			t.expect(string.find(string.lower(page:find("HeldPower").Text), "healer") ~= nil).toBe(true)
		end)

		t.it("TEST TEAM fights the training dummy with what is on screen", function()
			local page, host = BattleHost.page({ state = "midgame" })
			page:open("Team")
			local a, b = table.unpack(saved(page))
			page:click("Place1")
			page:click("Place2")
			page:click("Test")
			page:step(1.5)
			t.expect(host.tickets[1].stageId).toBe("dummy")
			t.expect(host.tickets[1].teamA[1].defId).toBe(b)
			t.expect(host.tickets[1].teamA[2].defId).toBe(a)
		end)

		t.it("picks who stands in front at home", function()
			local page = open({ state = "midgame" })
			page:click("Unit_crimson_crow")
			page:click("Showcase")
			page:step(0.5)
			t.expect(page.server.state.profile.teams.showcase).toBe("crimson_crow")
		end)
	end)
end
