--!strict
-- The Codex on every device: each page of it, blank ones, the guide from a battle
-- and a unit card, and collecting.

local BattleHost = require("../lib/BattleHost")
local Data = require("../../src/shared/Data/Codex")
local Mobs = require("../../src/shared/Data/Mobs")
local Page = require("../../tools/ui/preview/Page")
local Pages = require("../../src/shared/Data/Codex/Pages")

-- What enemies' passives say in their own text; no tip needed.
local TOLD = { "id", "name", "text", "custom", "maxHpPct" }

local function clean(page: any, at: string?)
	local problems = table.concat(page:problems(), "\n")
	assert(problems == "", `{at or ""}: {problems}`)
end

-- Everybody met and beaten often.
local function full(state: any)
	for id, entry in Data.byId do
		state.profile.codex.beaten[id] = entry.secret
	end
end

return function(t)
	t.describe("The Codex", function()
		for _, device in { "phone", "tablet", "desktop" } do
			t.it(`opens cleanly on every tab: {device}`, function()
				for _, state in { "at-3-2", "at-10-10" } do
					local page = Page.new({ state = state, device = device })
					for _, tab in { "people", "worlds", "guide", "goals" } do
						page:open("Codex", { tab = tab })
						clean(page, `{state} {tab}`)
						page:run(page:module("App/Router").home)
						page:step(0.6)
					end
				end
			end)
		end

		t.it("shows everybody's page and secret without a word cut off", function()
			local page = Page.new({ state = "at-10-10", device = "phone", edit = full })
			for id in Data.byId do
				page:open("Codex", { tab = "people", id = id })
				t.expect(page:has(Pages[id].text)).toBe(true)
				t.expect(page:has(Pages[id].secret)).toBe(true)
				clean(page, id)
				page:run(page:module("App/Router").home)
				page:step(0.6)
			end
		end)

		t.it("keeps blank pages blank and says where to look", function()
			local page = Page.new({ state = "at-3-2" })
			page:open("Codex", { tab = "people", id = "palebell_judge" })
			t.expect(page:has("Judge Vesper")).toBe(false)
			t.expect(page:has(Pages.palebell_judge.text)).toBe(false)
			t.expect(page:has("Look in Palebell Court, at Stage 3-10.")).toBe(true)
			clean(page)
		end)

		t.it("has a tip for every trick an enemy has", function()
			local page = Page.new({ state = "at-3-2" })
			local Explain = page:module("Screens/Codex/Explain")
			local known = Explain.known()
			for _, id in Mobs.order do
				for field in Mobs.byId[id].passive or {} do
					assert(
						table.find(known, field) or table.find(TOLD, field),
						`{id} has "{field}": teach it to TIPS in Screens/Codex/Explain.luau`
					)
				end
			end
			for id in Data.byId do
				local tips = Explain.tips(id)
				assert(#tips >= 1 and #tips <= 3, `{id} has {#tips} tips`)
				for _, move in Explain.moves(id) do
					assert(#move.plain > 10, `{id}: "{move.name}" isn't explained`)
				end
			end
		end)

		t.it("explains every status there is", function()
			local page = Page.new({ state = "at-3-2" })
			local explained = page:module("Screens/Codex/Guide").STATUS
			for id in page:module("Battle/Theme").STATUS do
				assert(explained[id] or id == "TRICK", `the guide says nothing about {id}`)
			end
		end)

		t.it("shows every topic of the guide cleanly", function()
			for _, device in { "phone", "tablet" } do
				local page = Page.new({ state = "at-3-2", device = device })
				page:open("Codex", { tab = "guide" })
				for _, topic in page:module("Screens/Codex/Guide").TOPICS do
					page:click("Topic_" .. topic.id)
					page:step(2)
					clean(page, topic.id)
				end
			end
		end)

		t.it("pays for reading once", function()
			local page = Page.new({ state = "at-3-2" })
			page:open("Codex", { tab = "goals" })
			local gold = page.server.state.profile.wallet.GOLD
			page:click("Collect")
			page:step(1)
			t.expect(page.server.state.profile.codex.claimed.pages_1).toBe(true)
			t.expect(page.server.state.profile.wallet.GOLD > gold).toBe(true)
		end)

		t.it("takes the new marks off once they were seen", function()
			local page = Page.new({
				state = "at-3-2",
				edit = function(state)
					state.profile.codex.fresh = { "palebell_spirit" }
				end,
			})
			page:open("Codex", { tab = "people", id = "palebell_spirit" })
			t.expect(page:has("Page_palebell_spirit.New")).toBe(true)
			page:step(3)
			t.expect(#page.server.state.profile.codex.fresh).toBe(0)
		end)

		t.it("keeps its row below the modes before and after unlocking", function()
			for _, device in { "phone", "tablet", "desktop" } do
				local page = Page.new({ state = "at-10-10", device = device })
				page:open("Modes")
				clean(page, device)
				page:click("Modes.CODEX")
				page:step(0.6)
				t.expect(page:module("App/Router").current()).toBe("Codex")
			end
			local early = Page.new({ state = "at-2-5" })
			early:open("Modes")
			t.expect(early:has("Modes.CODEX")).toBe(true)
		end)

		t.it("explains fights from a unit card and from a paused battle", function()
			local page = Page.new({ state = "at-2-5", device = "phone" })
			page:open("Units", { unitId = "yellow_flash", tab = "kit" })
			page:step(0.6)
			page:click("HowChases")
			page:step(1)
			t.expect(page:has("HOW FIGHTS WORK")).toBe(true)
			clean(page)

			local host = BattleHost.page({ state = "midgame" })
			host:open("Battle", { stageId = "s1-05" })
			host:step(2)
			host:click("Pause")
			host:step(0.5)
			host:click("Body.Guide")
			host:step(1)
			t.expect(host:has("Topic_CHASES")).toBe(true)
			t.expect(host:has("PAUSED")).toBe(false)
			host:run(host:module("App/Router").back)
			host:step(1)
			t.expect(host:has("PAUSED")).toBe(true) -- and the battle still waits
			host:click("Resume")
			host:step(0.5)
			t.expect(host:has("PAUSED")).toBe(false)
			t.expect(#host.world.errors).toBe(0)
		end)
	end)
end
