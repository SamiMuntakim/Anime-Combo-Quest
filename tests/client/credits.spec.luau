--!strict
-- The end of the story: the credits after the last stage's first win, and again
-- from the story log.

local BattleHost = require("../lib/BattleHost")
local Page = require("../../tools/ui/preview/Page")
local StageData = require("../../src/shared/Data/Stages")

local LAST = "s10-10"
local WORLDS = #StageData.chapters

return function(t)
	-- Everything won but the last stage, or that one too; every scene before it seen.
	local function player(done: boolean, more: ((any) -> ())?): (any) -> ()
		return function(state: any)
			local p = state.profile
			for _, chapter in StageData.chapters do
				for _, stageId in chapter.stages do
					p.story.stars[stageId] = if stageId == LAST and not done then nil else 1
				end
			end
			p.story.scene = 1019 -- up to the words before the last fight
			for _, unit in p.roster do
				unit.level, unit.awakening = 80, 5
			end
			if more then
				more(p)
			end
		end
	end
	local function start(page: Page.Page)
		page:run(function()
			page:module("Screens/Stages/Credits").play()
		end)
		page:step(0.5)
	end
	local function clean(page: Page.Page)
		t.expect(table.concat(page:problems(), "\n")).toBe("")
		t.expect(page.world.errors).toEqual({})
	end

	t.describe("Credits", function()
		t.it("show every world's boss, then the heroes, then the player's team", function()
			for _, device in { "desktop", "phone" } do
				local page = BattleHost.page({ state = "midgame", device = device, edit = player(true) })
				start(page)
				for _, chapter in StageData.chapters do
					t.expect(page:has(string.upper(`{chapter.id}. {chapter.name}`))).toBe(true)
					page:step(1.6)
					clean(page)
					page:click("Credits.Tap")
				end
				t.expect(page:has("AND ALL THE HEROES")).toBe(true)
				page:step(3)
				clean(page)
				page:click("Credits.Tap")
				page:step(2)
				t.expect(page:has("THANK YOU FOR PLAYING!")).toBe(true)
				clean(page)
				page:step(20) -- waits for the player
				t.expect(page:has("THANK YOU FOR PLAYING!")).toBe(true)
				page:click("Credits.Tap")
				t.expect(page:has("Credits.Tap")).toBe(false)
			end
		end)

		t.it("turn their pages by themselves, also without movement", function()
			for _, still in { false, true } do
				local page = BattleHost.page({
					state = "midgame",
					edit = player(true, function(p)
						p.settings.reducedMotion = still
					end),
				})
				start(page)
				local seconds = 0
				while not page:has("THANK YOU FOR PLAYING!") and seconds < 90 do
					page:step(1)
					seconds += 1
				end
				t.expect(seconds > WORLDS * 3 and seconds < 80).toBe(true)
				clean(page)
			end
		end)

		t.it("SKIP and back end them", function()
			local page = BattleHost.page({ state = "midgame", edit = player(true) })
			page:open("Stages")
			start(page)
			page:click("Credits.Skip")
			t.expect(page:has("Credits.Tap")).toBe(false)
			start(page)
			page:run(page:module("App/Router").back)
			page:step(0.5)
			t.expect(page:has("Credits.Tap")).toBe(false)
			t.expect(page:module("App/Router").current()).toBe("Stages")
			clean(page)
		end)

		t.it("come after the last words of the first win, and only then", function()
			local page = BattleHost.page({ state = "midgame", edit = player(false) })
			local function fight()
				if page:module("Screens/Battle/Rig").skip == false then
					page:click("Speed")
					page:click("Skip")
				end
				for _ = 1, 200 do
					page:step(0.5)
					if page:has("Results") or page:has("Scene.Tap") then
						return
					end
				end
				error("the battle never ended")
			end
			page:open("Battle", { stageId = LAST })
			page:step(1)
			fight()
			t.expect(page:has("Scene.Tap")).toBe(true)
			t.expect(page:has("Credits.Tap")).toBe(false)
			page:click("Scene.Skip")
			page:step(0.5)
			t.expect(page:has("Credits.Tap")).toBe(true)
			t.expect(page:has("Results")).toBe(false)
			page:click("Credits.Skip")
			page:step(3)
			t.expect(page:has("ChapterDone")).toBe(true) -- the end of the chapter, then the rewards
			t.expect(page:has("Results")).toBe(false)
			page:click("ChapterDone.Continue")
			page:step(1)
			t.expect(page:has("Results")).toBe(true)
			page:step(3)
			t.expect(page:has("VICTORY!")).toBe(true)
			page:click("Again")
			page:step(1)
			fight()
			t.expect(page:has("VICTORY!")).toBe(true)
			t.expect(page:has("Credits.Tap")).toBe(false)
		end)

		t.it("are in the last chapter's story log once it is won", function()
			for _, done in { false, true } do
				local page = BattleHost.page({ state = "midgame", edit = player(done) })
				page:open("Stages", { stageId = LAST })
				page:step(0.5)
				if page:has("Scene.Tap") then
					page:click("Scene.Skip")
				end
				page:click("Scenes")
				t.expect(page:has("Everybody, one more time")).toBe(done)
				if done then
					page:click("Everybody, one more time")
					page:step(0.5)
					t.expect(page:has("Credits.Tap")).toBe(true)
					page:click("Credits.Skip")
					page:step(0.5)
					t.expect(page:has("STORY SO FAR")).toBe(true)
				end
				clean(page)
			end
		end)
	end)
end
