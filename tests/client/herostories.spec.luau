--!strict
-- The Hero Stories screen, its scenes and its battles: the real client against the
-- server's real rules and replays (tests/lib/BattleHost).

local BattleHost = require("../lib/BattleHost")
local Data = require("../../src/shared/Data/HeroStories")
local Page = require("../../tools/ui/preview/Page")
local Units = require("../../src/shared/Data/Units")

return function(t)
	local function start(device: string?, edit: ((p: any) -> ())?): Page.Page
		local page = BattleHost.page({
			state = "midgame",
			device = device,
			edit = function(state: any)
				local p = state.profile
				p.story.stars["s2-04"] = 3
				p.story.stars["s2-05"] = 3
				p.story.stars["s2-06"] = 3
				p.story.scene = 1000 -- the chapters' scenes are another test's
				p.settings.autoBattle = true
				if edit then
					edit(p)
				end
			end,
		} :: any)
		page:step(1)
		return page
	end

	local function open(hero: string?, device: string?, edit: ((p: any) -> ())?): Page.Page
		local page = start(device, edit)
		assert(page:open("HeroStories", { hero = hero }), "the Hero Stories screen didn't open")
		page:step(0.6)
		return page
	end

	local function clean(page: Page.Page)
		t.expect(table.concat(page.world.errors, "\n")).toBe("")
		t.expect(table.concat(page:problems(), "\n")).toBe("")
	end

	local function own(...: string): (p: any) -> ()
		local heroes = { ... }
		return function(p: any)
			for _, hero in heroes do
				p.roster[hero] = p.roster[hero] or table.clone(p.roster[next(p.roster) :: string])
			end
		end
	end

	-- Until the results, or the scene in front of them.
	local function fight(page: Page.Page)
		if not page:module("Screens/Battle/Rig").skip then
			page:click("Speed")
			page:click("Skip")
		end
		for _ = 1, 150 do
			page:step(0.5)
			if page:has("Results") or page:has("Scene.Skip") then
				return
			end
		end
		error("the battle never ended")
	end

	t.describe("Hero Stories screen", function()
		t.it("shows the gallery and every hero cleanly on every device", function()
			for _, device in { "desktop", "phone", "tablet" } do
				local page = open(nil, device, function(p)
					own("gale_ronin", "jade_empress")(p)
					p.heroStories.won = { gale_ronin = 3, jade_empress = 1, black_wolf = 1 }
				end)
				t.expect(page:has(`1 / {#Data.order} FINISHED`)).toBe(true)
				clean(page)
				for i, hero in Data.order do
					if device == "phone" or i % 5 == 1 then
						page:open("HeroStories", { hero = hero })
						page:step(0.4)
						t.expect(page:has(Data.byId[hero].bio)).toBe(true)
						clean(page)
					end
				end
			end
		end)

		t.it("walks from hero to hero, and back to the gallery", function()
			local page = open()
			page:click("Hero_gale_ronin.Open")
			page:step(0.5)
			t.expect(page:has(Data.byId.gale_ronin.bio)).toBe(true)
			page:click("Before") -- around the corner
			page:step(0.5)
			local last = Data.order[#Data.order]
			t.expect(page:has(Data.byId[last].bio)).toBe(true)
			page:click("After")
			page:step(0.5)
			t.expect(page:has(Data.byId.gale_ronin.bio)).toBe(true)
			page:run(page:module("App/Router").back)
			page:step(0.5)
			t.expect(page:has("Hero_gale_ronin")).toBe(true)
			clean(page)
		end)

		t.it("says what is missing, explains the fight and the lent heroes", function()
			local page = open("gale_ronin", nil, function(p)
				p.roster.gale_ronin = nil
			end)
			t.expect(page:has("Episode1.Start")).toBe(true)
			t.expect(page:has("Episode2.Start")).toBe(false)
			t.expect(page:has("Opens once Gale Ronin has joined you.")).toBe(true)
			page:click("Episode1.Rule")
			page:step(0.4)
			t.expect(page:has("IN THIS FIGHT")).toBe(true)
			clean(page)
			page:click("Tip.Catcher")
			page:step(0.3)
			page:click("Episode1.Friend_iron_monk")
			page:step(0.6)
			t.expect(page:has("Part_PASSIVE")).toBe(true)
			clean(page)
		end)

		t.it("shows a won episode's scenes again", function()
			local page = open("black_wolf", nil, function(p)
				p.heroStories.won = { black_wolf = 1 }
			end)
			page:click("Episode1.Watch")
			page:step(1)
			t.expect(page:has(string.upper(Units.byId.black_wolf.name)) or page:has("Scene.Skip")).toBe(true)
			page:click("Scene.Skip")
			page:step(0.6)
			t.expect(page:has("Scene.Skip")).toBe(false)
			clean(page)
		end)

		t.it("every line of every story fits on a phone", function()
			local page = open("gale_ronin", "phone")
			for _, hero in Data.order do
				for _, episode in Data.byId[hero].episodes do
					for part, lines in { a = episode.before, b = episode.after, c = episode.epilogue or {} } do
						if #lines == 0 then
							continue
						end
						page:run(function()
							page:module("App/Story").replay(lines)
						end)
						for i, line in lines do
							-- Wait for the whole line: a tap could already be for the next one.
							for _ = 1, 30 do
								page:step(0.2)
								local words = page:find("Words.Text")
								if words and words.Text == line.text and words.MaxVisibleGraphemes == -1 then
									break
								end
							end
							page:step(0.4) -- a tap right after the last letter doesn't count
							assert(page:has(line.text), `{hero} {episode.index} {part} {i} isn't there`)
							local problems = table.concat(page:problems(), "\n")
							assert(problems == "", `{hero} {episode.index} {part} {i}: {problems}`)
							page:click("Scene.Tap")
						end
						page:step(0.5)
					end
				end
			end
			clean(page)
		end)

		t.it("stays shut before Stage 2-6 and when it is switched off", function()
			local page = BattleHost.page({ state = "midgame" })
			page:step(1)
			t.expect(page:open("HeroStories")).toBe(false)
			page = start()
			t.expect(page:module("Screens").canOpen("HeroStories")).toBe(true)
			page.server.state.flags.HERO_STORIES = false
			page:run(function()
				page:module("App/Store").session.flags.HERO_STORIES = false
			end)
			t.expect(page:open("HeroStories")).toBe(false)
			page:open("Units", { unitId = "gale_ronin" })
			page:step(0.6)
			t.expect(page:has("Card.HeroStory")).toBe(false)
		end)

		t.it("is two taps away from the Stages screen, and one from the hero's page in Units", function()
			for _, device in { "desktop", "phone" } do
				local page = start(device)
				page:open("Stages")
				page:step(0.6)
				clean(page)
				page:click("TabRow.Modes")
				page:step(0.6)
				page:click("HERO_STORIES")
				page:step(0.6)
				t.expect(page:has("Hero_gale_ronin")).toBe(true)
				page:open("Units", { unitId = "gale_ronin" })
				page:step(0.6)
				clean(page)
				page:click("Card.HeroStory")
				page:step(0.6)
				t.expect(page:has(Data.byId.gale_ronin.bio)).toBe(true)
				clean(page)
			end
		end)
	end)

	t.describe("Hero Stories battle", function()
		t.it("scene, fight, scene, pay, and on to the next; a scene plays once a visit", function()
			local page = open("gale_ronin", nil, own("gale_ronin"))
			local episode = Data.byId.gale_ronin.episodes[1]
			local gold = page.server.state.profile.wallet.GOLD
			page:click("Episode1.Start")
			page:step(1)
			t.expect(page:has("Scene.Skip")).toBe(true)
			clean(page)
			page:click("Scene.Skip")
			page:step(2)
			clean(page)
			fight(page)
			for _ = 1, 12 do -- Auto may lose
				if page:has("Scene.Skip") then
					break
				end
				page:step(3)
				clean(page)
				t.expect(page.server.state.profile.wallet.GOLD).toBe(gold)
				page:click("Retry")
				page:step(1)
				t.expect(page:has("Scene.Skip")).toBe(false)
				fight(page)
			end
			page:click("Scene.Skip")
			page:step(3)
			t.expect(page:has("VICTORY!") and page:has(string.upper(episode.name))).toBe(true)
			t.expect(page.server.state.profile.wallet.GOLD).toBe(gold + 300)
			t.expect(page.server.state.profile.heroStories.won.gale_ronin).toBe(1)
			clean(page)
			page:click("Next")
			page:step(1)
			t.expect(page:has("Scene.Skip")).toBe(true) -- the second episode begins
			clean(page)
		end)

		t.it("ends a story on a phone with the title", function()
			local hero = "orange_fox_ninja"
			local page = open(hero, "phone", function(p)
				own(hero)(p)
				p.heroStories.won = { [hero] = 2 }
			end)
			page:click("Episode3.Start")
			page:step(1)
			page:click("Scene.Skip")
			page:step(2)
			fight(page)
			for _ = 1, 15 do
				if page:has("Scene.Skip") then
					break
				end
				page:step(3)
				page:click("Retry")
				page:step(1)
				fight(page)
			end
			page:click("Scene.Skip")
			page:step(3)
			t.expect(page:has("VICTORY!")).toBe(true)
			t.expect(page:has("Next")).toBe(false)
			assert(page.server.state.profile.cosmetics.title_story_orange_fox_ninja, "no title")
			clean(page)
		end)

		t.it("skips the scenes for players who switched them off", function()
			local page = open("black_wolf", nil, function(p)
				p.settings.storyScenes = false
			end)
			page:click("Episode1.Start")
			page:step(2)
			t.expect(page:has("Scene.Skip")).toBe(false)
			fight(page)
			t.expect(page:has("Results")).toBe(true)
			clean(page)
		end)
	end)
end
