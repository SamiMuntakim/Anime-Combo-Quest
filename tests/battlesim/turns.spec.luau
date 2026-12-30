--!strict
local BattleSim = require("../../src/shared/BattleSim")
local Fixtures = require("../lib/Fixtures")
local Query = require("../../src/shared/BattleSim/Query")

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

	-- A battle in which everybody waits for orders, stopped at A1's turn.
	local function waiting(teamA: any, teamB: any, options: any?): any
		local all = table.clone(options or {})
		all.manual = { A = true, B = true }
		return BattleSim.new(teamA, teamB, 1, all)
	end

	local function mover(effect: any, spd: number?): any
		return F.unit({ stats = { spd = spd }, kit = { ATTACK = F.move("ATTACK", { hits = 0, effects = { effect } }) } })
	end

	local function near(a: number, b: number): boolean
		return math.abs(a - b) < 1e-6
	end

	t.describe("Turn bars", function()
		t.it("a unit of speed 200 acts twice as often as one of 100", function()
			local state = BattleSim.new({ F.unit({ stats = { spd = 200 } }) }, F.dummies(1), 1, { maxRounds = 20 })
			local turns = { A1 = 0, B1 = 0 }
			while state.phase ~= "ENDED" do
				for _, e in F.ofType(BattleSim.step(state), "TURN_START") do
					turns[e.unit] += 1
				end
			end
			t.expect(math.abs(turns.A1 - 2 * turns.B1) <= 2).toBe(true)
		end)

		t.it("every bar begins at the same place, so the fastest acts first from any slot", function()
			local slow, fast = F.unit(), F.unit({ stats = { spd = 120 } })
			local state = BattleSim.new({ slow, slow }, { slow, fast }, 1)
			for _, unit in state.units do
				t.expect(unit.bar).toBe(BattleSim.Config.BAR_START)
			end
			t.expect(string.sub(turnOrder(runRound(state)), 1, 2)).toBe("B2")
		end)

		t.it("the list of who comes next is what then happens", function()
			local state = BattleSim.new(
				{ F.unit({ stats = { spd = 130 } }), F.unit() },
				{ F.unit({ stats = { spd = 80 } }), F.unit({ stats = { spd = 110 } }) },
				1
			)
			local seen: { string } = {}
			local promised: { string }? = nil
			while #seen < 9 do
				for _, e in BattleSim.step(state) :: { any } do
					if e.type == "TURN_START" then
						promised = promised or e.order
						table.insert(seen, e.unit)
					elseif e.type == "ROUND_START" and promised then
						table.insert(seen, "ROUND")
					end
				end
			end
			t.expect(table.concat(seen, ",", 1, 9)).toBe(table.concat(promised :: any, ","))
		end)

		t.it("a push empties an enemy's bar, a boost fills an ally's, and bosses resist half", function()
			for _, resist in { 0, 0.5 } do
				local push = mover({ op = "BAR", amount = -0.2, scope = "TARGETS" })
				local state = waiting({ push }, F.dummies(1))
				state.units.B1.barResist = resist
				F.stepUntilAwaiting(state, "A1")
				state.units.B1.bar = 0.6
				local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
				t.expect(near(F.ofType(events, "BAR_CHANGED")[1].bar, 0.6 - 0.2 * (1 - resist))).toBe(true)
			end
			local state = waiting({ mover({ op = "BAR", amount = 0.3, scope = "ALLIES" }), F.unit() }, F.dummies(1))
			F.stepUntilAwaiting(state, "A1")
			state.units.A2.bar = 0.9
			for _, e in F.ofType(BattleSim.step(state, { slot = "ATTACK", targetId = "B1" }), "BAR_CHANGED") do
				t.expect(near(e.bar, if e.target == "A2" then 1 else 0.3)).toBe(true)
			end
		end)

		t.it("a steal never takes more than the bar holds", function()
			local state = waiting({ mover({ op = "BAR_STEAL", amount = 0.5 }), F.unit() }, F.dummies(1))
			F.stepUntilAwaiting(state, "A1")
			state.units.B1.bar, state.units.A2.bar = 0.2, 0.1
			local bars = {}
			for _, e in F.ofType(BattleSim.step(state, { slot = "ATTACK", targetId = "B1" }), "BAR_CHANGED") do
				bars[e.target] = math.round(e.bar * 100)
			end
			t.expect(bars).toEqual({ B1 = 0, A2 = 30 })
		end)

		t.it("Speed Up and Slow change how fast a bar fills by a fifth", function()
			local state = waiting(F.dummies(1), F.dummies(1))
			local a1 = state.units.A1
			local base = Query.effectiveSpd(a1)
			for status, share in { SPEED_UP = 1.2, SPEED_DOWN = 0.8 } do
				a1.statuses = { [status] = { id = status, duration = 2, stacks = 1, value = 0 } }
				t.expect(near(Query.effectiveSpd(a1), base * share)).toBe(true)
			end
		end)
	end)
end
