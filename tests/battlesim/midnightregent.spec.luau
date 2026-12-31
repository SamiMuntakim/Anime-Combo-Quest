--!strict
-- Midnight Regent: Charm for one enemy with Silence for its neighbors, an Ult that steals a
-- turn bar, and an Ult that comes sooner when somebody cleanses his work.

local BattleSim = require("../../src/shared/BattleSim")
local F = require("../lib/Fixtures")
local Snapshot = require("../../src/shared/Content/Snapshot")

local function regent(): any
	local unit = Snapshot.unit("midnight_regent") :: any
	unit.stats = { hp = 10000, atk = 1000, def = 0, critRate = 0, critDmg = 1.5 }
	unit.element = "WIND"
	return unit
end

local function start(teamA: any, teamB: any, manual: boolean?): any
	local state = BattleSim.new(teamA, teamB, 1, { manual = { A = manual ~= false } })
	if manual ~= false then
		F.stepUntilAwaiting(state, "A1")
	end
	return state
end

local function act(state: any, slot: string, targetId: string?): { any }
	return (BattleSim.step(state, { slot = slot, targetId = targetId } :: any))
end

-- Its Attack takes `count` debuffs off its whole team.
local function cleanser(count: number): any
	return F.unit({
		kit = {
			ATTACK = F.move(
				"ATTACK",
				{ target = "AOE_ALLY", hits = 0, effects = { { op = "CLEANSE", count = count } } }
			),
			SKILL = F.move("SKILL", { initialCooldown = 99 }),
			ULT = F.move("ULT", { initialCooldown = 99 }),
		},
	})
end

