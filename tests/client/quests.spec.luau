--!strict
-- The Quests screen: collect one, collect all, and get sent to where a quest is
-- done.

local Counters = require("../../src/shared/Meta/Counters")
local Page = require("../../tools/ui/preview/Page")

local function open(params: any?): any
	local page = Page.new({
		stubs = true,
		edit = function(state)
			Counters.add(state.profile, "BATTLES_WON", 3)
			Counters.add(state.profile, "WAVES_CLEARED", 3)
			Counters.add(state.profile, "TEAM_TESTED")
		end,
	})
	page:open("Quests", params)
	return page
end

return function(t)
	t.describe("Quests screen", function()
		t.it("collects one quest and shows what it paid", function()
			local page = open()
			local p = page.server.state.profile
			local gold = p.wallet.GOLD
			page:click("d_win_3.Claim")
			t.expect(p.wallet.GOLD > gold).toBe(true)
			t.expect(page:has("Entry1")).toBe(true)
			page:click("Ok")
			t.expect(page:has("d_win_3.Claim")).toBe(false)
			t.expect(table.concat(page:problems(), "\n")).toBe("")
		end)

		t.it("collects everything at once, and then has no button for it", function()
			local page = open()
			page:click("ClaimAll")
			local claimed = page.server.state.profile.counters.day.claimed
			t.expect(claimed.d_win_3 and claimed.daily_track).toBe(true)
			page:click("Ok")
			t.expect(page:has("ClaimAll")).toBe(false)
			t.expect(page:has("ClaimTrack")).toBe(false)
		end)

		t.it("opens the tab it is told to and remembers it", function()
			local page = open({ tab = "weekly" })
			t.expect(page:has("w_win_20") or page:has("Track")).toBe(true)
			page:click("achievements")
			t.expect(page:has("NextLook")).toBe(true)
			local Router = page:module("App/Router")
			page:run(function()
				Router.open("Settings")
			end)
			page:run(Router.back)
			page:step(0.6)
			t.expect(page:has("NextLook")).toBe(true)
		end)

		t.it("opens on the tab with something to claim", function()
			local page = Page.new({
				state = "rich",
				edit = function(state)
					state.profile.counters.day.values, state.profile.counters.week.values = {}, {}
				end,
			})
			page:open("Quests")
			local _, params = page:module("App/Router").current()
			t.expect(params.tab).toBe("achievements")
			t.expect(page:has("NextLook")).toBe(true)
		end)

		t.it("sends the player to where a quest is done", function()
			local page = Page.new({
				stubs = true,
				edit = function(state)
					state.profile.counters.day.values = {}
				end,
			})
			page:open("Quests", { tab = "daily" })
			t.expect(page:has("Screens.Stages")).toBe(false)
			page:click("d_win_3.Go")
			t.expect(page:has("Screens.Stages")).toBe(true)
			page:open("Quests", { tab = "daily" })
			local wave: any = nil
			page:module("App/Router").changed:connect(function(_, params)
				wave = params.stageId
			end)
			page:click("d_waves_3.Go")
			t.expect(string.match(wave, "^wave%-%d+$") ~= nil).toBe(true)
		end)

		t.it("opens a stage that counts for the quest", function()
			local function go(page: any, counter: string): string?
				page:run(function()
					local TaskRow = page:module("Screens/Quests/TaskRow")
					TaskRow.go(TaskRow.place(counter))
				end)
				page:step(0.6)
				local id, params = page:module("App/Router").current()
				t.expect(id).toBe("Stages")
				return params.stageId
			end
			local page = Page.new({ state = "at-2-2" })
			t.expect(go(page, "REPEAT_WINS")).toBe("s2-02")
			t.expect(go(page, "BOSS_WINS")).toBe("s1-10")
			t.expect(go(page, "STARS_EARNED")).toBe("s1-03")
			t.expect(go(page, "STORY_CLEARED")).toBe("s2-03")
			-- Every star won: the next stage has new ones.
			page = Page.new({
				state = "at-2-2",
				edit = function(state)
					for id in state.profile.story.stars do
						state.profile.story.stars[id] = 3
					end
				end,
			})
			t.expect(go(page, "STARS_EARNED")).toBe("s2-03")
		end)

		t.it("says so when a claim fails and keeps the button", function()
			local page = open()
			page.server.failWith = "NOT_FINISHED"
			page:click("d_win_3.Claim")
			t.expect(page:has("Toast")).toBe(true)
			t.expect(page:has("d_win_3.Claim")).toBe(true)
		end)
	end)
end
