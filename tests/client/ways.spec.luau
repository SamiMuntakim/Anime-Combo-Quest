--!strict
-- Finding the way: what opens when and how the player hears of it, the page with
-- all modes, the list of worlds, the end of a chapter, and filters.

local BattleHost = require("../lib/BattleHost")
local Events = require("../../src/shared/Data/Events")
local Ftue = require("../../src/shared/Meta/Domains/Ftue")
local Page = require("../../tools/ui/preview/Page")
local StageData = require("../../src/shared/Data/Stages")

local function clean(page: any)
	local problems = table.concat(page:problems(), "\n")
	assert(problems == "", problems)
end

local function screen(page: any): string
	return (page:module("App/Router").current())
end

-- Someone strong who won everything before this stage, without scenes.
local function before(stageId: string): (any) -> ()
	return function(state: any)
		local p = state.profile
		p.settings.storyScenes = false
		p.ftue.step = "DONE"
		for _, unit in p.roster do
			unit.level, unit.awakening = 80, 5
		end
		for _, chapter in StageData.chapters do
			for _, id in chapter.stages do
				p.story.stars[id] = nil
			end
		end
		for _, chapter in StageData.chapters do
			for _, id in chapter.stages do
				if id == stageId then
					return
				end
				p.story.stars[id] = 3
			end
		end
	end
end

local function fight(stageId: string, state: string?): any
	local page = BattleHost.page({ state = state or "at-1-10", edit = before(stageId) })
	page:open("Battle", { stageId = stageId })
	page:step(1)
	page:click("Speed")
	for _ = 1, 600 do
		page:step(0.5)
		if page:has("Results") or page:has("ChapterDone") then
			break
		end
	end
	page:step(3)
	return page
end

