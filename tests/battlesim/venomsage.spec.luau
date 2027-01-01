--!strict
-- Venom Sage: a weak Attack Down on everything he touches, a Shield that heals when it ends,
-- and allies who feed on weakened enemies.

local Awakening = require("../../src/shared/Content/Awakening")
local BattleSim = require("../../src/shared/BattleSim")
local F = require("../lib/Fixtures")
local Moves = require("../../src/shared/Data/Moves")
local Snapshot = require("../../src/shared/Content/Snapshot")

local function sage(): any
	local unit = Snapshot.unit("venom_sage") :: any
	unit.stats = { hp = 10000, atk = 1000, def = 0, critRate = 0, critDmg = 1.5 }
	unit.element = "WIND"
	return unit
end

local function start(teamA: any, teamB: any): any
	local state = BattleSim.new(teamA, teamB, 1, { manual = { A = true } })
	F.stepUntilAwaiting(state, "A1")
	return state
end

local function act(state: any, slot: string, targetId: string?): { any }
	return (BattleSim.step(state, { slot = slot, targetId = targetId } :: any))
end

-- Heals on `id`, by amount.
local function heals(events: any, id: string): { number }
	local out = {}
	for _, e in F.ofType(events, "HEAL_APPLIED") do
		if e.target == id then
			table.insert(out, e.amount)
		end
	end
	return out
end

local function harmless(): any
	return F.unit({ stats = { atk = 0 } })
end

return function(t)
	t.describe("Venom Sage", function()
		t.it("Threefold Fang bites three times for 120% and takes 15% off the enemy's next turn", function()
			local state = start({ sage() }, { F.unit({ stats = { atk = 1000 } }) })
			local events = act(state, "ATTACK", "B1")
			local total = 0
			for _, e in F.ofType(events, "HIT_LANDED") do
				total += e.damage
			end
			t.expect(#F.ofType(events, "HIT_LANDED")).toBe(3)
			t.expect(total).toBe(1200)
			local hit = F.ofType(BattleSim.step(state), "HIT_LANDED")[1]
			t.expect(hit.damage).toBe(850)
		end)

		t.it("Ivory Ward heals 30% of its size when hits break it", function()
			local state = start({ sage(), F.unit() }, { F.unit({ stats = { atk = 2800 } }) })
			local a2 = state.units.A2
			a2.hp = 50000
			act(state, "SKILL", "A2")
			t.expect(a2.statuses.SHIELD.value).toBe(2400)
			a2.statuses.TAUNT = { id = "TAUNT", duration = 9, stacks = 1, value = 0 }
			local events = {}
			for _ = 1, 4 do
				if #F.ofType(events :: any, "SHIELD_BROKEN") > 0 then
					break
				end
				local input: any = if state.phase == "AWAIT_ACTION" then { slot = "ATTACK", targetId = "B1" } else nil
				events = BattleSim.step(state, input) :: any
			end
			t.expect(heals(events, "A2")).toEqual({ 720 })
			t.expect(a2.hp).toBe(50000 - 400 + 720)
		end)

		t.it("Ivory Ward heals 5% and 15% of what it stopped when it runs out", function()
			for _, stopped in { 0, 200 } do
				local state = start({ sage(), F.unit() }, { harmless() })
				local a2 = state.units.A2
				a2.hp = 50000
				act(state, "SKILL", "A2")
				a2.statuses.SHIELD.value -= stopped
				a2.statuses.SHIELD.duration = 1
				local events = F.stepUntilAwaiting(state, "A2")
				t.expect(a2.statuses.SHIELD).toBe(nil)
				t.expect(heals(events, "A2")).toEqual({ 120 + stopped * 0.15 })
			end
		end)

		t.it("Ivory Ward heals nothing when it is stripped", function()
			local strip = F.move("ATTACK", { effects = { { op = "DISPEL", count = 1 } } })
			local state = start({ sage() }, { F.unit({ kit = { ATTACK = strip, SKILL = strip, ULT = strip } }) })
			state.units.A1.hp = 5000
			act(state, "SKILL", "A1")
			local events = BattleSim.step(state)
			t.expect(#F.ofType(events, "STATUS_DISPELLED")).toBe(1)
			t.expect(heals(events, "A1")).toEqual({})
			t.expect(state.units.A1.hp).toBe(5000)
		end)

		t.it("Pale Deluge hits everybody once, weakens them and heals the team for 150%", function()
			local state = start({ sage(), F.unit() }, F.dummies(3))
			state.units.A1.cooldowns.ULT = 0
			state.units.A1.hp, state.units.A2.hp = 5000, 50000
			local events = act(state, "ULT", "B1")
			t.expect(#F.ofType(events, "HIT_LANDED")).toBe(3)
			for _, id in { "B1", "B2", "B3" } do
				t.expect(state.units[id].statuses.ATTACK_DOWN.value).toBe(0.15)
			end
			t.expect(heals(events, "A1")).toEqual({ 1500 })
			t.expect(heals(events, "A2")).toEqual({ 1500 })
		end)

		t.it("Undertow follows a Low Float and knocks down", function()
			local pop = F.move("ATTACK", { effects = { { op = "DAMAGE" }, { op = "COMBO", state = "LOW_FLOAT" } } })
			local state = BattleSim.new({ F.unit({ kit = { ATTACK = pop } }), sage() }, F.dummies(1), 1, {
				manual = { A = true },
			})
			F.stepUntilAwaiting(state, "A1")
			local events = act(state, "ATTACK", "B1")
			t.expect(F.ofType(events, "CHASE_TRIGGERED")[1].chaser).toBe("A2")
			t.expect(F.ofType(events, "COMBO_STATE_APPLIED")[2].state).toBe("KNOCKDOWN")
		end)

		t.it("Venom Feast heals an ally who hits a weakened enemy, once a turn", function()
			local state = start({ sage(), F.unit() }, { harmless() })
			local a2, b1 = state.units.A2, state.units.B1
			a2.hp = 50000
			local first = act(state, "ATTACK", "B1") -- not weakened yet when it was hit
			t.expect(#F.ofType(first, "PASSIVE_TRIGGERED")).toBe(0)
			b1.statuses.ATTACK_DOWN.duration = 9
			F.stepUntilAwaiting(state, "A2")
			t.expect(heals(act(state, "ATTACK", "B1"), "A2")).toEqual({ 300 })
			-- Healthy allies don't set it off, nor do hits on others.
			F.stepUntilAwaiting(state, "A2")
			a2.hp = a2.maxHp
			t.expect(#F.ofType(act(state, "ATTACK", "B1"), "PASSIVE_TRIGGERED")).toBe(0)
			F.stepUntilAwaiting(state, "A2")
			b1.statuses.ATTACK_DOWN = nil
			a2.hp = 50000
			t.expect(#F.ofType(act(state, "ATTACK", "B1"), "PASSIVE_TRIGGERED")).toBe(0)
		end)

		t.it("awakening makes the feast bigger and leaves the shared data alone", function()
			local passive = Snapshot.unit("venom_sage").passive :: any
			local better = Awakening.passive(passive) :: any
			t.expect(better.onAllyStrike.effects[1].mult > 0.3).toBe(true)
			t.expect((Snapshot.unit("venom_sage").passive :: any).onAllyStrike.effects[1].mult).toBe(0.3)
			t.expect((Moves.venom_sage_skill.effects[1].mend :: any).broken).toBe(0.3)
		end)
	end)
end
