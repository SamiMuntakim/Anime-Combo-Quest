--!strict
-- Units that take another form in battle, and Black Wolf's kit, the first one that does.

local BattleSim = require("../../src/shared/BattleSim")
local Fixtures = require("../lib/Fixtures")
local Passives = require("../../src/shared/Data/Passives")
local Snapshot = require("../../src/shared/Content/Snapshot")
local Units = require("../../src/shared/Data/Units")

local F = Fixtures

-- Sturdy, never crits and always hits for the same, so numbers can be compared.
local function wolf(): any
	local unit = Snapshot.unit("black_wolf") :: any
	unit.stats = { hp = 100000, atk = 1000, def = 0, critRate = 0, critDmg = 1.5 }
	unit.element = "WIND"
	return unit
end

local function start(teamA: any, teamB: any): any
	local state = BattleSim.new(teamA, teamB, 1, { manual = { A = true } })
	F.stepUntilAwaiting(state, "A1")
	return state
end

-- Acts with A1, then runs on to its next turn. Returns everything that happened.
local function act(state: any, slot: string): { any }
	local events = BattleSim.step(state, { slot = slot, targetId = "B1" } :: any)
	table.move(F.stepUntilAwaiting(state, "A1"), 1, 1e4, #events + 1, events)
	return events
end

local function damageTo(events: { any }, id: string): number
	local total = 0
	for _, e in events do
		if e.type == "HIT_LANDED" and e.target == id and e.source ~= id then
			total += e.damage
		end
	end
	return total
end

return function(t)
	t.describe("Forms", function()
		t.it("Sun Eater: a wolf for three turns, then himself, and only then does it recharge", function()
			local state = start({ wolf() }, F.dummies(3))
			local a1 = state.units.A1
			a1.cooldowns.ULT = 0
			local events = act(state, "ULT")
			local started = F.ofType(events, "FORM_STARTED")
			t.expect(#started).toBe(1)
			t.expect(started[1].form).toBe("awakened_wolf")
			for turn = 1, 3 do
				t.expect(a1.formId).toBe("awakened_wolf")
				t.expect(a1.cooldowns.ULT).toBe(8 - turn)
				for _, action in BattleSim.legalActions(state, "A1") do
					t.expect(action.slot ~= "ULT").toBeTruthy()
				end
				events = act(state, "ATTACK")
				t.expect(#F.ofType(events, "FORM_ENDED")).toBe(if turn == 3 then 1 else 0)
			end
			t.expect(a1.formId).toBe(nil)
			t.expect(a1.kit.ATTACK.id).toBe("black_wolf_attack")
			local waited = 1 -- the turn that has just begun
			while a1.cooldowns.ULT > 0 do
				act(state, "ATTACK")
				waited += 1
			end
			t.expect(waited).toBe(BattleSim.Config.ULT_COOLDOWN)
		end)

		t.it("a turn he loses to Stun counts as one of the three", function()
			local state = start({ wolf() }, F.dummies(1))
			state.units.A1.cooldowns.ULT = 0
			act(state, "ULT")
			state.units.A1.statuses.STUN = { id = "STUN", duration = 1, stacks = 1, value = 0 }
			-- Two turns acted and one skipped.
			local ended = #F.ofType(act(state, "ATTACK"), "FORM_ENDED")
			ended += #F.ofType(act(state, "ATTACK"), "FORM_ENDED")
			t.expect(ended).toBe(1)
		end)

		t.it("he stays a wolf when he falls as one, and his HP and buffs carry over", function()
			local state = start({ wolf() }, F.dummies(1))
			local a1 = state.units.A1
			a1.cooldowns.ULT, a1.hp = 0, 5000
			BattleSim.step(state, { slot = "ULT", targetId = "B1" })
			t.expect(a1.hp).toBe(5000)
			t.expect(a1.formId).toBe("awakened_wolf")
		end)

		t.it("a copy of the battle can change form without touching the real one", function()
			local state = start({ wolf() }, F.dummies(1))
			state.units.A1.cooldowns.ULT = 0
			BattleSim.forecast(state, "A1", "ULT", "B1")
			t.expect(state.units.A1.formId).toBe(nil)
			t.expect(state.units.A1.kit.ATTACK.id).toBe("black_wolf_attack")
		end)

		t.it("his Attack hits one enemy, and as a wolf the others for 35%, through DEF", function()
			local state = start({ wolf() }, F.dummies(3))
			local a1 = state.units.A1
			local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			t.expect(damageTo(events, "B1")).toBe(1000)
			t.expect(damageTo(events, "B2")).toBe(0)
			F.stepUntilAwaiting(state, "A1")
			a1.cooldowns.ULT, a1.hp = 0, a1.maxHp
			events = act(state, "ULT")
			t.expect(damageTo(events, "B1")).toBe(2 * damageTo(events, "B3"))
			a1.hp = a1.maxHp
			state.units.B1.stats.def, state.units.B2.stats.def = 500, 500
			events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			t.expect(damageTo(events, "B1")).toBe(1000)
			t.expect(damageTo(events, "B2")).toBe(350)
			t.expect(damageTo(events, "B3")).toBe(350)
		end)

		t.it("an awakened Ult is stronger but not longer", function()
			local plain, awake = Snapshot.unit("black_wolf"), Snapshot.unit("black_wolf", { awakening = 5 })
			t.expect(awake.kit.ULT.effects[1].duration).toBe(3)
			t.expect((awake.kit.ULT.effects[2].mult :: number) > (plain.kit.ULT.effects[2].mult :: number)).toBe(true)
			t.expect((awake.form :: any).kit.ULT).toBe(awake.kit.ULT)
		end)

		t.it("every form names moves of the right slot", function()
			for _, id in Units.order do
				local form = Snapshot.unit(id).form
				if form then
					for slot, move in form.kit :: any do
						t.expect(move.slot).toBe(slot)
					end
				end
			end
		end)
	end)

	t.describe("Black Wolf", function()
		t.it("Break the Sky: 20% less damage from moves until his next turn", function()
			local state = start({ wolf() }, F.dummies(1))
			local events = act(state, "SKILL")
			t.expect(F.ofType(events, "COMBO_STATE_APPLIED")[1].state).toBe("HIGH_FLOAT")
			t.expect(damageTo(events, "A1")).toBe(80)
			t.expect(state.units.A1.statuses.BRACE).toBe(nil)
			t.expect(damageTo(act(state, "ATTACK"), "A1")).toBe(100)
		end)

		t.it("Brace can be stripped like any buff", function()
			local state = start({ Snapshot.unit("limitless_frost") }, F.dummies(1))
			state.units.B1.statuses.BRACE = { id = "BRACE", duration = 1, stacks = 1, value = 0 }
			local events = BattleSim.step(state, { slot = "SKILL", targetId = "B1" })
			t.expect(F.ofType(events, "STATUS_DISPELLED")[1].status).toBe("BRACE")
		end)

		t.it("Struggler: 5% more damage for every full 15% of max HP missing, up to 30%", function()
			for _, case in { { 1, 1000 }, { 0.86, 1000 }, { 0.85, 1050 }, { 0.5, 1150 }, { 0.1, 1300 }, { 0.01, 1300 } } do
				local state = start({ wolf() }, F.dummies(1))
				state.units.A1.hp = case[1] * state.units.A1.maxHp
				local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
				t.expect(damageTo(events, "B1")).toBe(case[2])
			end
		end)

		t.it("Struggler: survives once, whichever form he is in", function()
			local killer = F.unit({ stats = { atk = 1e6 } })
			local state = start({ wolf() }, { killer })
			state.units.A1.cooldowns.ULT = 0
			local events = act(state, "ULT")
			t.expect(state.units.A1.hp).toBe(1 + 25000)
			t.expect(F.ofType(events, "PASSIVE_TRIGGERED")[1].passiveId).toBe(Passives.black_wolf_passive.id)
			BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			BattleSim.step(state)
			t.expect(state.units.A1.alive).toBe(false)
			t.expect(state.units.A1.formId).toBe("awakened_wolf")
		end)

		t.it("Struggler: a blow that should kill him makes him the wolf for three turns", function()
			local killer = F.unit({ stats = { atk = 1e6 } })
			local state = start({ wolf() }, { killer })
			local a1 = state.units.A1
			act(state, "ATTACK")
			t.expect(a1.formId).toBe("awakened_wolf")
			killer = state.units.B1
			killer.stats.atk, killer.hp, killer.maxHp = 1, 1e9, 1e9
			for turn = 1, 3 do
				t.expect(a1.formId).toBe("awakened_wolf")
				local ended = #F.ofType(act(state, "ATTACK"), "FORM_ENDED")
				t.expect(ended).toBe(if turn == 3 then 1 else 0)
			end
			t.expect(a1.formId).toBe(nil)
		end)

		t.it("Struggler: heals 20% of max HP for each enemy he defeats", function()
			local state = start({ wolf() }, F.dummies(3))
			local a1 = state.units.A1
			a1.cooldowns.ULT, a1.hp = 0, 10000
			state.units.B1.hp, state.units.B2.hp = 1, 1
			BattleSim.step(state, { slot = "ULT", targetId = "B1" })
			t.expect(a1.hp).toBe(10000 + 2 * 20000)
		end)

		t.it("Struggler: awakening adds a Shield and leaves the heals as the text says", function()
			local passive = Snapshot.unit("black_wolf", { awakening = 1 }).passive :: any
			t.expect(passive.onEachKill[1].mult).toBe(0.2)
			t.expect(passive.lastStand[2].mult).toBe(0.25)
			t.expect(passive.lastStand[3].op).toBe("SHIELD")
		end)
	end)
end