return function(t)
	t.describe("Finding the way", function()
		t.it("explains locked shortcuts and hero tabs before the first win", function()
			local page = Page.new({ state = "new", edit = before("s1-01") })
			local function hint(stage: string)
				page:step(0.4)
				local labels = table.concat(page:texts(), " ")
				assert(string.find(labels, "Win Stage " .. stage, 1, true), labels)
			end
			t.expect(page:has("Small.Quests")).toBe(true)
			page:click("Corner.Menu")
			page:step(0.3)
			t.expect(page:has("Menu.Season")).toBe(true)
			page:run(page:module("UI/Overlay").closeAll)
			page:click("Small.Auction")
			hint("4-4")
			t.expect(screen(page)).toBe("Home")
			page:open("Units")
			page:step(0.5)
			page:click("HeroTabs.Pets")
			hint("2-8")
			t.expect(screen(page)).toBe("Units")
			page:click("awaken")
			hint("1-8")
			page:click("Bag")
			hint("1-6")
			page:open("Modes")
			page:step(0.5)
			page:click("Modes.CODEX")
			hint("3-1")
			t.expect(screen(page)).toBe("Modes")
			clean(page)
		end)

		t.it("guides new players through Play and Story before Waves unlocks", function()
			local page = Page.new({
				state = "new",
				edit = function(state)
					state.profile.ftue.step = "STAGE_1"
					state.profile.settings.storyScenes = false
				end,
			})
			page:click("Main.Play")
			page:step(0.5)
			t.expect(page:has("Guide.Ring")).toBe(true)
			t.expect(page:has("HARD_MODE")).toBe(false)
			page:click("Modes.STORY")
			page:step(0.5)
			t.expect(screen(page)).toBe("Stages")
			t.expect(page:has("Detail.Fight")).toBe(true)
			t.expect(page:has("Place.Hard")).toBe(true)
			clean(page)
		end)

		t.it("keeps Hard inside Story and returns to Play with Back", function()
			local page = Page.new({ state = "at-2-5", edit = before("s2-06") })
			page:click("Main.Play")
			page:step(0.5)
			page:click("Modes.STORY")
			page:step(0.5)
			t.expect(page:has("2. DUSKVEIL VILLAGE")).toBe(true)
			page:click("Place.Hard")
			page:step(0.5)
			local _, params = page:module("App/Router").current()
			t.expect(params.stageId).toBe("h1-01")
			page:click("Left.Back")
			page:step(0.5)
			t.expect(screen(page)).toBe("Modes")
			clean(page)
		end)

		t.it("keeps the Story guide inside its card and clear of locked modes", function()
			local page = Page.new({ state = "at-1-1" })
			page:click("Main.Play")
			local story = page:find("Modes.STORY")
			local tip, name = page:find("Guide.Tip"), page:find("Face.ModeName")
			t.expect(tip.AbsolutePosition.X + tip.AbsoluteSize.X <= story.AbsolutePosition.X + story.AbsoluteSize.X)
				.toBe(true)
			t.expect(tip.AbsolutePosition.Y + tip.AbsoluteSize.Y <= story.AbsolutePosition.Y + story.AbsoluteSize.Y)
				.toBe(true)
			t.expect(tip.AbsolutePosition.X >= name.AbsolutePosition.X + name.AbsoluteSize.X).toBe(true)
			clean(page)
		end)

		t.it("goes on with Hard Mode once the story is done, on the hub and behind PLAY", function()
			local function done(state: any)
				before("none")(state)
				state.profile.checkIn.lastDay = state.now // 86400
				for i, stageId in StageData.hard[1].stages do
					state.profile.story.stars[stageId] = if i < 4 then 1 else nil
				end
			end
			local page = Page.new({ state = "at-10-10", edit = done })
			t.expect(string.find(page:find("Go.Face.Text").Text, "Clear Hard 1-4", 1, true)).toBeTruthy()
			page:click("Objective.Go")
			page:step(0.5)
			local _, params = page:module("App/Router").current()
			t.expect(params.stageId).toBe("h1-04")
			page:open("Modes")
			t.expect(string.find(page:find("Face.ModeName").Text, "Continue Hard 1-4", 1, true)).toBeTruthy()
			clean(page)
			page:click("Modes.STORY")
			page:step(0.5)
			_, params = page:module("App/Router").current()
			t.expect(params.stageId).toBe("h1-04")
		end)

		t.it("offers the next Hard world after a Hard boss, if it is open", function()
			local page = Page.new({ state = "at-2-10" })
			local Info = page:module("Screens/Stages/Info")
			t.expect(Info.after(Info.find("h1-10"))).toBe("h2-01")
			t.expect(Info.after(Info.find("h2-10"))).toBe(nil)
			t.expect(Info.after(Info.find("h10-10"))).toBe(nil)
		end)

		t.it("shows every later mode locked from the start, including a live event", function()
			local page = Page.new({ state = "at-1-1", now = Events.list[1].startsAt + 60 })
			page:click("Main.Play")
			for _, id in { "EVENTS", "WAVES", "TRIALS", "HERO_STORIES", "ARENA", "RAIDS", "MARGINS" } do
				local stage = StageData.get(Ftue.opensAt(id) :: string) :: StageData.StageDef
				t.expect(page:find(id .. ".Status").Text).toBe(`Opens after {stage.chapter}-{stage.index} {stage.name}`)
			end
			page:click("MARGINS")
			t.expect(screen(page)).toBe("Modes")
			clean(page)
		end)

		t.it("shows locked cards alongside playable modes", function()
			local page = Page.new({ state = "at-2-5" })
			page:click("Main.Play")
			page:step(0.6)
			t.expect(screen(page)).toBe("Modes")
			t.expect(page:has("HARD_MODE")).toBe(false)
			for _, id in { "STORY", "WAVES", "TRIALS", "HERO_STORIES", "ARENA", "RAIDS", "MARGINS" } do
				t.expect(page:has(id)).toBe(true)
			end
			t.expect(page:has("Opens after 2-6 The Medic Tent")).toBe(true)
			page:click("HERO_STORIES") -- says when, goes nowhere
			page:step(0.3)
			t.expect(screen(page)).toBe("Modes")
			page:click("WAVES")
			page:step(0.6)
			t.expect(screen(page)).toBe("Stages")
			t.expect(page:has("BEST WAVE")).toBe(true)
			clean(page)
			page:click("Left.Back")
			page:step(0.6)
			t.expect(screen(page)).toBe("Modes")
		end)

		t.it("shows a switched-off mode to nobody, not even as the next one", function()
			local page = Page.new({
				state = "live-10-10",
				edit = function(state)
					state.flags.ARENA = false
					state.flags.EVENTS = false
				end,
			})
			page:open("Modes")
			t.expect(page:has("RAIDS")).toBe(true)
			for _, id in { "ARENA", "EVENTS" } do
				t.expect(page:has(id)).toBe(false)
			end
			clean(page)
			local Unlocks = page:module("App/Unlocks")
			t.expect((Unlocks.next())).toBe(nil)
		end)

		t.it("tags one new thing at a time until it is visited", function()
			local page = Page.new({
				state = "at-3-3" :: string,
				edit = function(state)
					state.profile.ftue.seen = {} -- was away for long
				end,
			})
			t.expect(page:has("Play.New")).toBe(true) -- the Waves, inside
			t.expect(page:has("Pets.New")).toBe(false)
			page:open("Modes")
			t.expect(page:has("WAVES.New")).toBe(true)
			t.expect(page:has("TRIALS.New")).toBe(false)
			page:click("WAVES")
			page:step(0.1) -- at once: they may leave right away
			t.expect(page.server.state.profile.ftue.seen).toEqual({ WAVES = true })
			page:step(3)
			t.expect(page.server.state.profile.ftue.seen).toEqual({ WAVES = true })
			page:click("Left.Back")
			page:step(0.6)
			t.expect(page:has("WAVES.New")).toBe(false)
			t.expect(page:has("TRIALS.New")).toBe(true)
			clean(page)
		end)

		t.it("tags PETS, which is a tab beside the team but never what HEROES opens", function()
			local page = Page.new({
				state = "at-2-10" :: string,
				edit = function(state)
					for _, id in { "EVENTS", "WAVES", "TRIALS", "HARD_MODE", "HERO_STORIES" } do
						state.profile.ftue.seen[id] = true
					end
					state.profile.ftue.seen.PETS = nil
					state.profile.ftue.step = "DONE"
				end,
			})
			t.expect(page:has("Small.Pets.New")).toBe(true)
			page:click("Small.Pets")
			page:step(0.6)
			t.expect(screen(page)).toBe("Pets")
			page:click("HeroTabs.Team")
			page:step(0.4)
			t.expect(screen(page)).toBe("Team")
			page:click("HeroTabs.Pets")
			page:step(0.4)
			page:click("Left.Back") -- all three are one step
			page:step(0.6)
			t.expect(screen(page)).toBe("Home")
			t.expect(page:has("Small.Pets.New")).toBe(false)
			page:click("Main.Heroes")
			page:step(0.6)
			t.expect(screen(page)).toBe("Team")
			clean(page)
		end)

		t.it("goes from a story win back to the map, at the next stage", function()
			local page = fight("s2-03")
			t.expect(page:has("Buttons.Home")).toBe(false)
			page:click("Buttons.Map")
			page:step(0.8)
			local id, params = page:module("App/Router").current()
			t.expect(id).toBe("Stages")
			t.expect(params.stageId).toBe("s2-04")
			clean(page)
		end)

		t.it("jumps from the last world to the first in two taps", function()
			for _, device in { "desktop", "phone", "tablet" } do
				local page = Page.new({ state = "at-10-10", device = device })
				page:open("Stages", { stageId = "s10-10" })
				page:click("Place.Chapter")
				page:step(0.5)
				for id = 1, #StageData.chapters do
					t.expect(page:has("World" .. id)).toBe(true)
				end
				clean(page)
				page:click("World1")
				page:step(0.6)
				t.expect(page:has("1. REDWAKE HARBOR")).toBe(true)
				clean(page)
			end
		end)

		t.it("marks chests and locks in the list of worlds, and keeps to Hard Mode", function()
			local page = Page.new({ state = "at-5-5" })
			page:open("Stages", { stageId = "h2-01" })
			page:click("Place.Chapter")
			page:step(0.5)
			t.expect(page:has("World5.Ready")).toBe(true)
			t.expect(page:has("World1.Ready")).toBe(false)
			t.expect(page:has("World5.Next")).toBe(true)
			t.expect(page:has("Beat Chapter 5")).toBe(true)
			page:click("World3")
			page:step(0.6)
			t.expect(page:has("HARD 3-1 TAKE A NUMBER")).toBe(true)
			clean(page)
		end)

		t.it("back never shows the same screen twice", function()
			local page = Page.new({ state = "at-5-5" })
			page:open("Stages")
			page:open("Team")
			page:run(function()
				page:module("App/Router").replace("Stages", { stageId = "s2-01" })
			end)
			page:step(0.6)
			page:click("Left.Back")
			page:step(0.6)
			t.expect(screen(page)).toBe("Home")
		end)

		t.it("says what a win opened, and leads there", function()
			local stage = Ftue.opensAt("TRIALS") :: string
			local page = fight(stage)
			t.expect(page:has("NEW: COMBO TRIALS")).toBe(true)
			clean(page)
			page:click("ShowMe")
			page:step(0.8)
			t.expect(screen(page)).toBe("Trials")
		end)

		t.it("ends a chapter with a page of its own, then the rewards, then the next world", function()
			local page = fight("s2-10")
			t.expect(page:has("CHAPTER 2 COMPLETE!")).toBe(true)
			t.expect(page:has("Chapter 3: Palebell Court")).toBe(true)
			t.expect(page:has("TOP LEVEL 40")).toBe(true)
			t.expect(page:has("LINK 2 OF 10")).toBe(true)
			clean(page)
			page:click("Continue")
			page:step(3)
			t.expect(page:has("VICTORY!")).toBe(true)
			t.expect(page:has("NEXT WORLD")).toBe(true)
			clean(page)
			page:click("NEXT WORLD")
			page:step(0.8)
			t.expect(screen(page)).toBe("Stages")
			t.expect(page:has("3. PALEBELL COURT")).toBe(true)
			clean(page)
		end)

		t.it("filters and sorts pets, looks and gear", function()
			for _, device in { "desktop", "phone" } do
				local page = Page.new({ state = "everything", device = device })
				page:open("Pets")
				t.expect(page:has("Pet_star_whale") or page:has("Unknown")).toBe(true)
				page:click("Home.Show") -- only the player's own
				page:step(0.3)
				t.expect(page:has("Unknown")).toBe(false)
				page:click("Home.Sort")
				clean(page)
				page:open("Profile", { tab = "looks" })
				page:click("Profile.Show")
				page:click("Profile.Show") -- nothing left to get
				page:step(0.3)
				t.expect(page:has("YOU HAVE THEM ALL")).toBe(true)
				clean(page)
				page:open("Units")
				page:click("Bag")
				page:step(0.4)
				clean(page)
			end
		end)
	end)
end
