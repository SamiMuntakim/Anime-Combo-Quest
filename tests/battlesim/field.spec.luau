--!strict
-- Rules of the battlefield (docs/01-gameplay/enemy-toolbox.md).

local BattleSim = require("../../src/shared/BattleSim")
local F = require("../lib/Fixtures")

local function battle(field: { [string]: any }, a: any?, b: any?, seed: number?): any
	field.id, field.name, field.text = "test_field", "Test Field", "A rule."
	return BattleSim.new(
		a or F.dummies(2),
		b or F.dummies(2),
		seed or 1,
		{ manual = { A = true, B = true }, field = field :: any }
	)
end

-- Plays basic Attacks until `rounds` rounds are over and returns the log.
local function play(state: any, rounds: number): { any }
	local log = {}
	while state.phase ~= "ENDED" do
		local events, awaiting = BattleSim.step(state)
		if awaiting then
			local more = BattleSim.step(state, { slot = "ATTACK", targetId = awaiting.actions[1].targets[1] })
			table.move(more, 1, #more, #events + 1, events)
		end
		table.move(events, 1, #events, #log + 1, log)
		if state.round > rounds then
			break
		end
	end
	return log
end

local function chasers(): { any }
	local function link(from: string, to: string): any
		return F.unit({
			kit = {
				ATTACK = F.move("ATTACK", {
					effects = { { op = "DAMAGE", mult = 1 }, { op = "COMBO", state = "HIGH_FLOAT" } },
				}),
				CHASE = F.move("CHASE", {
					triggers = { from },
					effects = { { op = "DAMAGE", mult = 1 }, { op = "COMBO", state = to } },
				}),
			},
		})
	end
	return { link("HIGH_FLOAT", "LOW_FLOAT"), link("LOW_FLOAT", "HIGH_FLOAT") }
end

return function(t)
	t.describe("Battlefield", function()
		t.it("pulses come in the rounds they are due, for the units they name", function()
			local LEAK = { { op = "DAMAGE", scale = "MAX_HP", mult = 0.01 } }
			local state = battle({
				pulses = {
					{ every = 2, on = "ALL", effects = LEAK },
					{ every = 3, from = 1, on = "B", name = "Only B", effects = LEAK },
				},
			})
			local rounds, round = {}, 0
			for _, e in play(state, 6) do
				if e.type == "ROUND_START" then
					round = e.round
				elseif e.type == "FIELD_TRIGGERED" then
					table.insert(rounds, `{round} {e.name} {#e.targets}`)
				end
			end
			t.expect(table.concat(rounds, ", "))
				.toBe("1 Only B 2, 2 Test Field 4, 4 Test Field 4, 4 Only B 2, 6 Test Field 4, 7 Only B 2")
		end)

		t.it("picks one unit of each side, or the lowest, or a row", function()
			local function hit(on: string, seed: number): string
				local state = battle(
					{ pulses = { { on = on, effects = { { op = "DAMAGE", scale = "MAX_HP", mult = 0.5 } } } } },
					nil,
					nil,
					seed
				)
				state.units.A2.hp, state.units.B1.hp = 60000, 70000
				local events = BattleSim.step(state)
				return table.concat(F.ofType(events, "FIELD_TRIGGERED")[1].targets, ",")
			end
			t.expect(hit("LOWEST", 1)).toBe("A2")
			t.expect(hit("LOWEST_EACH", 1)).toBe("A2,B1")
			t.expect(hit("FRONT", 1)).toBe("A1,B1")
			t.expect(hit("BACK", 1)).toBe("A2,B2")
			local seen = {}
			for seed = 1, 40 do
				seen[hit("RANDOM", seed * 7919)] = true
				t.expect(string.match(hit("RANDOM_EACH", seed), "^A%d,B%d$") ~= nil).toBe(true)
			end
			t.expect(seen.A1 and seen.A2 and seen.B1 and seen.B2).toBe(true)
		end)

		t.it("a pulse can end the battle before anyone moves", function()
			local state =
				battle({ pulses = { { on = "B", effects = { { op = "DAMAGE", scale = "MAX_HP", mult = 1 } } } } })
			local events = BattleSim.step(state)
			t.expect(state.winner).toBe("A")
			t.expect(events[#events].type).toBe("BATTLE_END")
			t.expect(#F.ofType(events, "TURN_START")).toBe(0)
		end)

		t.it("changes stats for an element or a side", function()
			local state = battle(
				{ stats = { { element = "FIRE", atk = 0.5, critRate = 0.1 }, { side = "B", hp = -0.2 } } },
				{ F.unit({ element = "FIRE" }), F.unit() }
			)
			t.expect(state.units.A1.stats.atk).toBe(150)
			t.expect(state.units.A1.stats.critRate).toBeCloseTo(0.1)
			t.expect(state.units.A2.stats.atk).toBe(100)
			t.expect(state.units.B2.maxHp).toBe(80000)
			t.expect(state.units.B2.hp).toBe(80000)
		end)

		t.it("cuts healing, Regen included", function()
			local state = battle({ healing = -0.5 })
			local unit = state.units.A1
			unit.hp = 1000
			unit.statuses.REGEN = { id = "REGEN", duration = 2, stacks = 1, value = 0 }
			F.stepUntilAwaiting(state, "A1")
			t.expect(unit.hp).toBe(1000 + 5000)
		end)

		t.it("allows no Ults before a round", function()
			local state = battle({ ultFrom = 3 })
			for round = 1, 3 do
				F.stepUntilAwaiting(state, "A1")
				state.units.A1.cooldowns.ULT = 0
				local slots = {}
				for _, action in BattleSim.legalActions(state, "A1") do
					slots[action.slot] = true
				end
				t.expect(slots.ULT == true).toBe(round == 3)
				t.expect(BattleSim.suggest(state, "A1").slot).toBe(if round == 3 then "ULT" else "SKILL")
				BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			end
		end)

		t.it("makes chains longer or shorter, and the preview knows", function()
			for limit, field in
				{
					[2] = {},
					[4] = { chases = 2 },
					[3] = { chases = 2, chainLimit = 3 },
					[1] = { chainLimit = 1 },
				} :: { [number]: any }
			do
				local state = battle(field, chasers())
				F.stepUntilAwaiting(state, "A1")
				t.expect(#BattleSim.previewChain(state, "A1", "ATTACK", "B1").chasers).toBe(limit)
				local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
				t.expect(#F.ofType(events, "CHASE_TRIGGERED")).toBe(limit)
			end
		end)

		t.it("makes the later chases of a chain hit harder", function()
			local state = battle({ longChain = { from = 2, bonus = 0.3 } }, chasers())
			F.stepUntilAwaiting(state, "A1")
			local hits = F.ofType(BattleSim.step(state, { slot = "ATTACK", targetId = "B1" }), "HIT_LANDED")
			t.expect(hits[1].damage).toBe(100)
			t.expect(hits[2].damage).toBe(100)
			t.expect(hits[3].damage).toBe(130)
		end)

		t.it("is named in the log, and only then", function()
			local state = battle({})
			t.expect(state.events[1].field.name).toBe("Test Field")
			t.expect(BattleSim.new(F.dummies(1), F.dummies(1), 1).events[1].field).toBe(nil)
		end)
	end)
end
