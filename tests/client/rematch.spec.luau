--!strict
-- The gold FIGHT button on Team and Units after a story fight, and the way back to its stage.

local BattleHost = require("../lib/BattleHost")
local Ladder = require("../lib/Ladder")
local Page = require("../../tools/ui/preview/Page")
local StageData = require("../../src/shared/Data/Stages")

return function(t)
	-- On Team or Units, as if the results of this fight had sent the player there.
	local function sent(page: Page.Page, stageId: string, won: boolean, screen: string, nextId: string?)
		page:run(function()
			local Router, Rematch = page:module("App/Router"), page:module("App/Rematch")
			Router.open("Battle", { stageId = stageId })
			Rematch.ended(StageData.get(stageId), won, nextId)
			Rematch.leave(screen)
		end)
		page:step(1)
	end

	t.describe("Back into the fight", function()
		t.it("TEAM after a real defeat: fight again, lose again, and Back leads to the stage", function()
			local page, host = BattleHost.page({
				state = "new",
				edit = function(state: any)
					local p = state.profile
					p.settings.storyScenes = false
					for i = 1, 9 do
						p.story.stars[StageData.chapters[1].stages[i]] = 1
					end
					local plain = p.roster[next(p.roster) :: string]
					for slot, id in Ladder.CREW do
						p.roster[id] = table.clone(plain)
						p.teams.presets[1].slots[slot] = id
					end
				end,
			})
			local Router = page:module("App/Router")
			assert(page:open("Battle", { stageId = "s1-10" }))
			for round = 1, 2 do
				if round == 1 then
					page:click("Speed")
				end
				for _ = 1, 600 do
					page:step(0.5)
					if page:has("Results") then
						break
					end
				end
				page:step(2)
				t.expect(host.replays[round].won).toBe(false)
				page:click("Buttons.Team")
				t.expect((Router.current())).toBe("Team")
				t.expect(page:has("FIGHT 1-10")).toBe(true)
				if round == 1 then
					page:click("Rematch")
					page:step(1)
					t.expect((Router.current())).toBe("Battle")
					t.expect(host.tickets[2].stageId).toBe("s1-10")
				end
			end
			page:click("Left.Back")
			local id, params = Router.current()
			t.expect(id).toBe("Stages")
			t.expect(params.stageId).toBe("s1-10")
			page:click("Left.Back")
			t.expect((Router.current())).toBe("Home") -- one map in the history, not two
			page:open("Team")
			t.expect(page:has("Rematch")).toBe(false)
			t.expect(#page.world.errors).toBe(0)
		end)

		t.it("stays from tab to tab, fits, and is gone after another screen", function()
			for _, device in { "phone", "desktop" } do
				local page = Page.new({
					state = "everything",
					device = device,
					edit = function(state: any)
						state.profile.story.stars["h10-09"] = 1
					end,
				})
				sent(page, "h10-10", false, "Units")
				t.expect(page:has("FIGHT HARD 10-10")).toBe(true)
				t.expect(table.concat(page:problems(), "\n")).toBe("")
				t.expect(string.find(table.concat(page:collisions(), "\n"), "Rematch")).toBe(nil)
				page:click("HeroTabs.Team")
				t.expect(page:has("FIGHT HARD 10-10")).toBe(true)
				t.expect(table.concat(page:problems(), "\n")).toBe("")
				t.expect(string.find(table.concat(page:collisions(), "\n"), "Rematch")).toBe(nil)
				page:open("Quests")
				page:run(page:module("App/Router").back)
				page:step(0.6)
				t.expect(page:has("FilterBar")).toBe(true)
				t.expect(page:has("Rematch")).toBe(false)
			end
		end)

		t.it("a team changed just before is saved before the fight", function()
			local page = Page.new({ state = "midgame" })
			sent(page, "s1-05", false, "Team")
			local slots = page.server.state.profile.teams.presets[1].slots
			local a, b = slots[1], slots[2]
			page:click("Place1")
			page:click("Place2")
			page:click("Rematch")
			page:step(1)
			t.expect((page:module("App/Router").current())).toBe("Battle")
			local now = page.server.state.profile.teams.presets[1].slots
			t.expect({ now[1], now[2] }).toEqual({ b, a })
		end)

		t.it("a win offers the next stage while it is still to be won; other modes nothing", function()
			local page = Page.new({
				state = "new",
				edit = function(state: any)
					state.profile.story.stars["s1-01"] = 1
					state.profile.story.stars["s1-02"] = 1
				end,
			})
			local after = page:module("App/Rematch").after
			local function get(id: string): any
				return StageData.get(id)
			end
			t.expect(after(get("s1-02"), true, "s1-03").id).toBe("s1-03")
			t.expect(after(get("s1-01"), true, "s1-02").id).toBe("s1-01") -- a replay
			t.expect(after(get("s1-03"), false, "s1-04").id).toBe("s1-03")
			t.expect(after(get("wave-3"), false, nil)).toBe(nil)
			t.expect(after(get("dummy"), true, nil)).toBe(nil)
		end)
	end)
end
