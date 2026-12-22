--!strict
-- The Stages screen: the shortest way to a fight, the map, chests, waves and
-- event stages.

local BattleHost = require("../lib/BattleHost")
local StageData = require("../../src/shared/Data/Stages")

local STORY = StageData.chapters[1].stages

return function(t)
	-- `cleared` stages of the story done with three stars each.
	local function player(cleared: number): (any) -> ()
		return function(state: any)
			local p = state.profile
			p.story.stars = {}
			for i = 1, cleared do
				p.story.stars[STORY[i]] = 3
			end
			if cleared < 10 then
				p.waves.best, p.waves.checkpoint, p.waves.run = 0, 0, 0
			end
		end
	end

	t.describe("Stages", function()
		t.it("PLAY then FIGHT starts the next useful stage", function()
			for _, case in { { 0, "s1-01" }, { 4, "s1-05" }, { 10, "wave-11" } } do
				local page, host = BattleHost.page({ state = "midgame", edit = player(case[1] :: number) })
				page:click("Play")
				page:step(1)
				page:click("Fight")
				page:step(1)
				t.expect(host.tickets[1].stageId).toBe(case[2])
			end
		end)

		t.it("a locked stage says what to clear first and can't be fought", function()
			local page, host = BattleHost.page({ state = "midgame", edit = player(2) })
			page:open("Stages")
			page:click("Stage7")
			t.expect(page:has("LOCKED")).toBe(true)
			page:click("Fight")
			page:step(0.5)
			t.expect(page:has("Clear 1-6 Market Roofs first.")).toBe(true)
			t.expect(#host.tickets).toBe(0)
			t.expect(page:has("Repeat")).toBe(false)
		end)

		t.it("star chests pay once", function()
			local page = BattleHost.page({ state = "midgame", edit = player(4) })
			page:open("Stages")
			local gold = page.server.state.profile.wallet.GOLD
			page:click("Chest20") -- 12 stars: only says what is inside
			page:step(0.3)
			t.expect(page.server.state.profile.wallet.GOLD).toBe(gold)
			page:click("Catcher") -- closes the note
			page:click("Chest10")
			page:step(1)
			t.expect(page.server.state.profile.wallet.GOLD).toBe(gold + 200)
			t.expect(page:has("STAR CHEST")).toBe(true)
			t.expect(page.server.state.profile.story.chests["1-10"]).toBe(true)
		end)

		t.it("waves can start from any checkpoint", function()
			local page, host = BattleHost.page({ state = "midgame" })
			page:open("Stages")
			page:click("waves")
			t.expect(page:has("From11")).toBe(true)
			page:click("From1")
			page:click("Fight")
			page:step(1)
			t.expect(host.tickets[1].stageId).toBe("wave-1")
		end)

		t.it("waves stay hidden until they are near, then say how to open them", function()
			local page = BattleHost.page({ state = "midgame", edit = player(3) })
			page:open("Stages")
			t.expect(page:has("waves")).toBe(false)
			page = BattleHost.page({ state = "midgame", edit = player(9) })
			page:open("Stages")
			page:click("waves")
			t.expect(page:has("Beat 1-10 Frozen Summit to open them.")).toBe(true)
			t.expect(page:has("LOCKED")).toBe(true)
		end)

		t.it("event stages show only while an event runs, and can be fought", function()
			local page, host = BattleHost.page({ state = "everything" })
			page:open("Stages", { stageId = "event-1" })
			t.expect(page:has("SNOW LANTERN FESTIVAL")).toBe(true)
			page:click("Fight")
			page:step(1)
			t.expect(host.tickets[1].stageId).toBe("event-1")
			page = BattleHost.page({
				state = "everything",
				edit = function(state: any)
					table.clear(state.flags)
				end,
			})
			page:open("Stages", { stageId = "event-1" })
			t.expect(page:has("event")).toBe(false)
			t.expect(page:has("Fight")).toBe(true)
			t.expect(#page.world.errors).toBe(0)
		end)

		t.it("with an empty team the main button leads to the team", function()
			local page, host = BattleHost.page({
				state = "midgame",
				edit = function(state: any)
					state.profile.teams.presets[1].slots = { "", "", "", "" }
				end,
			})
			page:open("Stages")
			page:click("PICK A TEAM")
			page:step(1)
			t.expect(page:module("App/Router").current()).toBe("Team")
			t.expect(#host.tickets).toBe(0)
		end)

		t.it("element marks follow the battle's own rules", function()
			local page = BattleHost.page({ state = "midgame" })
			local Detail = page:module("Screens/Stages/Detail")
			-- Crimson Crow is Dark; Limitless Frost is Light: each is strong against the other.
			local good, bad = Detail.matchup({ "crimson_crow" }, "limitless_frost")
			t.expect(good).toEqual({ "Crimson Crow" })
			t.expect(bad).toEqual({ "Crimson Crow" })
		end)

		t.it("REPEAT starts a run that plays itself", function()
			local page, host = BattleHost.page({ state = "rich" })
			page:open("Stages", { stageId = "s1-02" })
			page:click("Repeat")
			page:step(2)
			t.expect(host.tickets[1].stageId).toBe("s1-02")
			t.expect(page:has("StopRepeat") or page:has("STOP")).toBe(true)
		end)
	end)
end
