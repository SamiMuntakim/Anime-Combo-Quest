--!strict
-- Combo Trials: every puzzle has a saved solution that still works, Auto alone
-- isn't one from the second set on, and the rewards stay in budget.

local serde = require("@lune/serde")

local BattleSim = require("../../src/shared/BattleSim")
local Cosmetics = require("../../src/shared/Data/Cosmetics")
local Hints = require("../lib/TrialHints")
local Mobs = require("../../src/shared/Data/Mobs")
local Solutions = require("../lib/TrialSolutions")
local StageData = require("../../src/shared/Data/Stages")
local TrialFight = require("../../src/shared/Content/TrialFight")
local TrialSolver = require("../lib/TrialSolver")
local Trials = require("../../src/shared/Data/Trials")
local Units = require("../../src/shared/Data/Units")

return function(t)
	t.describe("Combo Trials", function()
		t.it("are five sets of eight, each opening later than the one before", function()
			t.expect(#Trials.sets).toBe(5)
			local story: { string } = {}
			for _, chapter in StageData.chapters do
				for _, id in chapter.stages do
					table.insert(story, id)
				end
			end
			local last = 0
			for _, set in Trials.sets do
				t.expect(#set.trials).toBe(8)
				local at = table.find(story, set.after)
				assert(at and at > last, `set {set.id} opens after {set.after}`)
				last = at
			end
			t.expect(Trials.sets[1].after).toBe("s2-02")
		end)

		t.it("have names, goals and two hints that fit, and units that exist", function()
			local names: { [string]: boolean } = {}
			for _, id in Trials.order do
				local trial = Trials.byId[id]
				assert(not names[trial.name], `{id}: {trial.name} twice`)
				names[trial.name] = true
				assert(#trial.name <= 24, `{id}: long name`)
				assert(#trial.goal.text <= 56, `{id}: long goal`)
				t.expect(#trial.hints).toBe(2)
				for _, hint in trial.hints do
					assert(#hint > 20 and #hint <= 130, `{id}: "{hint}"`)
				end
				assert(#trial.team >= 1 and #trial.team <= 4 and #trial.enemies <= 4, id)
				local seen: { [string]: boolean } = {}
				for _, unitId in trial.team do
					assert(table.find(Units.roster, unitId), `{id}: {unitId} can't be played yet`)
					assert(not seen[unitId], `{id}: {unitId} twice`)
					seen[unitId] = true
				end
				for _, enemy in trial.enemies do
					assert(Mobs.byId[enemy.id] or Units.byId[enemy.id], `{id}: {enemy.id}`)
				end
				if trial.pick ~= "MOVES" then
					assert(#trial.team > 1, `{id}: no order to pick`)
				end
			end
		end)

		-- If this fails after a balance change: `lune run tools/trial_check solve`.
		t.it("can all be solved, by the saved solutions", function()
			local broken = {}
			for _, id in Trials.order do
				local solution = Solutions[id]
				if not solution or not TrialSolver.play(Trials.byId[id], solution) then
					table.insert(broken, `{id} {Trials.byId[id].name}`)
				end
			end
			if #broken > 0 then
				error(
					`No longer solved: {table.concat(broken, ", ")}. Look for new solutions with "lune run tools/trial_check solve", or change the trial.`
				)
			end
		end)

		t.it("have second hints that were read against the solution of today", function()
			local stale = {}
			for _, id in Trials.order do
				local solution = Solutions[id]
				if Hints[id] ~= string.gsub(`{solution.order} {solution.line}`, " $", "") then
					table.insert(stale, id)
				end
			end
			if #stale > 0 then
				error(`Read the second hint of {table.concat(stale, ", ")} again, then update tests/lib/TrialHints.`)
			end
		end)

		t.it("need a thought from the second set on: Auto in the first order fails", function()
			local easy = {}
			for _, id in Trials.order do
				local trial = Trials.byId[id]
				if trial.set > 1 and TrialSolver.auto(trial, TrialFight.order(trial)) then
					table.insert(easy, `{id} {trial.name}`)
				end
			end
			if #easy > 0 then
				error(`Auto solves {table.concat(easy, ", ")}. Change the order they start in, or the goal.`)
			end
		end)

		t.it("have no luck in them", function()
			for _, id in Trials.order do
				local trial = Trials.byId[id]
				local ticket: any = TrialFight.ticket(trial, TrialFight.order(trial))
				local function play(seed: number): string
					local state = BattleSim.new(ticket.teamA, ticket.teamB, seed, ticket.options)
					local awaiting: any = nil
					local events
					local log = {}
					while state.phase ~= "ENDED" do
						events, awaiting =
							BattleSim.step(state, if awaiting then TrialFight.auto(state, awaiting) else nil)
						for _, e: any in events do
							if e.type ~= "BATTLE_START" then -- it names the seed
								table.insert(log, serde.encode("json", e))
							end
						end
					end
					return table.concat(log, " ")
				end
				local first = play(1)
				for seed = 2, 4 do
					assert(play(seed) == first, `{id} depends on the seed`)
				end
			end
		end)

		t.it("the server's verdict agrees with the solver", function()
			for _, id in Trials.order do
				local trial = Trials.byId[id]
				local solution = Solutions[id]
				local verdict = TrialFight.verdict(trial, solution.order, TrialSolver.inputs(trial, solution))
				assert(verdict.ok and verdict.solved, id)
			end
		end)

		t.it("pay 300 Gems in all, and four looks of their own", function()
			local gems, looks = 0, 0
			for _, set in Trials.sets do
				t.expect((set.each.resources :: any).FREE_GEMS).toBe(nil)
				gems += (set.all.resources :: any).FREE_GEMS
				for _, id in set.all.cosmetics or {} do
					t.expect(Cosmetics.byId[id].source).toBe("Combo Trials")
					looks += 1
				end
			end
			t.expect(gems).toBe(300)
			t.expect(looks).toBe(4)
		end)
	end)

	t.describe("The judge of a trial", function()
		local function chain(events: { any }, goal: any): any
			local judge = TrialFight.judge({ goal = goal, enemies = { {}, {} }, rounds = 1 } :: any)
			local state: any = { phase = "ACTION", sides = { B = {} }, units = { A1 = { defId = "lotus_sage" } } }
			TrialFight.watch(judge, events, state)
			return judge
		end
		local cast = { type = "ACTION_CAST", caster = "A1", slot = "SKILL" }
		local function chase(by: string, combo: number): any
			return { type = "CHASE_TRIGGERED", chaser = by, target = "B1", comboCount = combo }
		end

		t.it("counts one chain at a time, and not the enemy's", function()
			local judge = chain({
				cast,
				chase("A2", 6),
				{ type = "ACTION_CAST", caster = "B1", slot = "ATTACK" },
				chase("B2", 9),
				cast,
				chase("A2", 4),
			}, { combo = 7 })
			t.expect(judge.status).toBe("OPEN")
			t.expect(judge.best.hits).toBe(6)
			t.expect(chain({ cast, chase("A2", 7) }, { combo = 7 }).status).toBe("MET")
		end)

		t.it("wants the Shield and its owner to go in the same chain", function()
			local broken = { type = "SHIELD_BROKEN", target = "B1" }
			local function falls(id: string): any
				return { type = "UNIT_DEFEATED", unit = id }
			end
			t.expect(chain({ cast, broken, falls("B1") }, { shatter = true }).status).toBe("MET")
			t.expect(chain({ cast, broken, falls("B2") }, { shatter = true }).status).toBe("OPEN")
			t.expect(chain({ cast, broken, cast, falls("B1") }, { shatter = true }).status).toBe("OPEN")
		end)

		t.it("is lost as soon as it can't be won anymore", function()
			t.expect(chain({ cast }, { win = true, without = "SKILL" }).status).toBe("MISSED")
			t.expect(chain({ cast, chase("A2", 3) }, { win = true, without = "CHASE" }).status).toBe("MISSED")
			t.expect(chain({ { type = "UNIT_DEFEATED", unit = "A2" } }, { win = true, safe = true }).status)
				.toBe("MISSED")
			t.expect(chain({ { type = "UNIT_DEFEATED", unit = "B1" } }, { first = 2 }).status).toBe("MISSED")
		end)

		t.it("takes an order only if it is one", function()
			local trial = Trials.byId["t2-01"]
			for _, bad in { "", "123", "1123", "1235", "12345", "12a4" } do
				t.expect(TrialFight.team(trial, bad)).toBe(nil)
			end
			t.expect((TrialFight.team(trial, "4321") :: any)[1]).toBe(trial.team[4])
			t.expect(TrialFight.team(Trials.byId["t1-02"], "21")).toBe(nil) -- only the moves are free
		end)
	end)
end
