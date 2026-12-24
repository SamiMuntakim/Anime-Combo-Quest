--!strict
-- The Codex's pages: nobody is missing, the texts fit, and reading pays a little.

local Cosmetics = require("../../src/shared/Data/Cosmetics")
local Data = require("../../src/shared/Data/Codex")
local Mobs = require("../../src/shared/Data/Mobs")
local Pages = require("../../src/shared/Data/Codex/Pages")
local Raids = require("../../src/shared/Data/Raids")
local SceneRules = require("../lib/SceneRules")
local Stages = require("../../src/shared/Data/Stages")

local LINE = 110 -- letters; more doesn't fit on a phone
local TALE = 230

-- Everybody the player can meet who needs a page.
local function everybody(): { string }
	local out = table.clone(Mobs.order)
	for id in Raids.bosses do
		table.insert(out, id)
	end
	for id in Raids.helpers do
		table.insert(out, id)
	end
	return out
end

return function(t)
	t.describe("Codex pages", function()
		t.it("has one for every enemy, boss and raid", function()
			for _, id in everybody() do
				assert(Pages[id], `{id} has no page: write one in src/shared/Data/Codex/Pages.luau`)
				assert(Data.byId[id], `{id} is on no world's list: is it in a story stage?`)
			end
		end)

		t.it("has none for somebody who doesn't exist", function()
			local real = {}
			for _, id in everybody() do
				real[id] = true
			end
			for id in Pages do
				assert(real[id], `{id} has a page, but nobody has that id`)
			end
		end)

		t.it("says something short, clean and its own about everybody", function()
			local said: { [string]: string } = {}
			for id, page in Pages do
				for part, text in { text = page.text, secret = page.secret } do
					local at = `{id}.{part}`
					assert(#text >= 15, `{at} is empty or too short`)
					assert(#text <= LINE, `{at} has {#text} letters, {LINE} fit`)
					assert(string.find(text, "[%.!%?\"']$"), `{at} has no end: {text}`)
					assert(not said[text], `{at} says the same as {said[text]}`)
					said[text] = at
					SceneRules.clean(at, text)
				end
			end
		end)

		t.it("can be found where it says", function()
			for id, entry in Data.byId do
				if entry.world == Data.RAIDS then
					continue
				end
				t.expect(#entry.stages > 0).toBe(true)
				for _, stageId in entry.stages do
					local there = false
					for _, enemy in (Stages.get(stageId) :: any).enemies do
						there = there or enemy.unitId == id
					end
					assert(there, `{id} isn't in {stageId}`)
				end
				t.expect(entry.facts > 0 and entry.facts < entry.secret).toBe(true)
			end
		end)

		t.it("tells the story of every world in three parts", function()
			t.expect(#Data.tales).toBe(#Stages.chapters)
			for world, tale in Data.tales do
				for part, text in tale :: any do
					local at = `world {world}, {part}`
					assert(#text >= 30 and #text <= TALE, `{at} has {#text} letters`)
					SceneRules.clean(at, text)
				end
			end
		end)
	end)

	t.describe("Codex goals", function()
		t.it("pay Gold, titles and frames, never Gems", function()
			local gold = 0
			for _, goal in Data.goals do
				t.expect(goal.reward.currencies).toBe(nil)
				for name, amount in goal.reward.resources or {} do
					t.expect(name).toBe("GOLD")
					gold += amount
				end
				for _, id in goal.reward.cosmetics or {} do
					t.expect((Cosmetics.byId[id] :: any).source).toBe("Codex")
				end
			end
			-- About what two worlds' first wins pay, for the whole book.
			assert(gold <= 20000, `the goals pay {gold} Gold`)
		end)

		t.it("can all be reached", function()
			for _, goal in Data.goals do
				local most = if goal.world then #Data.worlds[goal.world] else Data.total
				assert(goal.count >= 1 and goal.count <= most, `{goal.id} wants {goal.count} of {most}`)
				t.expect(Data.goalById[goal.id]).toBe(goal)
			end
		end)
	end)
end
