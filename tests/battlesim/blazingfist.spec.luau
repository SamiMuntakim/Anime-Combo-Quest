--!strict
-- Blazing Fist: a weak Burn that every new one makes a turn longer, rolled hit by hit, and a body
-- of fire that enemy moves may pass through.

local Awakening = require("../../src/shared/Content/Awakening")
local BattleSim = require("../../src/shared/BattleSim")
local F = require("../lib/Fixtures")
local Moves = require("../../src/shared/Data/Moves")
local Passives = require("../../src/shared/Data/Passives")
local Snapshot = require("../../src/shared/Content/Snapshot")

local function fist(): any
	local unit = Snapshot.unit("blazing_fist") :: any
	unit.stats = { hp = 10000, atk = 1000, def = 0, critRate = 0, critDmg = 1.5 }
	unit.element = "WIND"
	return unit
end

local function start(teamA: any, teamB: any, seed: number?): any
	local state = BattleSim.new(teamA, teamB, (seed or 1) * 2654435761 % 2 ^ 32, { manual = { A = true } })
	F.stepUntilAwaiting(state, "A1")
	return state
end

local function tough(count: number): any
	local team = {}
	for i = 1, count do
		team[i] = F.unit({ stats = { hp = 1000000 } })
	end
	return team
end

return function(t)
	t.describe("Blazing Fist", function()
		t.it("Fireflies Burns everyone for 12% of his ATK over 2 turns, and 1 more if they burn already", function()
			local state = start({ fist() }, tough(3))
			state.units.B2.statuses.BURN = { id = "BURN", duration = 1, stacks = 1, value = 300 }
			BattleSim.step(state, { slot = "SKILL", targetId = "B1" } :: any)
			local units = state.units
			t.expect(units.B1.statuses.BURN.value).toBe(120)
			t.expect(units.B1.statuses.BURN.duration).toBe(2)
			t.expect(units.B2.statuses.BURN.duration).toBe(2)
			t.expect(units.B2.statuses.BURN.value).toBe(300) -- never weaker
			t.expect(units.B3.statuses.BURN.stacks).toBe(1)
		end)

		t.it("Afterburn rolls its Burn for each of the 6 hits", function()
			local none, longest, turns = 0, 0, 0
			for seed = 1, 200 do
				local state = start({ fist() }, tough(1), seed)
				state.units.A1.cooldowns.ULT = 0
				BattleSim.step(state, { slot = "ULT", targetId = "B1" } :: any)
				local burn = state.units.B1.statuses.BURN
				none += if burn then 0 else 1
				local length = if burn then burn.duration else 0
				longest = math.max(longest, length)
				turns += length
			end
			-- 0.7^6 = 12% stay clear; 1.8 successes on average, and the first is worth 2 turns.
			t.expect(none > 8 and none < 44).toBe(true)
			t.expect(longest >= 4 and longest <= 7).toBe(true)
			t.expect(turns / 200 > 2.3 and turns / 200 < 3.1).toBe(true)
		end)

		t.it("Fire Body lets about 1 in 5 enemy moves pass, with everything they do", function()
			local striker = F.unit({
				kit = {
					ATTACK = F.move(
						"ATTACK",
						{ effects = { { op = "DAMAGE", mult = 0.01 }, { op = "STATUS", status = "POISON" } } }
					),
				},
			})
			local passed = 0
			for seed = 1, 300 do
				local state = start({ striker }, { fist() }, seed)
				local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" } :: any)
				if #F.ofType(events :: any, "MOVE_DODGED") > 0 then
					passed += 1
					t.expect(#F.ofType(events :: any, "HIT_LANDED")).toBe(0)
					t.expect(state.units.B1.statuses.POISON).toBe(nil)
				end
			end
			t.expect(passed > 40 and passed < 80).toBe(true)
		end)

		t.it("Downpour picks a downed enemy up into Low Float", function()
			local chase = Moves.blazing_fist_chase
			t.expect(chase.triggers).toEqual({ "KNOCKDOWN", "KNOCKBACK" })
			t.expect(chase.effects[#chase.effects].state).toBe("LOW_FLOAT")
		end)

		t.it("awakening raises the chance as its text says", function()
			local better = Awakening.passive(Passives.blazing_fist_passive)
			local shown = tonumber(string.match(better.text :: string, "([%d%.]+)%%")) :: number
			t.expect(math.abs((better.evade :: number) * 100 - shown) < 0.06).toBe(true)
		end)
	end)
end
