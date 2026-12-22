--!strict
local BattleSim = require("../../src/shared/BattleSim")
local Fixtures = require("../lib/Fixtures")

local F = Fixtures

local function turnOrder(events): string
	local out = {}
	for _, e in F.ofType(events, "TURN_START") do
		table.insert(out, e.unit)
	end
	return table.concat(out, ",")
end

local function runRound(state)
	local all = {}
	local startRound = nil
	while state.phase ~= "ENDED" do
		local events = BattleSim.step(state)
		startRound = startRound or state.round
		if state.round ~= startRound then
			break
		end
		table.move(events, 1, #events, #all + 1, all)
	end
	return all
end

return function(t)
	t.describe("Turn order", function()
		t.it("alternates sides by slot, opener first", function()
			local state = BattleSim.new(F.dummies(4), F.dummies(4), 1)
			t.expect(turnOrder(runRound(state))).toBe("A1,B1,A2,B2,A3,B3,A4,B4")
		end)

		t.it("defender opens when opener = B (async PvP)", function()
			local state = BattleSim.new(F.dummies(2), F.dummies(2), 1, { opener = "B" })
			t.expect(turnOrder(runRound(state))).toBe("B1,A1,B2,A2")
		end)

		t.it("the second side can start shielded to offset going second", function()
			local state = BattleSim.new(F.dummies(1), F.dummies(1), 1, { secondSideShield = 0.15 })
			t.expect(state.units.A1.statuses.SHIELD).toBe(nil)
			t.expect(state.units.B1.statuses.SHIELD.value).toBe(15000)
		end)

		t.it("skips dead units and handles uneven team sizes", function()
			local state = BattleSim.new(F.dummies(3), F.dummies(1), 1)
			state.units.A2.alive = false
			state.units.A2.hp = 0
			t.expect(turnOrder(runRound(state))).toBe("A1,B1,A3")
		end)

		t.it("ends in a draw at the round limit", function()
			local state, log = BattleSim.run(F.dummies(1), F.dummies(1), 1, { maxRounds = 3 })
			t.expect(state.winner).toBe(nil)
			t.expect(state.endReason).toBe("ROUND_LIMIT")
			t.expect(log[#log].type).toBe("BATTLE_END")
		end)

		t.it("ends when one side is wiped, with BATTLE_END last", function()
			local weak = { F.unit({ stats = { hp = 50 } }) }
			local state, log = BattleSim.run(F.dummies(1), weak, 1)
			t.expect(state.winner).toBe("A")
			t.expect(log[#log].type).toBe("BATTLE_END")
			t.expect(#F.ofType(log, "BATTLE_END")).toBe(1)
		end)
	end)

	t.describe("Cooldowns", function()
		local function slotsUsed(state, unitId: string, turns: number): string
			local used = {}
			local n = 0
			while n < turns and state.phase ~= "ENDED" do
				for _, e in F.ofType(BattleSim.step(state), "ACTION_CAST") do
					if e.caster == unitId then
						table.insert(used, e.slot)
						n += 1
					end
				end
			end
			return table.concat(used, ",")
		end

		t.it("Skill is ready on turn 1, Ult starts on cooldown, both then wait their cooldown", function()
			local state = BattleSim.new(F.dummies(1), F.dummies(1), 1)
			-- AI priority Ult > Skill > Attack. Skill CD 3, Ult CD 5, Ult first ready on turn 2 (round 2).
			t.expect(slotsUsed(state, "A1", 9)).toBe("SKILL,ULT,ATTACK,SKILL,ATTACK,ATTACK,ULT,SKILL,ATTACK")
		end)

		t.it("Silence allows only Attack but cooldowns keep ticking", function()
			local state = BattleSim.new(F.dummies(1), F.dummies(1), 1, { manual = { A = true } })
			F.stepUntilAwaiting(state, "A1")
			BattleSim.step(state, { slot = "SKILL", targetId = "B1" }) -- SKILL cd = 3
			state.units.A1.statuses.SILENCE = { id = "SILENCE", duration = 3, stacks = 1, value = 0 }
			F.stepUntilAwaiting(state, "A1")
			local actions = BattleSim.legalActions(state, "A1")
			t.expect(#actions).toBe(1)
			t.expect(actions[1].slot).toBe("ATTACK")
			t.expect(state.units.A1.cooldowns.SKILL).toBe(2)
			local _, _, err = BattleSim.step(state, { slot = "ULT", targetId = "B1" })
			t.expect(err).toBe("ILLEGAL_ACTION")
		end)

		t.it("Stun skips the turn, still ticks cooldowns, then grants 1-turn Stun immunity", function()
			local state = BattleSim.new(F.dummies(1), F.dummies(1), 1, { manual = { A = true } })
			F.stepUntilAwaiting(state, "A1")
			BattleSim.step(state, { slot = "SKILL", targetId = "B1" })
			state.units.A1.statuses.STUN = { id = "STUN", duration = 1, stacks = 1, value = 0 }
			local events = {}
			for _ = 1, 2 do -- B1's turn, then A1's (skipped) turn
				local e = BattleSim.step(state)
				table.move(e, 1, #e, #events + 1, events)
			end
			t.expect(#F.ofType(events, "STUN_SKIPPED_TURN")).toBe(1)
			t.expect(state.units.A1.cooldowns.SKILL).toBe(2)
			t.expect(state.units.A1.statuses.STUN).toBe(nil)
			t.expect(state.units.A1.statuses.STUN_IMMUNE ~= nil).toBeTruthy()
		end)

		t.it("illegal targets are rejected and the unit keeps waiting", function()
			local state = BattleSim.new(F.dummies(1), F.dummies(1), 1, { manual = { A = true } })
			F.stepUntilAwaiting(state, "A1")
			local _, awaiting, err = BattleSim.step(state, { slot = "ATTACK", targetId = "A1" })
			t.expect(err).toBe("ILLEGAL_TARGET")
			t.expect(awaiting and awaiting.unitId).toBe("A1")
			t.expect(state.phase).toBe("AWAIT_ACTION")
		end)
	end)
end
