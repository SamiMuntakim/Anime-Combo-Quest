--!strict
local BattleSim = require("../../src/shared/BattleSim")
local Fixtures = require("../lib/Fixtures")
local Snapshot = require("../../src/shared/Content/Snapshot")

local F = Fixtures

local function chaser(name: string, trigger: string, applies: string?, hits: number?)
	local effects: { any } = { { op = "DAMAGE", mult = 1 } }
	if applies then
		table.insert(effects, { op = "COMBO", state = applies })
	end
	return F.unit({
		name = name,
		kit = {
			CHASE = F.move(
				"CHASE",
				{ id = name .. "_chase", triggers = { trigger }, hits = hits or 1, effects = effects }
			),
		},
	})
end

local function starter(applies: string, fields: { [string]: any }?)
	local attack = F.move("ATTACK", {
		id = "starter_attack",
		hits = 2,
		effects = { { op = "DAMAGE", mult = 1 }, { op = "COMBO", state = applies } },
	})
	if fields then
		for k, v in fields do
			(attack :: any)[k] = v
		end
	end
	return attack
end

local function chaseOrder(events): { string }
	local out = {}
	for _, e in F.ofType(events, "CHASE_TRIGGERED") do
		table.insert(out, e.chaser)
	end
	return out
end

return function(t)
	t.describe("Chase chains", function()
		t.it("GDD §5.10 golden chain: one basic attack becomes a 17-hit combo", function()
			local teamA = Snapshot.team({ "gale_ronin", "flame_fist", "iron_monk", "venom_shade" })
			local state = BattleSim.new(teamA, F.dummies(4), 1, { manual = { A = true } })
			F.stepUntilAwaiting(state, "A1")
			local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })

			local chases = F.ofType(events, "CHASE_TRIGGERED")
			t.expect(#chases).toBe(4)
			local expected = {
				{ "A2", "HIGH_FLOAT", 8 }, -- Flame Fist spikes it down
				{ "A3", "KNOCKDOWN", 11 }, -- Iron Monk blasts it away
				{ "A4", "KNOCKBACK", 13 }, -- Venom Shade pops it up
				{ "A1", "LOW_FLOAT", 16 }, -- Gale Ronin launches it again
			}
			for i, exp in expected do
				t.expect(chases[i].chaser).toBe(exp[1])
				t.expect(chases[i].trigger).toBe(exp[2])
				t.expect(chases[i].comboCount).toBe(exp[3])
			end
			local chainEnd = F.ofType(events, "CHAIN_END")[1]
			-- All four took part, so the last chaser strikes once more.
			local finish = F.ofType(events, "TEAM_FINISH")[1]
			t.expect(finish.unit).toBe("A1")
			t.expect(finish.heroes).toBe(4)
			t.expect(finish.comboCount).toBe(17)
			t.expect(chainEnd.comboCount).toBe(17)
			t.expect(#F.ofType(events, "HIT_LANDED")).toBe(20) -- it reaches the other three as well
			-- The chain ends with the target in High Float (Flame Fist already chased in this
			-- one), then it gets back up.
			local cleared = F.ofType(events, "COMBO_STATE_CLEARED")[1]
			t.expect(cleared.state).toBe("HIGH_FLOAT")
			t.expect(state.units.B1.comboState).toBe(nil)
		end)

		t.it("the playable four chain from any starting state, and all four from some", function()
			local ids = { "yellow_flash", "cherry_blossom_medic", "lightning_avenger", "orange_fox_ninja" }
			local state = BattleSim.new(Snapshot.team(ids), F.dummies(4), 1, { manual = { A = true } })
			F.stepUntilAwaiting(state, "A1")
			local events = BattleSim.step(state, { slot = "SKILL", targetId = "B1" })
			t.expect(table.concat(chaseOrder(events), ",")).toBe("A3,A4,A1")
			for _, id in { "A2", "A3", "A4" } do
				for _, slot in { "ATTACK", "SKILL", "ULT" } do
					local fresh = BattleSim.new(Snapshot.team(ids), F.dummies(4), 1)
					local startState: string? = nil
					for _, effect in fresh.units[id].kit[slot].effects do
						startState = if effect.op == "COMBO" then effect.state else startState
					end
					local n = #BattleSim.previewChain(fresh, id, slot :: any, "B1").chasers
					-- Off a Float, Yellow Flash goes first and comes back at the end, because he marks
					-- whoever he chases. Otherwise he takes the Fox's Float before the Medic can.
					local float = startState == "HIGH_FLOAT" or startState == "LOW_FLOAT"
					local expected = if float then 5 else 3
					t.expect(n).toBe(if startState then expected else 0)
				end
			end
		end)

		t.it("Yellow Flash and Crimson Crow want the same launches: the lower slot gets them", function()
			local ids = { "yellow_flash", "crimson_crow", "lightning_avenger", "orange_fox_ninja" }
			local state = BattleSim.new(Snapshot.team(ids), F.dummies(4), 1)
			local expected = {
				{ "A1", "ULT", "A1,A3,A4,A2" },
				{ "A1", "SKILL", "A3,A4,A1" },
				{ "A3", "SKILL", "A3,A4,A1" },
				{ "A4", "SKILL", "A1,A3,A4,A2" },
			}
			for _, row in expected do
				local chasers = BattleSim.previewChain(state, row[1], row[2] :: any, "B1").chasers
				t.expect(table.concat(chasers, ",")).toBe(row[3])
			end
		end)

		t.it("Limitless Frost takes the hits but can't be comboed, and starts chains himself", function()
			local ids = { "orange_fox_ninja", "lightning_avenger", "limitless_frost", "crimson_crow" }
			local state = BattleSim.new(Snapshot.team(ids), Snapshot.team(ids), 1, { manual = { A = true } })
			t.expect(#BattleSim.previewChain(state, "A3", "SKILL", "B1").chasers).toBe(4)
			t.expect(#BattleSim.previewChain(state, "A3", "ATTACK", "B1").chasers).toBe(4)
			t.expect(#BattleSim.previewChain(state, "A1", "SKILL", "B3").chasers).toBe(0)
			F.stepUntilAwaiting(state, "A1")
			local events = BattleSim.step(state, { slot = "SKILL", targetId = "B3" })
			t.expect(#F.ofType(events, "HIT_LANDED")).toBe(8)
			t.expect(#F.ofType(events, "COMBO_STATE_BLOCKED")).toBe(1)
			t.expect(#F.ofType(events, "CHASE_TRIGGERED")).toBe(0)
		end)

		t.it("lowest slot wins when two units chase the same state", function()
			local team = {
				F.unit({ kit = { ATTACK = starter("HIGH_FLOAT") } }),
				chaser("early", "HIGH_FLOAT", nil),
				chaser("late", "HIGH_FLOAT", nil),
			}
			local state = BattleSim.new(team, F.dummies(1), 1, { manual = { A = true } })
			F.stepUntilAwaiting(state, "A1")
			local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			t.expect(table.concat(chaseOrder(events), ",")).toBe("A2")
		end)

		t.it("each unit chases at most once per chain, the starter included", function()
			-- A1 starts HIGH_FLOAT and chases LOW_FLOAT -> HIGH_FLOAT; A2 chases HIGH_FLOAT -> LOW_FLOAT.
			local team = {
				F.unit({
					kit = {
						ATTACK = starter("HIGH_FLOAT"),
						CHASE = F.move("CHASE", {
							triggers = { "LOW_FLOAT" },
							effects = { { op = "DAMAGE" }, { op = "COMBO", state = "HIGH_FLOAT" } },
						}),
					},
				}),
				chaser("b", "HIGH_FLOAT", "LOW_FLOAT"),
			}
			local state = BattleSim.new(team, F.dummies(1), 1, { manual = { A = true } })
			F.stepUntilAwaiting(state, "A1")
			local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			t.expect(table.concat(chaseOrder(events), ",")).toBe("A2,A1")
		end)

		t.it("everybody can chase in every chain, also twice in one round", function()
			local team = { F.unit({ kit = { ATTACK = starter("HIGH_FLOAT") } }), chaser("b", "HIGH_FLOAT", nil) }
			local state = BattleSim.new(team, F.dummies(1), 1, { manual = { A = true } })
			F.stepUntilAwaiting(state, "A1")
			t.expect(#F.ofType(BattleSim.step(state, { slot = "ATTACK", targetId = "B1" }), "CHASE_TRIGGERED")).toBe(1)
			state.units.A1.bar = 1
			F.stepUntilAwaiting(state, "A1")
			t.expect(state.round).toBe(1)
			t.expect(#F.ofType(BattleSim.step(state, { slot = "ATTACK", targetId = "B1" }), "CHASE_TRIGGERED")).toBe(1)
		end)

		t.it("AoE: only the primary target gets the combo state and the chase", function()
			local aoe = starter("KNOCKDOWN", { target = "AOE_ENEMY" })
			local team = { F.unit({ kit = { ATTACK = aoe } }), chaser("b", "KNOCKDOWN", nil) }
			local state = BattleSim.new(team, F.dummies(3), 1, { manual = { A = true } })
			F.stepUntilAwaiting(state, "A1")
			local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B2" })
			local applied = F.ofType(events, "COMBO_STATE_APPLIED")
			t.expect(#applied).toBe(1)
			t.expect(applied[1].target).toBe("B2")
			t.expect(F.ofType(events, "CHASE_TRIGGERED")[1].target).toBe("B2")
			-- ...but every enemy took damage.
			local hit = {}
			for _, e in F.ofType(events, "HIT_LANDED") do
				hit[e.target] = true
			end
			t.expect(hit.B1 and hit.B2 and hit.B3).toBeTruthy()
		end)

		t.it("only four heroes in a chain end it with a strike: 60% on the target, 25% on the others", function()
			for heroes = 2, 4 do
				local states = { "HIGH_FLOAT", "KNOCKDOWN", "KNOCKBACK" }
				local team = { F.unit({ kit = { ATTACK = starter("HIGH_FLOAT") } }) }
				for i = 1, heroes - 1 do
					team[i + 1] = chaser("c" .. i, states[i], states[i + 1])
				end
				local state = BattleSim.new(team, F.dummies(3), 1, { manual = { A = true } })
				F.stepUntilAwaiting(state, "A1")
				local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B2" })
				local finish = F.ofType(events, "TEAM_FINISH")
				t.expect(#finish).toBe(if heroes == 4 then 1 else 0)
				if heroes == 4 then
					t.expect(finish[1].unit).toBe("A" .. heroes)
					local hits = F.ofType(events, "HIT_LANDED")
					local taken = {}
					for i = #hits - 2, #hits do
						taken[hits[i].target] = hits[i].damage
					end
					t.expect(taken).toEqual({ B1 = 25, B2 = 60, B3 = 25 })
					t.expect(finish[1].targets).toEqual({ "B2", "B1", "B3" })
				end
			end
		end)

		t.it("a full chain that knocks its target out still ends with the strike, on those left", function()
			local team = {
				F.unit({ kit = { ATTACK = starter("HIGH_FLOAT") } }),
				chaser("b", "HIGH_FLOAT", "KNOCKDOWN"),
				chaser("c", "KNOCKDOWN", "KNOCKBACK"),
				chaser("d", "KNOCKBACK", nil),
			}
			-- The starter and three chases of 100 each: the last one brings B2 down.
			local function play(others: number)
				local enemies = { F.unit({ stats = { hp = 350 } }) }
				for i = 1, others do
					table.insert(enemies, if i == 1 then 1 else #enemies + 1, F.unit())
				end
				local state = BattleSim.new(team, enemies, 1, { manual = { A = true } })
				F.stepUntilAwaiting(state, "A1")
				local target = if others > 0 then "B2" else "B1"
				local events = BattleSim.step(state, { slot = "ATTACK", targetId = target })
				t.expect(table.concat(chaseOrder(events), ",")).toBe("A2,A3,A4")
				t.expect(state.units[target].alive).toBe(false)
				return events
			end
			local events = play(2)
			local finish = F.ofType(events, "TEAM_FINISH")
			t.expect(#finish).toBe(1)
			t.expect(finish[1].target).toBe("B1")
			t.expect(finish[1].targets).toEqual({ "B1", "B3" })
			local hits = F.ofType(events, "HIT_LANDED")
			t.expect(hits[#hits - 1].target .. hits[#hits - 1].damage).toBe("B160")
			t.expect(hits[#hits].target .. hits[#hits].damage).toBe("B325")
			-- Nobody left to strike: the battle is simply won.
			t.expect(#F.ofType(play(0), "TEAM_FINISH")).toBe(0)
		end)

		t.it("the chain stops when the target dies", function()
			local team = {
				F.unit({ kit = { ATTACK = starter("HIGH_FLOAT") } }),
				chaser("b", "HIGH_FLOAT", "KNOCKDOWN"),
				chaser("c", "KNOCKDOWN", nil),
			}
			local enemies = { F.unit({ stats = { hp = 150 } }), F.unit() }
			local state = BattleSim.new(team, enemies, 1, { manual = { A = true } })
			F.stepUntilAwaiting(state, "A1")
			local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			t.expect(#F.ofType(events, "UNIT_DEFEATED")).toBe(1)
			t.expect(table.concat(chaseOrder(events), ",")).toBe("A2")
			t.expect(state.units.A3.chased).toBe(false)
		end)

		t.it("stunned units can't chase; silenced units can", function()
			local team = { F.unit({ kit = { ATTACK = starter("HIGH_FLOAT") } }), chaser("b", "HIGH_FLOAT", nil) }
			local state = BattleSim.new(team, F.dummies(1), 1, { manual = { A = true } })
			F.stepUntilAwaiting(state, "A1")
			state.units.A2.statuses.STUN = { id = "STUN", duration = 1, stacks = 1, value = 0 }
			t.expect(#F.ofType(BattleSim.step(state, { slot = "ATTACK", targetId = "B1" }), "CHASE_TRIGGERED")).toBe(0)

			local state2 = BattleSim.new(team, F.dummies(1), 1, { manual = { A = true } })
			F.stepUntilAwaiting(state2, "A1")
			state2.units.A2.statuses.SILENCE = { id = "SILENCE", duration = 2, stacks = 1, value = 0 }
			t.expect(#F.ofType(BattleSim.step(state2, { slot = "ATTACK", targetId = "B1" }), "CHASE_TRIGGERED")).toBe(1)
		end)

		t.it("the target's combo state clears as soon as the combo ends", function()
			local team = { F.unit({ kit = { ATTACK = starter("KNOCKBACK") } }) }
			local state = BattleSim.new(team, F.dummies(1), 1, { manual = { A = true, B = true } })
			F.stepUntilAwaiting(state, "A1")
			local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			t.expect(state.units.B1.comboState).toBe(nil)
			local cleared = F.ofType(events, "COMBO_STATE_CLEARED")
			t.expect(#cleared).toBe(1)
			t.expect(cleared[1].target).toBe("B1")
			t.expect(cleared[1].state).toBe("KNOCKBACK")
		end)

		t.it("a chain's final state clears once the chain ends", function()
			local team =
				{ F.unit({ kit = { ATTACK = starter("HIGH_FLOAT") } }), chaser("b", "HIGH_FLOAT", "KNOCKDOWN") }
			local state = BattleSim.new(team, F.dummies(1), 1, { manual = { A = true } })
			F.stepUntilAwaiting(state, "A1")
			local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			t.expect(state.units.B1.comboState).toBe(nil)
			local cleared = F.ofType(events, "COMBO_STATE_CLEARED")
			t.expect(#cleared).toBe(1)
			t.expect(cleared[1].state).toBe("KNOCKDOWN")
		end)

		t.it("state-immune targets block the combo state and the chain", function()
			local team = { F.unit({ kit = { ATTACK = starter("KNOCKDOWN") } }), chaser("b", "KNOCKDOWN", nil) }
			local immune = F.unit({ passive = { id = "p", name = "p", immuneComboStates = { "KNOCKDOWN" } } })
			local state = BattleSim.new(team, { immune }, 1, { manual = { A = true } })
			F.stepUntilAwaiting(state, "A1")
			local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			t.expect(#F.ofType(events, "COMBO_STATE_BLOCKED")).toBe(1)
			t.expect(#F.ofType(events, "CHASE_TRIGGERED")).toBe(0)
		end)

		t.it("previewChain predicts the real chain", function()
			local teamA = Snapshot.team({ "gale_ronin", "flame_fist", "iron_monk", "venom_shade" })
			local state = BattleSim.new(teamA, F.dummies(4), 1, { manual = { A = true } })
			F.stepUntilAwaiting(state, "A1")
			local preview = BattleSim.previewChain(state, "A1", "ATTACK", "B1")
			t.expect(table.concat(preview.chasers, ",")).toBe("A2,A3,A4,A1")
			t.expect(preview.totalHits).toBe(16)
			local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			t.expect(table.concat(chaseOrder(events), ",")).toBe("A2,A3,A4,A1")
		end)
	end)
end
