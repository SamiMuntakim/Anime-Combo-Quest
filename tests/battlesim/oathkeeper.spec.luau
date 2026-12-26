--!strict
-- Oath Keeper: a free Attack after every third action, an Ult that wounds bring closer, and
-- the Bride, who fights beside him for three turns.

local BattleSim = require("../../src/shared/BattleSim")
local F = require("../lib/Fixtures")
local Snapshot = require("../../src/shared/Content/Snapshot")

local function keeper(): any
	local unit = Snapshot.unit("oath_keeper") :: any
	unit.stats = { hp = 10000, atk = 1000, def = 100, critRate = 0, critDmg = 1.5 }
	unit.element = "WIND"
	return unit
end

local function start(enemies: any): any
	local state = BattleSim.new({ keeper() }, enemies, 1, { manual = { A = true } })
	F.stepUntilAwaiting(state, "A1")
	return state
end

local function act(state: any, slot: string, targetId: string?): { any }
	return (BattleSim.step(state, { slot = slot, targetId = targetId } :: any))
end

local function harmless(n: number): any
	local team = F.dummies(n) :: any
	for _, unit in team do
		unit.stats.atk = 0
	end
	return team
end

return function(t)
	t.describe("Oath Keeper", function()
		t.it("Echo Bell: every 3rd action brings a free Attack, which doesn't count itself", function()
			local state = start(harmless(1))
			for action = 1, 6 do
				local events = act(state, "ATTACK", "B1")
				local echoes = F.ofType(events, "ECHO_TRIGGERED")
				t.expect(#echoes).toBe(if action % 3 == 0 then 1 else 0)
				t.expect(#F.ofType(events, "HIT_LANDED")).toBe(if action % 3 == 0 then 4 else 2)
				if action < 6 then
					F.stepUntilAwaiting(state, "A1")
				end
			end
		end)

		t.it("the free Attack goes to another enemy if the first one fell, and to nobody if all did", function()
			local state = start(harmless(2))
			state.units.A1.echoes = 2
			state.units.B1.hp = 1
			local events = act(state, "ATTACK", "B1")
			t.expect(F.ofType(events, "ECHO_TRIGGERED")[1].target).toBe("B2")

			state = start(harmless(1))
			state.units.A1.echoes = 2
			state.units.B1.hp = 1
			events = act(state, "ATTACK", "B1")
			t.expect(#F.ofType(events, "ECHO_TRIGGERED")).toBe(0)
			t.expect(state.winner).toBe("A")
		end)

		t.it("every 20% of max HP lost takes a turn off his Ult, but not while the Bride is out", function()
			local enemy = F.unit({ stats = { atk = 3750 } }) -- 2500 after his defense
			enemy.kit.SKILL, enemy.kit.ULT = nil :: any, nil :: any
			for _, bride in { false, true } do
				local state = start({ enemy })
				local a1 = state.units.A1
				a1.cooldowns.ULT = 7
				if bride then
					a1.formId, a1.formTurns = "oathbound_keeper", 9
				end
				act(state, "ATTACK", "B1")
				BattleSim.step(state)
				t.expect(a1.hp).toBe(7500)
				t.expect(a1.cooldowns.ULT).toBe(if bride then 7 else 6)
				t.expect(a1.hurt or 0).toBe(if bride then 0 else 500)
			end
		end)

		t.it("Oathbound: the Bride stays for 3 turns and adds half of his damage", function()
			local state = start(harmless(2))
			local a1 = state.units.A1
			a1.cooldowns.ULT = 0
			local before = state.units.B1.hp
			act(state, "ULT", "B1")
			t.expect(before - state.units.B1.hp).toBe(3000)
			t.expect(before - state.units.B2.hp).toBe(600)
			t.expect(a1.statuses.SHIELD.value).toBe(2000)
			t.expect(a1.statuses.DEFENSE_UP.value).toBe(0.2)
			for turn = 2, 4 do
				F.stepUntilAwaiting(state, "A1")
				t.expect(a1.formId).toBe(if turn < 4 then "oathbound_keeper" else nil)
				t.expect(a1.statuses.SHIELD ~= nil).toBe(turn < 4)
				before = state.units.B1.hp
				a1.echoes = 0
				act(state, "ATTACK", "B1")
				t.expect(before - state.units.B1.hp).toBe(if turn < 4 then 1650 else 1100)
			end
		end)

		t.it("Spirit Echo launches low alone and high with the Bride, who opens his own chase", function()
			for _, bride in { false, true } do
				local state = start(harmless(2))
				local a1 = state.units.A1
				if bride then
					a1.kit, a1.formId, a1.formTurns = a1.form.kit, a1.form.id, 9
				end
				local events = act(state, "SKILL", "B1")
				t.expect(F.ofType(events, "COMBO_STATE_APPLIED")[1].state)
					.toBe(if bride then "HIGH_FLOAT" else "LOW_FLOAT")
				t.expect(#F.ofType(events, "CHASE_TRIGGERED")).toBe(if bride then 1 else 0)
				t.expect(a1.cooldowns.SKILL).toBe(4)
			end
		end)
	end)
end
