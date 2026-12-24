--!strict
-- Story scenes as the player meets them: on the map, before and after a battle,
-- and again in the log.

local BattleHost = require("../lib/BattleHost")
local Page = require("../../tools/ui/preview/Page")
local StageData = require("../../src/shared/Data/Stages")

local STORY = StageData.chapters[1].stages

return function(t)
	-- `cleared` stages of the story done, everything before them told.
	local function player(cleared: number, more: ((any) -> ())?): (any) -> ()
		return function(state: any)
			local p = state.profile
			p.story.stars = {}
			for i = 1, math.min(cleared, 10) do
				p.story.stars[STORY[i]] = 3
			end
			for _, unit in p.roster do
				unit.level = 30
			end
			if more then
				more(p)
			end
		end
	end
	local function saws(page: Page.Page): { any }
		local out = {}
		for _, request in page.server.requests do
			if request.name == "Story.saw" then
				table.insert(out, request.args)
			end
		end
		return out
	end
	local function lines(stageId: string, part: string): { any }
		return ((StageData.get(stageId) :: any).scenes :: any)[part]
	end
	-- A tap finishes the line, if it isn't yet.
	local function whole(page: Page.Page)
		if page:find("Words.Text").MaxVisibleGraphemes ~= -1 then
			page:click("Scene.Tap")
		end
		page:step(0.2)
	end
	local function read(page: Page.Page, count: number)
		for _ = 1, count do
			whole(page)
			page:click("Scene.Tap")
		end
	end
	local function fightOn(page: Page.Page)
		if page:module("Screens/Battle/Rig").skip == false then
			page:click("Speed")
			page:click("Skip")
		end
		for _ = 1, 150 do
			page:step(0.5)
			if page:has("Results") or page:has("Scene.Tap") then
				return
			end
		end
		error("the battle never ended")
	end

	t.describe("Story scenes on screen", function()
		t.it("the first map opens with Crease, once", function()
			for _, device in { "desktop", "phone" } do
				local page = BattleHost.page({ state = "midgame", device = device, edit = player(0) })
				page:open("Stages")
				t.expect(page:has("CREASE")).toBe(true)
				page:step(3)
				local intro = StageData.chapters[1].intro :: any
				t.expect(page:has(intro[1].text)).toBe(true)
				t.expect(table.concat(page:problems(), "\n")).toBe("")
				page:click("Scene.Tap")
				t.expect(page:has(intro[2].text)).toBe(true)
				read(page, #intro - 1)
				t.expect(page:has("Scene.Tap")).toBe(false)
				page:step(1.5)
				t.expect(saws(page)).toEqual({ { scene = "1:intro", skipped = false } })
				page:click("Stage2")
				page:open("Stages")
				t.expect(page:has("Scene.Tap")).toBe(false)
			end
		end)

		t.it("is reported at once, so leaving right after it doesn't bring it back", function()
			local page = BattleHost.page({ state = "midgame", edit = player(0) })
			page:open("Stages")
			page:click("Scene.Skip")
			page:step(0.1)
			t.expect(saws(page)).toEqual({ { scene = "1:intro", skipped = true } })
			t.expect(page.server.state.profile.story.scene > 0).toBe(true)
		end)

		t.it("a tap finishes the line before it goes on", function()
			local page = BattleHost.page({ state = "midgame", edit = player(0) })
			page:open("Stages")
			whole(page)
			page:click("Scene.Tap")
			local label = page:find("Words.Text")
			t.expect(label.MaxVisibleGraphemes >= 0).toBe(true)
			local first = label.Text
			page:click("Scene.Tap")
			t.expect(label.Text).toBe(first)
			t.expect(label.MaxVisibleGraphemes).toBe(-1)
			page:click("Scene.Tap")
			t.expect(label.Text ~= first).toBe(true)
		end)

		t.it("less motion shows whole lines at once", function()
			local page = BattleHost.page({
				state = "midgame",
				edit = player(0, function(p)
					p.settings.reducedMotion = true
				end),
			})
			page:open("Stages")
			t.expect(page:find("Words.Text").MaxVisibleGraphemes).toBe(-1)
			read(page, 3)
			t.expect(page:has("Scene.Tap")).toBe(false)
			t.expect(page.world.errors).toEqual({})
		end)

		t.it("plays before the first try, not on the next, and after the first win", function()
			local page, host = BattleHost.page({ state = "midgame", edit = player(4) })
			page:open("Battle", { stageId = "s1-05" })
			t.expect(page:has("CINDER")).toBe(true)
			t.expect(#host.tickets).toBe(0) -- the fight waits
			page:click("Scene.Skip")
			page:step(2)
			t.expect(#host.tickets).toBe(1)
			t.expect(saws(page)).toEqual({ { scene = "s1-05:before", skipped = true } })
			page:click("Pause")
			page:click("Restart")
			page:step(1)
			t.expect(page:has("Scene.Tap")).toBe(false)
			t.expect(#host.tickets).toBe(2)

			fightOn(page)
			t.expect(page:has("Scene.Tap")).toBe(true)
			t.expect(page:has("Results")).toBe(false)
			page:step(4)
			t.expect(page.server.state.profile.story.stars["s1-05"] ~= nil).toBe(true) -- counted meanwhile
			read(page, #lines("s1-05", "after"))
			page:step(2)
			t.expect(page:has("VICTORY!")).toBe(true)
			t.expect(page:has("Rewards")).toBe(true)
			t.expect(#host.replays).toBe(1)
			t.expect(table.concat(page:problems(), "\n")).toBe("")
			t.expect(saws(page)[2]).toEqual({ scene = "s1-05:after", skipped = false })
			page:click("Again")
			page:step(1)
			t.expect(page:has("Scene.Tap")).toBe(false)
			fightOn(page)
			t.expect(page:has("Results")).toBe(true)
		end)

		t.it("leaving during the last words keeps the win", function()
			local page = BattleHost.page({ state = "midgame", edit = player(4) })
			page:open("Battle", { stageId = "s1-05" })
			page:click("Scene.Skip")
			page:step(1)
			fightOn(page)
			page:step(0.5)
			page:run(page:module("App/Router").home)
			page:step(6)
			t.expect(page:module("App/Router").current()).toBe("Home")
			t.expect(page:has("Scene.Tap")).toBe(false)
			t.expect(page.server.state.profile.story.stars["s1-05"] ~= nil).toBe(true)
			for _, request in page.server.requests do
				t.expect(request.name ~= "Battle.abandon").toBe(true)
			end
			t.expect(page.world.errors).toEqual({})
		end)

		t.it("back ends a scene and nothing else", function()
			local page = BattleHost.page({ state = "midgame", edit = player(0) })
			page:open("Stages")
			page:run(page:module("App/Router").back)
			page:step(0.5)
			t.expect(page:has("Scene.Tap")).toBe(false)
			t.expect(page:module("App/Router").current()).toBe("Stages")
		end)

		t.it("a repeat run and a player who switched scenes off never see one", function()
			local page, host = BattleHost.page({ state = "midgame", edit = player(4) })
			page:open("Battle", { stageId = "s1-05", repeating = true })
			t.expect(page:has("Scene.Tap")).toBe(false)
			t.expect(#host.tickets).toBe(1)
			page, host = BattleHost.page({ state = "midgame", edit = player(4) })
			page:open("Settings")
			page:click("storyScenes.Switch")
			page:open("Battle", { stageId = "s1-05" })
			t.expect(page:has("Scene.Tap")).toBe(false)
			fightOn(page)
			t.expect(page:has("Results")).toBe(true)
			t.expect(#saws(page)).toBe(0)
		end)

		t.it("a scene picks its song, and the last boss of a chapter gets a fanfare", function()
			local page = BattleHost.page({ state = "midgame", edit = player(9) })
			local UI = page:module("UI")
			local songs: { string }, cues: { [string]: number } = {}, {}
			local Music, Sfx = page:module("UI/Music"), UI.Sound.sfx()
			local scene, play = Music.scene, Sfx.play
			Music.scene = function(kind)
				table.insert(songs, kind)
				local stop = scene(kind)
				return function()
					table.insert(songs, "over")
					stop()
				end
			end
			Sfx.play = function(self, cue, pitch)
				cues[cue] = (cues[cue] or 0) + 1
				play(self, cue, pitch)
			end
			page:open("Battle", { stageId = "s1-10" })
			read(page, #lines("s1-10", "before"))
			t.expect(songs).toEqual({ "tense", "over" })
			t.expect(cues.scene).toBe(1)
			t.expect(cues.page).toBe(#lines("s1-10", "before") - 1)
			t.expect(cues.talk > 3).toBe(true)
			page:step(1)
			fightOn(page)
			t.expect(cues.chapter).toBe(nil)
			page:click("Scene.Skip")
			page:step(3)
			t.expect(page:has("ChapterDone")).toBe(true)
			t.expect(cues.chapter).toBe(1)
			page:click("ChapterDone.Continue")
			page:step(3)
			t.expect(page:has("VICTORY!")).toBe(true)
			t.expect(cues.chapter).toBe(1)
			t.expect(songs).toEqual({ "tense", "over", "soft", "over" })
		end)

		t.it("the prologue starts at once", function()
			local page, host = BattleHost.page({
				state = "new",
				edit = function(state: any)
					state.profile.ftue.step = "PROLOGUE"
					state.profile.roster = {}
				end,
			})
			page:step(1)
			t.expect(host.tickets[1].stageId).toBe("prologue")
			t.expect(page:has("Scene.Tap")).toBe(false)
		end)

		t.it("the log plays what was reached, and comes back", function()
			local page = BattleHost.page({ state = "midgame", edit = player(5) })
			page:open("Stages")
			page:click("Scenes")
			t.expect(table.concat(page:problems(), "\n")).toBe("")
			t.expect(page:has("1-5 One Swing")).toBe(true)
			t.expect(page:has("Beat 1-10 Captain Rosa")).toBe(true)
			page:click("Scene3")
			t.expect(page:has("STORY SO FAR")).toBe(false)
			t.expect(page:has("CINDER")).toBe(true)
			read(page, #lines("s1-05", "before") + #lines("s1-05", "after"))
			t.expect(page:has("STORY SO FAR")).toBe(true)
			page:step(1.5)
			t.expect(#saws(page)).toBe(0)
			page = BattleHost.page({
				state = "midgame",
				edit = player(2, function(p)
					p.story.scene = 100
				end),
			})
			page:open("Stages")
			t.expect(page:has("Scenes")).toBe(false)
		end)

		-- Every line of every chapter, as it is drawn.
		t.it("every scene fits its box on a phone", function()
			local page = Page.new({ state = "midgame", device = "phone" })
			local Story = page:module("App/Story")
			for _, chapter in StageData.chapters do
				local all: { any } = {}
				table.insert(all, chapter.intro)
				for _, stageId in chapter.stages do
					local scenes = (StageData.get(stageId) :: any).scenes or {}
					for _, part in { "before", "after" } do
						table.insert(all, scenes[part])
					end
				end
				for _, scene in all do
					page:run(function()
						Story.replay(scene)
					end)
					for _ = 1, #scene do
						whole(page)
						t.expect(table.concat(page:problems(), "\n")).toBe("")
						page:click("Scene.Tap")
					end
					t.expect(page:has("Scene.Tap")).toBe(false)
				end
			end
		end)
	end)
end
