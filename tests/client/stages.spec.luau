--!strict
-- The Stages screen: the shortest way to a fight, the map, chests, waves and
-- event stages.

local BattleHost = require("../lib/BattleHost")
local EventData = require("../../src/shared/Data/Events")
local Page = require("../../tools/ui/preview/Page")
local StageData = require("../../src/shared/Data/Stages")

local STORY: { string } = {}
for _, chapter in StageData.chapters do
	for _, stageId in chapter.stages do
		table.insert(STORY, stageId)
	end
end

return function(t)
	t.describe("The guide on the map", function()
		t.it("keeps Skip tips off the map and the stage's page", function()
			for _, device in { "desktop", "phone", "tablet" } do
				local page = Page.new({ state = "at-1-3", device = device })
				page:open("Stages")
				page:step(1)
				local skip = page:find("SkipGuide")
				local bottom = skip.AbsolutePosition.Y + skip.AbsoluteSize.Y
				t.expect(bottom <= page:find("Place").AbsolutePosition.Y).toBe(true)
				t.expect(table.concat(page:problems(), "\n")).toBe("")
				page:click("SkipGuide")
				page:click("Body.Yes")
				page:step(0.5)
				t.expect(page.server.state.profile.ftue.skipped).toBe(true)
			end
		end)

		t.it("points at the first fight in words, later only with brackets beside AUTO NEXT", function()
			for _, case in { { "new", true }, { "live-1-5", false } } do
				local page = Page.new({
					state = case[1] :: string,
					device = "phone",
					edit = function(state)
						state.profile.settings.storyScenes = false
						if case[2] then
							state.profile.ftue.step = "STAGE_1"
							state.profile.counters.life.values.SUMMONS_PERFORMED = 10
						end
					end,
				})
				page:open("Stages")
				page:step(1)
				t.expect(page:has("Guide.Ring")).toBe(true)
				t.expect(page:has("SkipGuide")).toBe(true)
				t.expect(page:has("TAP HERE")).toBe(case[2] :: boolean)
				t.expect(page:has("AutoNext")).toBe(not case[2])
			end
		end)
	end)

	local function title(stageId: string): string
		local stage = StageData.get(stageId) :: any
		return `{if stage.hard then "Hard " else ""}{stage.chapter}-{stage.index} {stage.name}`
	end
	-- `cleared` stages of the story done with three stars each.
	local function player(cleared: number): (any) -> ()
		return function(state: any)
			local p = state.profile
			p.settings.storyScenes = false -- tests/client/story
			p.story.stars, p.ftue.seen = {}, {}
			for i = 1, cleared do
				p.story.stars[STORY[i]] = 3
			end
			if cleared < 10 then
				p.waves.best, p.waves.checkpoint, p.waves.run = 0, 0, 0
			end
		end
	end

	t.describe("Stages", function()
		t.it("PLAY then STORY then FIGHT starts the next useful stage", function()
			for _, case in { { 0, "s1-01" }, { 4, "s1-05" }, { 10, "s2-01" } } do
				local page, host = BattleHost.page({ state = "midgame", edit = player(case[1] :: number) })
				page:click("Main.Play")
				page:step(0.5)
				page:click("Modes.STORY")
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
			t.expect(page:has(`Clear {title("s1-06")} first.`)).toBe(true)
			t.expect(#host.tickets).toBe(0)
			t.expect(page:has("Repeat")).toBe(false)
		end)

		t.it("goes from one world to the next and back", function()
			local page = BattleHost.page({ state = "midgame", edit = player(10) })
			page:open("Stages")
			t.expect(page:has("2. DUSKVEIL VILLAGE")).toBe(true)
			page:click("LastWorld")
			page:step(0.5)
			t.expect(page:has("1. REDWAKE HARBOR")).toBe(true)
			t.expect(page:has(string.upper(title("s1-10")))).toBe(true)
			page:click("NextWorld")
			page:step(0.5)
			t.expect(page:has(string.upper(title("s2-01")))).toBe(true)
			-- A world that isn't open yet can be looked at, but not fought in.
			local host
			page, host = BattleHost.page({ state = "midgame", edit = player(4) })
			page:open("Stages", { stageId = "s2-01" })
			page:click("Fight")
			page:step(0.5)
			t.expect(page:has(`Clear {title("s1-10")} first.`)).toBe(true)
			t.expect(#host.tickets).toBe(0)
		end)

		t.it("Hard Mode unlocks in chapter 2, with stars and chests of its own", function()
			local page = BattleHost.page({ state = "midgame", edit = player(5) })
			page:open("Stages")
			t.expect(page:has("Hard")).toBe(true)
			local host
			page, host = BattleHost.page({ state = "midgame", edit = player(14) })
			page:open("Stages", { stageId = "s1-01" })
			page:click("Hard")
			page:step(0.5)
			t.expect(page:has(string.upper(title("h1-01")))).toBe(true)
			t.expect(page:has("0/30")).toBe(true)
			page:click("Fight")
			page:step(1)
			t.expect(host.tickets[1].stageId).toBe("h1-01")
			page = BattleHost.page({
				state = "midgame",
				edit = function(state: any)
					state.flags.HARD_MODE = false
				end,
			})
			page:open("Stages", { stageId = "h1-01" })
			t.expect(page:has("Hard")).toBe(false)
			t.expect(page:has("Fight")).toBe(true)
			t.expect(#page.world.errors).toBe(0)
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
			page:click("Start")
			t.expect(page:has("From11")).toBe(true)
			page:click("From1")
			page:click("Fight")
			page:step(1)
			t.expect(host.tickets[1].stageId).toBe("wave-1")
		end)

		t.it("deep waves say where they are, their rule and their prizes", function()
			for _, device in { "desktop", "phone" } do
				local page = BattleHost.page({
					state = "rich",
					device = device,
					edit = function(state: any)
						state.profile.waves.best, state.profile.waves.checkpoint = 99, 90
					end,
				})
				page:open("Stages", { stageId = "wave-91" })
				page:step(0.6)
				local stage = StageData.wave(91) :: any
				t.expect(page:has(`{stage.field.name}: {stage.field.text}`)).toBe(true)
				t.expect(page:has(`{stage.modifier.name}: {stage.modifier.text}`)).toBe(true)
				t.expect(page:has("Goal100.Place")).toBe(true)
				t.expect(page:has("Goal100.Prize_loaf_cat")).toBe(true)
				t.expect(page:has("Goal100.Prize_title_wave_hundred")).toBe(true)
				t.expect(table.concat(page:problems(), "\n")).toBe("")
			end
		end)

		t.it("waves stay hidden until they are near, then say how to open them", function()
			local page = BattleHost.page({ state = "midgame", edit = player(3) })
			page:open("Stages")
			t.expect(page:has("waves")).toBe(false)
			page = BattleHost.page({ state = "midgame", edit = player(9) })
			page:open("Stages")
			page:click("waves")
			t.expect(page:has(`Beat {title("s1-10")} to open them.`)).toBe(true)
			t.expect(page:has("LOCKED")).toBe(true)
		end)

		t.it("event stages show only while an event runs, and can be fought", function()
			local event = EventData.list[1]
			local page, host = BattleHost.page({ state = "everything", now = event.startsAt })
			page:open("Stages", { stageId = "event-1" })
			t.expect(page:has(string.upper(event.name))).toBe(true)
			page:click("Fight")
			page:step(1)
			t.expect(host.tickets[1].stageId).toBe("event-1")
			page = BattleHost.page({
				state = "everything",
				now = event.startsAt,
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

		t.it("a new stage and the waves offer AUTO NEXT instead", function()
			local page, host = BattleHost.page({ state = "midgame", edit = player(4) })
			page:open("Stages", { stageId = "s1-05" })
			t.expect(page:has("Repeat")).toBe(false)
			t.expect(table.concat(page:problems(), "\n")).toBe("")
			page:click("AutoNext")
			page:step(2)
			t.expect(page:has("STOP") or page:has("Scene.Tap")).toBe(true)
			-- Not on the very first stage: the guide points at FIGHT there.
			page = BattleHost.page({ state = "midgame", edit = player(0) })
			page:open("Stages", { stageId = "s1-01" })
			t.expect(page:has("AutoNext")).toBe(false)
			t.expect(#host.tickets <= 1).toBe(true)
		end)
	end)
end
