--!strict
-- Tide Surgeon: stitches that a team's chases use up, a Shield made of a stripped buff, and
-- the Lifeline that takes the blow which would have knocked somebody out.

local BattleSim = require("../../src/shared/BattleSim")
local F = require("../lib/Fixtures")
local Snapshot = require("../../src/shared/Content/Snapshot")

local function surgeon(): any
	local unit = Snapshot.unit("tide_surgeon") :: any
	unit.stats = { hp = 10000, atk = 1000, def = 0, critRate = 0, critDmg = 1.5 }
	unit.element = "WIND"
	return unit
end

-- An ally whose attack or chase does `effects`.
local function ally(fields: { [string]: any }?): any
	return F.unit(fields)
end

local function start(teamA: any, teamB: any): any
	local state = BattleSim.new(teamA, teamB, 1, { manual = { A = true } })
	F.stepUntilAwaiting(state, "A1")
	return state
end

local function act(state: any, slot: string, targetId: string?): { any }
	return (BattleSim.step(state, { slot = slot, targetId = targetId } :: any))
end

local STRONG = { stats = { atk = 50000 } }

return function(t)
	t.describe("Tide Surgeon", function()
		t.it("Operating Tide cleanses, heals 190% and holds 2 stitches until his 3rd turn", function()
			local state = start({ surgeon(), ally() }, F.dummies(1))
			local a1, a2 = state.units.A1, state.units.A2
			a2.hp = 50000
			a2.statuses.BURN = { id = "BURN", duration = 2, stacks = 1, value = 1 }
			local events = act(state, "SKILL", "A2")
			t.expect(a2.hp).toBe(51900)
			t.expect(a2.statuses.BURN).toBe(nil)
			t.expect(a1.statuses.TIDE.stacks).toBe(2)
			t.expect(#F.ofType(events, "STATUS_SPENT")).toBe(0)
			for turn = 1, 3 do
				F.stepUntilAwaiting(state, "A1")
				t.expect(a1.statuses.TIDE ~= nil).toBe(turn < 3)
				t.expect(a1.cooldowns.SKILL).toBe(4 - turn)
				act(state, "ATTACK", "B1")
			end
		end)

		local function chainTeam(): any
			local launch =
				F.move("ATTACK", { effects = { { op = "DAMAGE", mult = 1 }, { op = "COMBO", state = "KNOCKBACK" } } })
			local follow = F.move("CHASE", { triggers = { "LOW_FLOAT" } })
			return { ally({ kit = { ATTACK = launch } }), surgeon(), ally({ kit = { CHASE = follow } }) }
		end

		t.it("Stitch in Time: each chase of the team uses one stitch, his own too", function()
			local state = start(chainTeam(), F.dummies(1))
			local a2 = state.units.A2
			a2.statuses.TIDE = { id = "TIDE", duration = 3, stacks = 2, value = 0 }
			state.units.A1.hp, state.units.A3.hp = 50000, 50500
			local events = act(state, "ATTACK", "B1")
			t.expect(#F.ofType(events, "CHASE_TRIGGERED")).toBe(2)
			local spent = F.ofType(events, "STATUS_SPENT")
			t.expect(#spent).toBe(2)
			t.expect(spent[2].stacks).toBe(0)
			t.expect(a2.statuses.TIDE).toBe(nil)
			-- The weakest is looked up again after every chase.
			t.expect(state.units.A1.hp).toBe(51200)
			t.expect(state.units.A3.hp).toBe(51700)
		end)

		t.it("a stitch is kept while everybody is at full HP", function()
			local state = start(chainTeam(), F.dummies(1))
			state.units.A2.statuses.TIDE = { id = "TIDE", duration = 3, stacks = 2, value = 0 }
			t.expect(#F.ofType(act(state, "ATTACK", "B1"), "STATUS_SPENT")).toBe(0)
			t.expect(state.units.A2.statuses.TIDE.stacks).toBe(2)
		end)

		t.it("Fine Incision strips a buff and shields only during the Tide, and only if there was one", function()
			for _, case in { { tide = true, buff = true }, { tide = true }, { buff = true } } :: { any } do
				local state = start({ surgeon(), ally() }, F.dummies(1))
				local a2, b1 = state.units.A2, state.units.B1
				a2.hp = 1000
				if case.tide then
					state.units.A1.statuses.TIDE = { id = "TIDE", duration = 3, stacks = 2, value = 0 }
				end
				if case.buff then
					b1.statuses.ATTACK_UP = { id = "ATTACK_UP", duration = 2, stacks = 1, value = 0 }
				end
				act(state, "ATTACK", "B1")
				local both = case.tide and case.buff
				t.expect(b1.statuses.ATTACK_UP ~= nil).toBe(case.buff == true and not both)
				t.expect(if a2.statuses.SHIELD then a2.statuses.SHIELD.value else 0).toBe(if both then 600 else 0)
			end
		end)

		-- He ties the weakest, A2, before anybody is healed.
		local function tied(enemy: any): any
			local state = start({ surgeon(), ally(), ally() }, { enemy })
			state.units.A1.cooldowns.ULT = 0
			state.units.A2.hp = 500
			local events = act(state, "ULT")
			t.expect(state.units.A2.hp).toBe(2000)
			t.expect(state.units.A2.statuses.LIFELINE.sourceId).toBe("A1")
			t.expect(state.units.A3.statuses.LIFELINE).toBe(nil)
			t.expect(#F.ofType(events, "HEAL_APPLIED")).toBe(3)
			state.options.focus = { B = "A2" }
			return state
		end

		t.it("Second Opinion: the rock takes one lethal hit, and later hits of the move still land", function()
			local state = tied(F.unit(STRONG))
			local events = BattleSim.step(state)
			local saved = F.ofType(events, "ALLY_RESCUED")
			t.expect(#saved).toBe(1)
			t.expect(saved[1].by).toBe("A1")
			t.expect(state.units.A2.hp).toBe(2000)
			t.expect(state.units.A2.statuses.LIFELINE).toBe(nil)

			local twice = F.unit({ stats = { atk = 50000 }, kit = { ATTACK = F.move("ATTACK", { hits = 2 }) } })
			twice.kit.SKILL, twice.kit.ULT = nil, nil
			state = tied(twice)
			events = BattleSim.step(state)
			t.expect(#F.ofType(events, "ALLY_RESCUED")).toBe(1)
			t.expect(state.units.A2.alive).toBe(false)
		end)

		t.it("a hit that wouldn't knock the patient out leaves the Lifeline alone", function()
			local state = tied(F.unit())
			BattleSim.step(state)
			t.expect(state.units.A2.hp).toBe(1900)
			t.expect(state.units.A2.statuses.LIFELINE ~= nil).toBe(true)
		end)

		t.it("it lasts to the end of the next round and can't be dispelled", function()
			local strip = F.move("ATTACK", { effects = { { op = "DISPEL", count = 9 } } })
			local enemy = F.unit({ kit = { ATTACK = strip } })
			enemy.kit.SKILL, enemy.kit.ULT = nil, nil
			local state = tied(enemy)
			while state.round < 3 do
				t.expect(state.units.A2.statuses.LIFELINE ~= nil).toBe(true)
				local events, awaiting = BattleSim.step(state)
				if awaiting then
					events = act(state, "ATTACK", "B1")
				end
				t.expect(#F.ofType(events, "ALLY_RESCUED")).toBe(0)
			end
			t.expect(state.units.A2.statuses.LIFELINE).toBe(nil)
		end)

		t.it("it ends when he falls, and doesn't stop Burn", function()
			local state = tied(F.unit(STRONG))
			state.options.focus = { B = "A1" }
			local events = BattleSim.step(state)
			t.expect(state.units.A1.alive).toBe(false)
			t.expect(#F.ofType(events, "STATUS_EXPIRED")).toBe(1)
			t.expect(state.units.A2.statuses.LIFELINE).toBe(nil)

			state = tied(F.unit())
			state.units.A2.statuses.BURN = { id = "BURN", duration = 2, stacks = 1, value = 9999 }
			state.options.focus = { B = "A3" }
			BattleSim.step(state)
			BattleSim.step(state)
			t.expect(state.units.A2.alive).toBe(false)
		end)

		t.it("a new Lifeline takes the old one away", function()
			local state = tied(F.unit())
			F.stepUntilAwaiting(state, "A1")
			state.units.A1.cooldowns.ULT = 0
			state.units.A3.hp = 100
			act(state, "ULT")
			t.expect(state.units.A2.statuses.LIFELINE).toBe(nil)
			t.expect(state.units.A3.statuses.LIFELINE ~= nil).toBe(true)
		end)
	end)
end
