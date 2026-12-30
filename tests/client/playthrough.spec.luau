--!strict
-- The real client and the real server played as one game, by a bot that only taps
-- what is on screen (tests/lib/Playthrough). This is the short version: the first
-- stages, one of every mode, and what a public server hides. The whole game is
-- `lune run tools/playthrough`.

local Page = require("../../tools/ui/preview/Page")
local Playthrough = require("../lib/Playthrough")
local States = require("../../tools/ui/preview/States")

local function resume(state: string, studio: boolean): Playthrough.Bot
	local from = States.get(state)
	local bot = Playthrough.new({
		studio = studio,
		now = from.now,
		cloud = Playthrough.cloudOf(from.profile, studio),
	})
	bot.link.frame = 0.1
	bot:join()
	bot:check()
	return bot
end

local function clean(t: any, bot: Playthrough.Bot)
	t.expect(table.concat(bot:problems(), "\n")).toBe("")
end

return function(t)
	t.describe("Playthrough", function()
		t.it("a new player gets through the first stages, however they come and go", function()
			local bot = Playthrough.new({ now = States.get("first").now })
			bot.link.frame = 0.1
			bot:join()
			bot.where = "prologue"
			t.expect(bot:screen()).toBe("Battle")
			bot:fight({ stopAfter = 2 })
			bot:rejoin("in the middle of the prologue")
			t.expect(bot:screen()).toBe("Battle")
			t.expect(bot:fight({ read = true })).toBe(true)
			bot:doubleTap("Results.Buttons.Go")
			bot:home()
			bot:check()

			bot:summon(true)
			bot:rejoin("right after paying for a summon")
			t.expect(bot:profile().wallet.FREE_GEMS).toBe(0)
			t.expect(bot:profile().counters.life.values.SUMMONS_PERFORMED).toBe(10)

			local how: { [string]: string } = { ["s1-01"] = "scene", ["s1-02"] = "battle", ["s1-03"] = "double" }
			bot:story({
				to = "s1-03",
				read = function(id)
					return id == "s1-01"
				end,
				awkward = function(id)
					return how[id]
				end,
			})
			bot:grow()
			bot:collect()
			clean(t, bot)
		end)

		t.it("every mode starts, ends and pays with everything switched on", function()
			local bot = resume("at-5-5", true)
			local reached = bot:modes()
			for _, id in { "WAVES", "HARD_MODE", "TRIALS", "HERO_STORIES", "ARENA", "RAIDS", "PETS", "CODEX" } do
				t.expect(if table.find(reached, id) then id else `not {id}`).toBe(id)
			end
			clean(t, bot)
		end)

		t.it("a public server shows nothing that is switched off, whatever is tapped", function()
			local bot = resume("live-5-5", false)
			for _, start in { "", "Main.Play", "Main.Heroes", "Corner.Settings", "Small.Inbox" } do
				bot:crawl(function()
					bot:hub(start)
					if start ~= "" then
						bot:tap(start)
					end
				end, { depth = 1, same = 1, most = 40 })
			end
			clean(t, bot)
		end)

		t.it("screens opened again and again leave nothing behind", function()
			local bot = resume("at-5-5", true)
			for _, button in { "Main.Heroes", "Main.Play", "Small.Quests" } do
				bot:revisit(button, 5)
			end
			clean(t, bot)
		end)
	end)

	-- One case for each thing it found.
	t.describe("Found by the playthrough", function()
		t.it("back closes the result of a summon", function()
			local page = Page.new({ state = "rich" })
			page:open("Summon")
			page:click("Pull1")
			page:step(8)
			t.expect(page:has("Reveal.Buttons.Done")).toBe(true)
			page:run(page:module("App/Router").back)
			page:step(0.5)
			t.expect(page:has("Reveal.Buttons.Done")).toBe(false)
			t.expect((page:module("App/Router").current())).toBe("Summon")
		end)

		t.it("without gifts and events, nothing speaks of them", function()
			local page = Page.new({
				state = "live-2-5",
				edit = function(state)
					state.flags.GIFTS = false
					state.flags.EVENTS = false
				end,
			})
			page:open("Inbox")
			t.expect(string.find(table.concat(page:texts(), "\n"), "Gifts from friends") == nil).toBe(true)
			page:open("Team")
			page:click("Teams")
			page:click("Rename")
			t.expect(page:has("COMBO")).toBe(true)
			t.expect(page:has("EVENT")).toBe(false)
			local studio = Page.new({ state = "at-2-5" })
			studio:open("Team")
			studio:click("Teams")
			studio:click("Rename")
			t.expect(studio:has("EVENT")).toBe(true)
		end)

		t.it("a first win that pays four things is readable", function()
			local page = Page.new({ state = "at-2-9" })
			page:open("Stages", { stageId = "s2-10" })
			t.expect(page:has("FIRSTWIN.Amount4")).toBe(true)
			t.expect(table.concat(page:problems(), "\n")).toBe("")
		end)

		t.it("a chase that waits for two states says so in readable letters", function()
			local page = Page.new({ state = "rich" })
			page:open("Units", { unitId = "crimson_crow", tab = "kit" })
			local words = string.gsub(string.gsub(page:find("When").Text, "<[^>]+>", ""), "%s+", " ")
			t.expect(string.find(words, "high float or low float", 1, true) ~= nil).toBe(true)
			t.expect(table.concat(page:problems(), "\n")).toBe("")
		end)
	end)
end
