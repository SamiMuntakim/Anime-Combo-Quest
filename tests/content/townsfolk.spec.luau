--!strict
-- The townsfolk's texts, errands and places on the plaza (docs/01-gameplay/townsfolk.md).

local Autoplay = require("../lib/Autoplay")
local Cosmetics = require("../../src/shared/Data/Cosmetics")
local Counters = require("../../src/shared/Meta/Counters")
local Economy = require("../../src/shared/Data/Economy")
local Errands = require("../../src/shared/Meta/Errands")
local Fixtures = require("../lib/MetaFixtures")
local Flags = require("../../src/shared/Meta/Flags")
local Ftue = require("../../src/shared/Meta/Domains/Ftue")
local Ladder = require("../lib/Ladder")
local Profile = require("../../src/shared/Meta/Profile")
local Replay = require("../../src/shared/Meta/Replay")
local SceneRules = require("../lib/SceneRules")
local Snapshot = require("../../src/shared/Content/Snapshot")
local StageData = require("../../src/shared/Data/Stages")
local Townsfolk = require("../../src/shared/Data/Townsfolk")

local STORY = {}
for _, chapter in StageData.chapters do
	for _, id in chapter.stages do
		STORY[id] = chapter.id * 100 + (StageData.get(id) :: any).index
	end
end

local function goalStage(errand: any): string?
	return if errand.goal.win then errand.goal.win.stage else nil
end

-- A team that has what the errand asks for: the starters, someone of LIGHT or FIRE, or
-- summoned units for a long chain.
local function teamFor(win: any): { string }
	local team = table.clone(if win.combo then Fixtures.TEAM else Profile.STARTERS) :: { string }
	if win.element == "LIGHT" then
		team[1] = "yellow_flash"
	elseif win.element == "FIRE" then
		team[1] = "shrine_tyrant"
	end
	return team
end

-- How many of 12 battles on Auto count, for a team as strong as the errand's stage asks.
local function counted(errand: any): number
	local win = errand.goal.win
	local opened = StageData.get(errand.after) :: any
	local stage = StageData.get(win.stage or errand.after) :: any
	local team = teamFor(win)
	local ready = Ladder.team(team, Ladder.stepFor(team, opened.power))
	local found = 0
	for seed = 1, 12 do
		local ticket: any = {
			battleId = "x",
			stageId = stage.id,
			teamA = ready,
			teamB = Snapshot.enemies(stage),
			seed = seed * 7919,
			options = { opener = "A", manual = { A = true }, field = stage.field },
		}
		local result: any = Replay.run(ticket, Autoplay(ticket))
		assert(result.ok, result.err)
		result.stageId, result.team = stage.id, team
		found += if result.won and Errands.counts(win, result) then 1 else 0
	end
	return found
end

