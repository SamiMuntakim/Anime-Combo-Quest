--!strict
local BattleSim = require("../../src/shared/BattleSim")
local Fixtures = require("../lib/Fixtures")

local F = Fixtures
local Config = BattleSim.Config

-- Unit whose ATTACK applies the given extra effects after a 1x hit.
local function withAttack(effects: { any }, fields: { [string]: any }?)
	local all: { any } = { { op = "DAMAGE", mult = 1 } }
	for _, e in effects do
		table.insert(all, e)
	end
	local f = fields or {}
	f.kit = f.kit or {}
	f.kit.ATTACK = F.move("ATTACK", { effects = all })
	return F.unit(f)
end

-- A1 attacks B1 once (manual), returns that turn's events.
local function attackOnce(teamA, teamB)
	local state = BattleSim.new(teamA, teamB, 1, { manual = { A = true } })
	F.stepUntilAwaiting(state, "A1")
	return state, BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
end

return function(t)
	t.describe("Dodge and Nightmare", function()
		local dodge = F.move("SKILL", {
			target = "SELF",
			hits = 0,
			effects = { { op = "STATUS", status = "DODGE", duration = 2 } },
		})
		-- A1 readies a dodge, then B1 acts with `move` against A1.
		local function versus(move: any)
			local a = F.unit({ kit = { SKILL = dodge } })
			local b = F.unit({ kit = { ATTACK = move } })
			local state = BattleSim.new({ a, F.unit() }, { b }, 1, { manual = { A = true, B = true } })
			F.stepUntilAwaiting(state, "A1")
			BattleSim.step(state, { slot = "SKILL" })
			F.stepUntilAwaiting(state, "B1")
			t.expect(BattleSim.previewChain(state, "B1", "ATTACK", "A1").totalHits).toBe(0)
			return state, BattleSim.step(state, { slot = "ATTACK", targetId = "A1" })
		end
		local effects = {
			{ op = "DAMAGE", mult = 1 },
			{ op = "STATUS", status = "BURN" },
			{ op = "COMBO", state = "HIGH_FLOAT" },
		}

		t.it("avoids one whole move, then is used up", function()
			local state, events = versus(F.move("ATTACK", { effects = effects }))
			t.expect(#F.ofType(events, "MOVE_DODGED")).toBe(1)
			t.expect(#F.ofType(events, "HIT_LANDED")).toBe(0)
			t.expect(#F.ofType(events, "COMBO_STATE_APPLIED")).toBe(0)
			t.expect(next(state.units.A1.statuses)).toBe(nil)
			F.stepUntilAwaiting(state, "B1")
			events = BattleSim.step(state, { slot = "ATTACK", targetId = "A1" })
			t.expect(#F.ofType(events, "HIT_LANDED")).toBe(1)
		end)

		t.it("avoids area moves too, but only for the unit that dodges", function()
			local _, events = versus(F.move("ATTACK", { target = "AOE_ENEMY", effects = effects }))
			local hits = F.ofType(events, "HIT_LANDED")
			t.expect(#hits).toBe(1)
			t.expect(hits[1].target).toBe("A2")
		end)

		t.it("covers two enemy turns if nothing sets it off", function()
			local a = F.unit({ kit = { SKILL = dodge } })
			local state = BattleSim.new({ a, F.unit() }, F.dummies(1), 1, { manual = { A = true, B = true } })
			F.stepUntilAwaiting(state, "A1")
			BattleSim.step(state, { slot = "SKILL" })
			for _, left in { 1, 0 } do
				F.stepUntilAwaiting(state, "B1")
				BattleSim.step(state, { slot = "ATTACK", targetId = "A2" })
				F.stepUntilAwaiting(state, "A1")
				local status = state.units.A1.statuses.DODGE
				t.expect(if status then status.duration else 0).toBe(left)
				BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			end
		end)

		t.it("ignoreDef skips Defense, and ULT_CHARGE shortens the Ult cooldown", function()
			local attack = F.move("ATTACK", {
				effects = { { op = "DAMAGE", mult = 1, ignoreDef = true }, { op = "ULT_CHARGE", count = 1 } },
			})
			local tank = F.unit({ stats = { def = 500 } })
			local state = BattleSim.new(
				{ F.unit({ kit = { ATTACK = attack } }) },
				{ tank },
				1,
				{ manual = { A = true } }
			)
			F.stepUntilAwaiting(state, "A1")
			local before = state.units.A1.cooldowns.ULT
			local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			t.expect(F.ofType(events, "HIT_LANDED")[1].damage).toBe(100)
			t.expect(state.units.A1.cooldowns.ULT).toBe(before - 1)
		end)
	end)

	t.describe("Statuses", function()
		t.it(
			"Burn ticks from caster ATK at the target's turn start, twice, and refreshes instead of stacking",
			function()
				local state = attackOnce({ withAttack({ { op = "STATUS", status = "BURN" } }) }, F.dummies(1))
				local burn = state.units.B1.statuses.BURN
				t.expect(burn and burn.value).toBe(math.floor(100 * Config.BURN_ATK_MULT))
				local ticks = 0
				for _ = 1, 8 do
					for _, e in F.ofType(BattleSim.step(state), "STATUS_TICK") do
						if e.target == "B1" then
							ticks += 1
						end
					end
					if state.phase == "AWAIT_ACTION" then
						break
					end
				end
				t.expect(ticks).toBe(1) -- B1's first turn
				BattleSim.step(state, { slot = "ATTACK", targetId = "B1" }) -- re-apply: refresh
				t.expect(state.units.B1.statuses.BURN.stacks).toBe(1)
				t.expect(state.units.B1.statuses.BURN.duration).toBe(2)
			end
		)

		t.it("Poison stacks to 3, or 4 with the passive, and scales off target max HP", function()
			local poisoner = withAttack({ { op = "STATUS", status = "POISON" } })
			local state = BattleSim.new({ poisoner }, F.dummies(1), 1, { manual = { A = true } })
			for _ = 1, 5 do
				F.stepUntilAwaiting(state, "A1")
				BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			end
			t.expect(state.units.B1.statuses.POISON.stacks).toBe(3)

			local deep = withAttack(
				{ { op = "STATUS", status = "POISON" } },
				{ passive = { id = "p", name = "p", poisonMaxStacks = 4 } }
			)
			local state2 = BattleSim.new({ deep }, F.dummies(1), 1, { manual = { A = true } })
			for _ = 1, 5 do
				F.stepUntilAwaiting(state2, "A1")
				BattleSim.step(state2, { slot = "ATTACK", targetId = "B1" })
			end
			t.expect(state2.units.B1.statuses.POISON.stacks).toBe(4)

			local tick = F.ofType(BattleSim.step(state2), "STATUS_TICK")[1]
			t.expect(tick.damage).toBe(math.floor(100000 * Config.POISON_MAX_HP_PCT * 4))
		end)

		t.it("Shields absorb first, the bigger shield is kept, and break at 0", function()
			local state = BattleSim.new(F.dummies(1), F.dummies(1), 1, { manual = { A = true } })
			F.stepUntilAwaiting(state, "A1")
			local Statuses = require("../../src/shared/BattleSim/Statuses")
			Statuses.apply(state, state.units.B1, "SHIELD", { value = 30 })
			t.expect(Statuses.apply(state, state.units.B1, "SHIELD", { value = 20 })).toBe(false)
			local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			local hit = F.ofType(events, "HIT_LANDED")[1]
			t.expect(hit.damage).toBe(100)
			t.expect(hit.shieldAbsorbed).toBe(30)
			t.expect(state.units.B1.hp).toBe(100000 - 70)
			t.expect(#F.ofType(events, "SHIELD_BROKEN")).toBe(1)
		end)

		t.it("Attack Up and Attack Down cancel out; Defense Down raises damage taken", function()
			local state = BattleSim.new(F.dummies(1), F.dummies(1), 1, { manual = { A = true } })
			F.stepUntilAwaiting(state, "A1")
			local a, b = state.units.A1, state.units.B1
			a.statuses.ATTACK_UP = { id = "ATTACK_UP", duration = 2, stacks = 1, value = 0 }
			a.statuses.ATTACK_DOWN = { id = "ATTACK_DOWN", duration = 2, stacks = 1, value = 0 }
			b.stats.def = Config.K
			b.statuses.DEFENSE_DOWN = { id = "DEFENSE_DOWN", duration = 2, stacks = 1, value = 0 }
			local hit = F.ofType(BattleSim.step(state, { slot = "ATTACK", targetId = "B1" }), "HIT_LANDED")[1]
			-- 100 ATK × K / (K + K/2)
			t.expect(hit.damage).toBe(66)
		end)

		t.it("Taunt forces enemies to target the taunter", function()
			local state = BattleSim.new(F.dummies(1), F.dummies(3), 1, { manual = { A = true } })
			F.stepUntilAwaiting(state, "A1")
			state.units.B3.statuses.TAUNT = { id = "TAUNT", duration = 2, stacks = 1, value = 0 }
			local actions = BattleSim.legalActions(state, "A1")
			t.expect(table.concat(actions[1].targets, ",")).toBe("B3")
			local _, _, err = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			t.expect(err).toBe("ILLEGAL_TARGET")
		end)

		t.it("Counterattack fires once per enemy turn, after the chain, without combo states", function()
			local starter = F.move("ATTACK", {
				effects = { { op = "DAMAGE", mult = 1 }, { op = "COMBO", state = "HIGH_FLOAT" } },
			})
			local chaserKit = F.move("CHASE", { triggers = { "HIGH_FLOAT" } })
			local teamA = { F.unit({ kit = { ATTACK = starter } }), F.unit({ kit = { CHASE = chaserKit } }) }
			local counterUnit = F.unit({
				kit = {
					ATTACK = F.move("ATTACK", {
						effects = { { op = "DAMAGE", mult = 1 }, { op = "COMBO", state = "KNOCKDOWN" } },
					}),
				},
			})
			local state = BattleSim.new(teamA, { counterUnit }, 1, { manual = { A = true } })
			F.stepUntilAwaiting(state, "A1")
			state.units.B1.statuses.COUNTERATTACK = { id = "COUNTERATTACK", duration = 2, stacks = 1, value = 0 }
			local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })

			local counters = F.ofType(events, "COUNTERATTACK_TRIGGERED")
			t.expect(#counters).toBe(1)
			t.expect(counters[1].target).toBe("A1") -- the first unit that hit it

			local counterIndex, chaseIndex = 0, 0
			for i, e in events do
				if e.type == "COUNTERATTACK_TRIGGERED" then
					counterIndex = i
				elseif e.type == "CHASE_TRIGGERED" then
					chaseIndex = i
				end
			end
			t.expect(counterIndex > chaseIndex).toBeTruthy()

			local counterHit = events[counterIndex + 1]
			t.expect(counterHit.type).toBe("HIT_LANDED")
			t.expect(counterHit.damage).toBe(math.floor(100 * Config.COUNTER_MULT))
			t.expect(state.units.A1.comboState).toBe(nil) -- counters never apply combo states
		end)

		t.it("Cleanse removes the most disruptive debuff first", function()
			local healer = F.unit({
				kit = {
					SKILL = F.move("SKILL", {
						target = "SINGLE_ALLY",
						hits = 0,
						effects = { { op = "CLEANSE", count = 1 } },
					}),
				},
			})
			local state = BattleSim.new({ healer }, F.dummies(1), 1, { manual = { A = true } })
			F.stepUntilAwaiting(state, "A1")
			local a = state.units.A1
			a.statuses.BURN = { id = "BURN", duration = 2, stacks = 1, value = 1 }
			a.statuses.SILENCE = { id = "SILENCE", duration = 2, stacks = 1, value = 0 }
			-- Silenced units can't use Skill, so remove SILENCE via a direct cleanse call instead.
			local Statuses = require("../../src/shared/BattleSim/Statuses")
			t.expect(Statuses.cleanse(state, a, 1)).toBe(1)
			t.expect(a.statuses.SILENCE).toBe(nil)
			t.expect(a.statuses.BURN ~= nil).toBeTruthy()
		end)

		t.it("Regen heals a % of max HP at turn start", function()
			local state = BattleSim.new(F.dummies(1), F.dummies(1), 1)
			local a = state.units.A1
			a.hp = 1000
			a.statuses.REGEN = { id = "REGEN", duration = 2, stacks = 1, value = 0 }
			local heal = F.ofType(BattleSim.step(state), "HEAL_APPLIED")[1]
			t.expect(heal.amount).toBe(math.floor(100000 * Config.REGEN_MAX_HP_PCT))
		end)
	end)
end