return function(t)
	t.describe("Midnight Regent", function()
		t.it("Royal Fork Charms the target and Silences only its neighbors for their next turn", function()
			local state = start({ regent() }, F.dummies(4))
			local events = act(state, "SKILL", "B2")
			local units = state.units
			t.expect(#F.ofType(events, "HIT_LANDED")).toBe(0)
			t.expect(units.B2.statuses.CHARM ~= nil).toBe(true)
			t.expect(units.B2.statuses.SILENCE).toBe(nil)
			t.expect(units.B1.statuses.SILENCE ~= nil).toBe(true)
			t.expect(units.B3.statuses.SILENCE ~= nil).toBe(true)
			t.expect(next(units.B4.statuses)).toBe(nil)

			local cast: { [string]: string } = {}
			local seen = F.stepUntilAwaiting(state, "A1")
			for _, e in F.ofType(seen :: any, "ACTION_CAST") do
				cast[e.caster] = e.slot
			end
			t.expect(cast.B1).toBe("ATTACK")
			t.expect(cast.B2).toBe(nil)
			t.expect(cast.B3).toBe("ATTACK")
			t.expect(cast.B4).toBe("SKILL")
			BattleSim.step(state, { slot = "ATTACK", targetId = "B4" } :: any)
			BattleSim.step(state)
			t.expect(units.B1.statuses.SILENCE).toBe(nil)
		end)

		t.it("Checkmate takes half a turn bar and gives it to the ally who acts soonest", function()
			local state = start({ regent(), F.unit() }, F.dummies(2))
			state.units.A1.cooldowns.ULT = 0
			state.units.B1.bar, state.units.A2.bar = 0.9, 0.3
			local events = act(state, "ULT", "B1")
			local bars = {}
			for _, e in F.ofType(events :: any, "BAR_CHANGED") do
				bars[e.target] = math.round(e.bar * 100)
			end
			t.expect(bars).toEqual({ B1 = 40, A2 = 80 })
			t.expect(state.units.B1.statuses.CHARM).toBe(nil)
		end)

		t.it("Contingency: one enemy cleanse a round readies his Ult 1 turn sooner", function()
			local state = start({ regent() }, { cleanser(9), F.unit(), cleanser(9) })
			local a1 = state.units.A1
			a1.cooldowns.ULT = 9
			act(state, "SKILL", "B2") -- B1 and B3 are Silenced, and cleanse everybody one after the other
			local events = BattleSim.step(state)
			t.expect(#F.ofType(events, "PASSIVE_TRIGGERED")).toBe(1)
			t.expect(a1.cooldowns.ULT).toBe(8)
			state.units.B2.statuses.SILENCE = { id = "SILENCE", duration = 5, stacks = 1, value = 0, sourceId = "A1" }
			BattleSim.step(state)
			events = BattleSim.step(state)
			t.expect(#F.ofType(events, "STATUS_CLEANSED")).toBe(1)
			t.expect(#F.ofType(events, "PASSIVE_TRIGGERED")).toBe(0)
			t.expect(a1.cooldowns.ULT).toBe(8)
		end)

		t.it("awakened, his own Charm readies his Ult 1 turn sooner, once a round", function()
			for awakening = 0, 1 do
				local unit = Snapshot.unit("midnight_regent", { awakening = awakening })
				local state = start({ unit }, F.dummies(4))
				local a1 = state.units.A1
				a1.cooldowns.ULT = 9
				local events = act(state, "SKILL", "B2")
				t.expect(#F.ofType(events, "PASSIVE_TRIGGERED")).toBe(awakening)
				t.expect(a1.cooldowns.ULT).toBe(9 - awakening)
				-- Again in the same round, and it does nothing.
				a1.cooldowns.SKILL, a1.bar, a1.cooldowns.ULT = 0, 1, 9
				state.units.B4.statuses = {}
				F.stepUntilAwaiting(state, "A1")
				t.expect(state.round).toBe(1)
				a1.cooldowns.SKILL, a1.cooldowns.ULT = 0, 9
				events = act(state, "SKILL", "B4")
				t.expect(state.units.B4.statuses.CHARM ~= nil).toBe(true)
				t.expect(#F.ofType(events, "PASSIVE_TRIGGERED")).toBe(0)
				t.expect(a1.cooldowns.ULT).toBe(9)
			end
			-- The passive everybody starts with stays as it is.
			t.expect((Snapshot.unit("midnight_regent").passive :: any).onInflict).toBe(nil)
		end)

		t.it("Contingency ignores what wears off, other debuffs and what others gave", function()
			local state = start({ regent(), F.unit() }, { F.unit(), cleanser(9) })
			local a1, b2 = state.units.A1, state.units.B2
			a1.cooldowns.ULT = 9
			act(state, "SKILL", "B1") -- the Charm costs B1 its turn, and B2's Silence is taken over by A2
			b2.statuses.SILENCE.sourceId = "A2"
			b2.statuses.ATTACK_DOWN = { id = "ATTACK_DOWN", duration = 5, stacks = 1, value = 0, sourceId = "A1" }
			local events = {}
			BattleSim.step(state)
			F.stepUntilAwaiting(state, "A2")
			act(state, "ATTACK", "B1")
			events = BattleSim.step(state)
			t.expect(#F.ofType(events, "STATUS_CLEANSED") > 0).toBe(true)
			t.expect(#F.ofType(events, "PASSIVE_TRIGGERED")).toBe(0)
			t.expect(a1.cooldowns.ULT).toBe(9)
		end)

		t.it("on auto he forks the enemy with the most neighbors and wastes no Charm", function()
			local state = start({ regent() }, F.dummies(3), false)
			local events = BattleSim.step(state)
			t.expect(F.ofType(events, "ACTION_CAST")[1].primary).toBe("B2")

			state = start({ regent() }, F.dummies(2), false)
			local b1 = state.units.B1
			b1.statuses.CHARM = { id = "CHARM", duration = 1, stacks = 1, value = 0 }
			events = BattleSim.step(state)
			t.expect(F.ofType(events, "ACTION_CAST")[1].primary).toBe("B2")
		end)
	end)
end
