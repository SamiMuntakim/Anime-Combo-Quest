--!strict
-- Boss phases and the passives made for enemies (docs/01-gameplay/enemy-toolbox.md).

local BattleSim = require("../../src/shared/BattleSim")
local F = require("../lib/Fixtures")
local Phases = require("../../src/shared/BattleSim/Phases")
local Types = require("../../src/shared/BattleSim/Types")

local MANUAL = { manual = { A = true, B = true } }

-- The passive's `text` and the like don't matter to the sim.
local function passive(fields: { [string]: any }): any
	fields.id, fields.name = "test_passive", "Test Passive"
	return fields
end

-- A unit whose Attack takes exactly `damage`.
local function hitter(damage: number, more: { any }?): Types.UnitSnapshot
	local effects: { any } = { { op = "DAMAGE", mult = damage / 100 } }
	table.move(more or {}, 1, #(more or {}), 2, effects)
	return F.unit({ kit = { ATTACK = F.move("ATTACK", { effects = effects }) } })
end

-- Waits for the unit's turn and has it Attack.
local function attack(state: any, unitId: string, targetId: string): { any }
	F.stepUntilAwaiting(state, unitId)
	return (BattleSim.step(state, { slot = "ATTACK", targetId = targetId }))
end

local function names(events: { any }, eventType: string): string
	local out = {}
	for _, e in F.ofType(events, eventType) do
		table.insert(out, e.name)
	end
	return table.concat(out, ",")
end

local function index(events: { any }, eventType: string): number
	for i, e in events do
		if e.type == eventType then
			return i
		end
	end
	return 0
end

return function(t)
	local function boss(phases: { any }, hp: number?): Types.UnitSnapshot
		return F.unit({ stats = { hp = hp or 1000 }, passive = passive({ phases = phases }) })
	end

	t.describe("Boss phases", function()
		local ANGRY = { op = "STATUS", status = "ATTACK_UP", duration = 99, scope = "SELF" }

		t.it("begin once, at or below the line, with their effects", function()
			local state = BattleSim.new(
				{ hitter(250) },
				{ boss({ { below = 0.5, name = "Angry", effects = { ANGRY } } }) },
				1,
				MANUAL
			)
			t.expect(names(attack(state, "A1", "B1"), "PHASE_STARTED")).toBe("") -- 750
			t.expect(names(attack(state, "A1", "B1"), "PHASE_STARTED")).toBe("Angry") -- 500, on the line
			t.expect(state.units.B1.statuses.ATTACK_UP ~= nil).toBe(true)
			t.expect(names(attack(state, "A1", "B1"), "PHASE_STARTED")).toBe("")
		end)

		t.it("wait for the end of the chain, whose damage counts in full", function()
			local launch = { op = "COMBO", state = "HIGH_FLOAT" }
			local chaser = F.unit({
				kit = {
					CHASE = F.move("CHASE", {
						triggers = { "HIGH_FLOAT" },
						effects = { { op = "DAMAGE", mult = 1 } },
					}),
				},
			})
			local state = BattleSim.new({ hitter(600, { launch }), chaser }, {
				boss({
					{ below = 0.5, name = "Shell", effects = { { op = "SHIELD", scale = "MAX_HP", mult = 0.5 } } },
				}),
			}, 1, MANUAL)
			local events = attack(state, "A1", "B1")
			t.expect(state.units.B1.hp).toBe(300)
			t.expect(index(events, "PHASE_STARTED") > index(events, "CHAIN_END")).toBe(true)
			t.expect((state.units.B1.statuses.SHIELD :: any).value).toBe(500)
		end)

		t.it("can be skipped by a deadly blow, unless they hold the line", function()
			for _, holds in { false, true } do
				local state = BattleSim.new({ hitter(5000) }, {
					boss({
						{ below = 0.6, name = "One", holds = holds },
						{ below = 0.3, name = "Two", holds = holds },
					}),
				}, 1, MANUAL)
				local events = attack(state, "A1", "B1")
				t.expect(state.units.B1.alive).toBe(holds)
				if holds then
					t.expect(state.units.B1.hp).toBe(600)
					t.expect(names(events, "PHASE_STARTED")).toBe("One")
					t.expect(names(attack(state, "A1", "B1"), "PHASE_STARTED")).toBe("Two")
					t.expect(state.units.B1.hp).toBe(300)
					attack(state, "A1", "B1")
					t.expect(state.units.B1.alive).toBe(false)
				end
			end
		end)

		t.it("all begin, in order, when one blow crosses several lines", function()
			local state = BattleSim.new({ hitter(800) }, {
				boss({
					{ below = 0.7, name = "One" },
					{ below = 0.4, name = "Two" },
					{ below = 0.1, name = "Three" },
				}),
			}, 1, MANUAL)
			t.expect(names(attack(state, "A1", "B1"), "PHASE_STARTED")).toBe("One,Two")
		end)

		t.it("swap in moves that are ready at once, and keep the others", function()
			local enemy = boss({
				{ below = 0.7, name = "One", moves = { ULT = "big" } },
				{ below = 0.4, name = "Two", moves = { ATTACK = "poke" } },
			})
			local moves: any = {
				big = F.move("ULT", { id = "big", target = "AOE_ENEMY" }),
				poke = F.move("ATTACK", { id = "poke" }),
			}
			enemy.passive = Phases.resolve(enemy.passive, moves)
			enemy.kit.ULT, enemy.kit.SKILL = nil :: any, nil :: any
			local state = BattleSim.new({ hitter(350) }, { enemy }, 1, { manual = { A = true } })
			attack(state, "A1", "B1")
			local events = BattleSim.step(state)
			t.expect(F.ofType(events, "ACTION_CAST")[1].moveId).toBe("big")
			attack(state, "A1", "B1")
			t.expect(state.units.B1.kit.ATTACK.id).toBe("poke")
			t.expect(state.units.B1.kit.ULT.id).toBe("big")
		end)

		t.it("begin after Burn or Poison too, before the unit acts", function()
			local enemy = boss({ { below = 0.95, name = "Awake", effects = { { op = "CLEANSE", count = 9 } } } })
			local state = BattleSim.new({ hitter(1, { { op = "STATUS", status = "POISON" } }) }, { enemy }, 1, MANUAL)
			attack(state, "A1", "B1")
			local events = F.stepUntilAwaiting(state, "B1")
			t.expect(names(events, "PHASE_STARTED")).toBe("Awake")
			t.expect(state.units.B1.statuses.POISON).toBe(nil)
		end)

		t.it("reach the other side with ENEMIES, and can't be dodged", function()
			local quake = { op = "DAMAGE", scale = "MAX_HP", mult = 0.1, scope = "ENEMIES" }
			local state = BattleSim.new(
				{ hitter(600), F.unit() },
				{ boss({ { below = 0.5, name = "Quake", effects = { quake } } }) },
				1,
				MANUAL
			)
			state.units.A2.statuses.DODGE = { id = "DODGE", duration = 2, stacks = 1, value = 0 }
			local hits = F.ofType(attack(state, "A1", "B1"), "HIT_LANDED")
			t.expect(#hits).toBe(3)
			t.expect(hits[2].loose).toBe(true)
			t.expect(state.units.A1.hp).toBe(90000)
			t.expect(state.units.A2.hp).toBe(90000)
		end)
	end)

	t.describe("Enemy passives", function()
		t.it("damageCap limits one move, not a chain", function()
			local enemy = F.unit({ stats = { hp = 1000 }, passive = passive({ damageCap = 0.1 }) })
			local launch = { op = "COMBO", state = "HIGH_FLOAT" }
			local chaser = F.unit({ kit = { CHASE = F.move("CHASE", { triggers = { "HIGH_FLOAT" } }) } })
			local state = BattleSim.new({ hitter(900, { launch }), chaser }, { enemy }, 1, MANUAL)
			local events = attack(state, "A1", "B1")
			t.expect(state.units.B1.hp).toBe(800)
			t.expect(F.ofType(events, "HIT_LANDED")[1].capped).toBe(true)
			t.expect(F.ofType(events, "HIT_LANDED")[2].capped).toBe(nil) -- 100 is just allowed
		end)

		t.it("immuneWhile keeps it from harm until the ally is gone", function()
			local enemy = F.unit({ stats = { hp = 1000 }, passive = passive({ immuneWhile = { ally = "lamp" } }) })
			local lamp = F.unit({ defId = "lamp", stats = { hp = 50 } })
			local effects = { { op = "STATUS", status = "BURN" }, { op = "COMBO", state = "HIGH_FLOAT" } }
			local state = BattleSim.new({ hitter(100, effects), F.unit() }, { enemy, lamp, F.unit() }, 1, MANUAL)
			F.stepUntilAwaiting(state, "A1")
			t.expect(BattleSim.forecast(state, "A1", "ATTACK", "B1").damage).toBe(0)
			local events = attack(state, "A1", "B1")
			t.expect(F.ofType(events, "DAMAGE_BLOCKED")[1].by).toBe("B2")
			t.expect(F.ofType(events, "STATUS_BLOCKED")[1].reason).toBe("PROTECTED")
			t.expect(#F.ofType(events, "COMBO_STATE_BLOCKED")).toBe(1)
			t.expect(state.units.B1.hp).toBe(1000)
			attack(state, "A2", "B2")
			attack(state, "A1", "B1")
			t.expect(state.units.B1.hp).toBe(900)
		end)

		t.it("protects takes its share for one ally, but not while it sleeps", function()
			local guard = F.unit({ passive = passive({ protects = { ally = "queen", share = 0.6 } }) })
			local queen = F.unit({ defId = "queen" })
			local state = BattleSim.new({ hitter(100) }, { guard, queen, F.unit() }, 1, MANUAL)
			attack(state, "A1", "B2")
			t.expect(state.units.B2.hp).toBe(100000 - 40)
			t.expect(state.units.B1.hp).toBe(100000 - 60)
			attack(state, "A1", "B3")
			t.expect(state.units.B3.hp).toBe(100000 - 100)
			F.stepUntilAwaiting(state, "A1")
			state.units.B1.statuses.SLEEP = { id = "SLEEP", duration = 2, stacks = 1, value = 0 }
			BattleSim.step(state, { slot = "ATTACK", targetId = "B2" })
			t.expect(state.units.B2.hp).toBe(100000 - 140)
		end)

		t.it("onAllyDefeated runs for each ally that fell, after the move", function()
			local mourner = F.unit({
				passive = passive({
					onAllyDefeated = { { op = "SHIELD", scale = "MAX_HP", mult = 0.01, adds = true } },
				}),
			})
			local sweep = F.unit({
				kit = { ATTACK = F.move("ATTACK", { target = "AOE_ENEMY", effects = { { op = "DAMAGE" } } }) },
			})
			local small = F.unit({ stats = { hp = 10 } })
			local state = BattleSim.new({ sweep }, { mourner, small, small }, 1, MANUAL)
			local events = attack(state, "A1", "B1")
			t.expect(#F.ofType(events, "PASSIVE_TRIGGERED")).toBe(2)
			t.expect((state.units.B1.statuses.SHIELD :: any).value).toBe(2000)
		end)

		t.it("onStatusReceived answers whoever did it, once a round", function()
			local touchy = F.unit({
				passive = passive({
					onStatusReceived = { statuses = { "BURN" }, effects = { { op = "STATUS", status = "SILENCE" } } },
				}),
			})
			local burn = hitter(1, { { op = "STATUS", status = "BURN" } })
			local poison = hitter(1, { { op = "STATUS", status = "POISON" } })
			local state = BattleSim.new({ poison, burn, burn }, { touchy }, 1, MANUAL)
			attack(state, "A1", "B1")
			t.expect(state.units.A1.statuses.SILENCE).toBe(nil)
			attack(state, "A2", "B1")
			t.expect(state.units.A2.statuses.SILENCE ~= nil).toBe(true)
			attack(state, "A3", "B1")
			t.expect(state.units.A3.statuses.SILENCE).toBe(nil)
			attack(state, "A3", "B1") -- next round, but A2 is first
			t.expect(state.units.A2.statuses.SILENCE ~= nil).toBe(true)
		end)

		t.it("two units that answer each other's debuffs don't go on for ever", function()
			local function touchy(): any
				return passive({ onStatusReceived = { effects = { { op = "STATUS", status = "BURN" } } } })
			end
			local a = hitter(1, { { op = "STATUS", status = "BURN" } })
			a.passive = touchy()
			local state = BattleSim.new({ a }, { F.unit({ passive = touchy() }) }, 1, MANUAL)
			t.expect(#F.ofType(attack(state, "A1", "B1"), "PASSIVE_TRIGGERED")).toBe(2)
		end)

		t.it("onChained answers the last chaser of a long enough chain", function()
			local function link(from: string, to: string?): any
				local effects: { any } = { { op = "DAMAGE", mult = 1 } }
				if to then
					table.insert(effects, { op = "COMBO", state = to })
				end
				return F.unit({ kit = { CHASE = F.move("CHASE", { triggers = { from }, effects = effects }) } })
			end
			for _, needs in { 2, 3 } do
				local enemy = F.unit({
					passive = passive({
						onChained = { chases = needs, effects = { { op = "STATUS", status = "MARK" } } },
					}),
				})
				local state = BattleSim.new({
					hitter(1, { { op = "COMBO", state = "HIGH_FLOAT" } }),
					link("HIGH_FLOAT", "LOW_FLOAT"),
					link("LOW_FLOAT"),
				}, { enemy }, 1, MANUAL)
				attack(state, "A1", "B1")
				t.expect(state.units.A3.statuses.MARK ~= nil).toBe(needs == 2)
				t.expect(state.units.A2.statuses.MARK).toBe(nil)
			end
		end)

		t.it("onTurns runs on every Nth turn it can use", function()
			local enemy = F.unit({
				passive = passive({ onTurns = { every = 2, effects = { { op = "ULT_CHARGE", count = 1 } } } }),
			})
			local state = BattleSim.new({ F.unit() }, { enemy }, 1, MANUAL)
			local rounds = {}
			for round = 1, 6 do
				if round == 2 then
					F.stepUntilAwaiting(state, "A1")
					state.units.B1.statuses.STUN = { id = "STUN", duration = 1, stacks = 1, value = 0 }
					BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
					BattleSim.step(state)
					continue
				end
				local events = F.stepUntilAwaiting(state, "B1")
				BattleSim.step(state, { slot = "ATTACK", targetId = "A1" })
				if #F.ofType(events, "PASSIVE_TRIGGERED") > 0 then
					table.insert(rounds, round)
				end
			end
			t.expect(rounds).toEqual({ 3, 5 }) -- its 2nd and 4th turn: the lost one doesn't count
		end)

		t.it("reviveAlly gets one ally up at its own turn, unless it loses that turn", function()
			for _, stunned in { false, true } do
				local nurse = F.unit({ passive = passive({ reviveAlly = { hp = 0.4 } }) })
				local small = F.unit({ stats = { hp = 90 } })
				local state = BattleSim.new({ hitter(100), F.unit() }, { small, nurse }, 1, MANUAL)
				attack(state, "A1", "B1")
				t.expect(state.units.B1.alive).toBe(false)
				if stunned then
					state.units.B2.statuses.STUN = { id = "STUN", duration = 1, stacks = 1, value = 0 }
				end
				local events = F.stepUntilAwaiting(state, "A2")
				table.move(attack(state, "A2", "B2"), 1, 0, 1, events)
				local more = BattleSim.step(state)
				t.expect(state.units.B1.alive).toBe(not stunned)
				if not stunned then
					t.expect(F.ofType(more, "UNIT_REVIVED")[1].hp).toBe(36)
					BattleSim.step(state, { slot = "ATTACK", targetId = "A1" })
					attack(state, "A1", "B1")
					F.stepUntilAwaiting(state, "B2")
					t.expect(state.units.B1.alive).toBe(false) -- only once
				end
			end
		end)

		t.it("immuneStatuses never land", function()
			local enemy = F.unit({ passive = passive({ immuneStatuses = { "FREEZE" } }) })
			local state = BattleSim.new({ hitter(1, { { op = "STATUS", status = "FREEZE" } }) }, { enemy }, 1, MANUAL)
			t.expect(F.ofType(attack(state, "A1", "B1"), "STATUS_BLOCKED")[1].reason).toBe("PASSIVE")
		end)
	end)
end