return function(t)
	t.describe("Townsfolk", function()
		t.it("say short, clean lines in the voice of the story", function()
			for _, id in Townsfolk.order do
				local person = Townsfolk.byId[id]
				local function check(at: string, lines: any, least: number)
					assert(#lines >= least and #lines <= 5, `{id} {at}: {#lines} lines`)
					for i, line in lines do
						SceneRules.line(`{id} {at}, line {i}`, line)
					end
				end
				for i, line in person.idle do
					check(`idle {i}`, line, 1)
				end
				for _, talk in person.talks do
					check(`talk {talk.after}`, talk.lines, 2)
				end
				for _, errand in person.errands do
					check(`{errand.id} ask`, errand.ask, 2)
					check(`{errand.id} thanks`, errand.thanks, 2)
					SceneRules.clean(errand.id, errand.text)
					assert(#errand.text <= 64, `{errand.id}: the task is {#errand.text} letters, most is 64`)
				end
				assert(#person.idle >= 3, `{id}: too little to say in between`)
				assert(#person.role <= 32, `{id}: the role is too long`)
				SceneRules.clean(id, `{person.name} {person.role} {person.title.name} {person.title.text}`)
			end
		end)

		t.it("have something new to say after every chapter, in story order", function()
			local after: { [string]: number } = {}
			for _, id in Townsfolk.order do
				local person = Townsfolk.byId[id]
				t.expect(person.talks[1].after).toBe(person.after) -- they introduce themselves
				local last = 0
				for _, talk in person.talks do
					assert(talk.mark > last, `{id}: talks are out of order at {talk.after}`)
					last = talk.mark
					after[talk.after] = (after[talk.after] or 0) + 1
				end
			end
			for _, chapter in StageData.chapters do
				local boss = chapter.stages[#chapter.stages]
				assert((after[boss] or 0) >= 2, `after {boss} only {after[boss] or 0} have something new`)
			end
		end)

		t.it("only let people talk who live here by then", function()
			for _, id in Townsfolk.order do
				local person = Townsfolk.byId[id]
				local function present(at: string, after: string, lines: any)
					for _, line in lines do
						for _, other in Townsfolk.order do
							local who = Townsfolk.byId[other]
							if who.unit == line.who then
								assert(STORY[who.after] <= STORY[after], `{id} {at}: {who.name} isn't here yet`)
							end
						end
					end
				end
				for _, talk in person.talks do
					present(`talk {talk.after}`, talk.after, talk.lines)
				end
				for _, errand in person.errands do
					present(errand.id, errand.after, errand.ask)
					present(errand.id, errand.after, errand.thanks)
				end
			end
		end)

		t.it("give around 40 errands in chains that end with a title", function()
			local count = 0
			for _, id in Townsfolk.order do
				local person = Townsfolk.byId[id]
				assert(#person.errands >= 3, `{id}: a chain has 3 errands or more`)
				local last = STORY[person.after]
				for i, errand in person.errands do
					count += 1
					assert(string.match(errand.id, `^errand_{id}_%d$`), errand.id)
					assert(STORY[errand.after] and STORY[errand.after] >= last, `{errand.id}: opens too early`)
					last = STORY[errand.after]
					local title = errand.reward.cosmetics
					t.expect(title ~= nil).toBe(i == #person.errands)
				end
				local final = person.errands[#person.errands]
				assert(not final.flag, `{id}: the last errand can't be skipped, it has the title`)
				t.expect(Cosmetics.byId[person.title.id].kind).toBe("TITLE")
			end
			assert(count >= 38 and count <= 46, `{count} errands`)
		end)

		t.it("send people only to what is open by then", function()
			for id, errand in Townsfolk.errands do
				local goal: any = errand.goal
				local kinds = 0
				for _, key in { "count", "best", "win" } do
					kinds += if goal[key] then 1 else 0
				end
				t.expect(kinds).toBe(1)
				assert(goal.target >= 1, id)
				assert(not errand.flag or Flags.list[errand.flag], `{id}: no flag {errand.flag}`)
				-- Adding up a counter that keeps the best value makes no sense.
				assert(not goal.count or not Counters.MAX[goal.count], `{id}: use best for {goal.count}`)
				local stageId = goalStage(errand)
				if stageId then
					local stage = StageData.get(stageId) :: any
					assert(stage, `{id}: no stage {stageId}`)
					if stage.hard then
						assert(errand.flag == "HARD_MODE", id)
						-- Only a first stage: nobody has to climb Hard Mode for an errand.
						t.expect(stage.index).toBe(1)
						local boss = StageData.chapters[stage.chapter].stages[10]
						assert(STORY[boss] <= STORY[errand.after], `{id}: {stageId} is closed`)
					else
						assert(STORY[stageId] <= STORY[errand.after], `{id}: {stageId} may not be won yet`)
						assert(string.find(errand.text, `{stage.chapter}-{stage.index}`, 1, true), id)
					end
					assert(string.find(errand.text, stage.name, 1, true), `{id}: the text should say {stage.name}`)
				end
				local needs = ({
					WAVES_CLEARED = "WAVES",
					BEST_WAVE = "WAVES",
					TRIAL_WINS = "TRIALS",
					HERO_STORIES = "HERO_STORIES",
					GEAR_UPGRADED = "GEAR_UPGRADE",
					UNITS_AWAKENED = "AWAKEN",
				} :: any)[goal.count or goal.best or ""]
				if needs then
					local opens = Ftue.opensAt(needs) :: string
					assert(STORY[opens] <= STORY[errand.after], `{id}: {needs} opens after {opens}`)
				end
			end
		end)

		t.it("ask for battles that a team of that chapter really wins, even on Auto", function()
			for id, errand in Townsfolk.errands do
				if errand.goal.win then
					local found = counted(errand)
					assert(found >= 2, `{id}: only {found} of 12 battles count`)
				end
			end
		end)

		t.it("pay modestly, and never gems", function()
			local sum: { [string]: number } = {}
			for id, errand in Townsfolk.errands do
				for resource, amount in errand.reward.resources :: any do
					assert(table.find(Economy.RESOURCES, resource) and amount % 1 == 0, `{id}: {resource}`)
					sum[resource] = (sum[resource] or 0) + amount
				end
				assert(errand.reward.resources and errand.reward.resources.GOLD <= 3000, id)
			end
			t.expect(sum.FREE_GEMS).toBe(nil)
			t.expect(sum.PAID_GEMS).toBe(nil)
			t.expect(sum.SUMMON_POINTS).toBe(nil)
			-- Against what a free player has by the end of chapter 10 (currency-and-sinks.md).
			assert(sum.GOLD <= 60000, `{sum.GOLD} Gold`)
			assert(sum.UNIT_XP <= 15000, `{sum.UNIT_XP} XP`)
			assert(sum.AWAKEN_MAT <= 150, `{sum.AWAKEN_MAT} Shards`)
			assert(sum.GEAR_ORE <= 500, `{sum.GEAR_ORE} Ore`)
		end)
	end)
end
