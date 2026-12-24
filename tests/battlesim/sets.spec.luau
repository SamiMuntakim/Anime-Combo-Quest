--!strict
-- What a gear set adds in battle. (A battle without one is what it always was:
-- tests/battlesim/pets compares event logs with those from before.)

local BattleSim = require("../../src/shared/BattleSim")
local Fixtures = require("../lib/Fixtures")
local Gear = require("../../src/shared/Data/Gear")

local F = Fixtures

-- What A1, with or without a set, does with its moves against someone who can't
-- die: every event of `rounds` rounds.
local function fight(setId: string?, fields: any, rounds: number, ally: any?): (any, { any })
	local unit = F.unit(fields)
	unit.set = if setId then Gear.sets[setId].bonus else nil
	return BattleSim.run(
		if ally then { unit, ally } else { unit },
		{ F.unit({ stats = { hp = 9999999, atk = 1 } }) },
		5,
		{ opener = "A", maxRounds = rounds }
	)
end

-- The damage of each hit on B1, by round.
local function hits(log: { any }): { { round: number, damage: number, attacker: string } }
	local out, round = {}, 0
	for _, e in log do
		round = if e.type == "ROUND_START" then e.round else round
		if e.type == "HIT_LANDED" and e.target == "B1" then
			table.insert(out, { round = round, damage = e.damage, attacker = e.attacker })
		end
	end
	return out
end

-- How much more a set makes each hit do, side by side.
local function more(setId: string, fields: any, rounds: number, ally: any?): { { round: number, share: number } }
	local _, plain = fight(nil, fields, rounds, ally)
	local _, with = fight(setId, fields, rounds, ally)
	local a, b, out = hits(plain), hits(with), {}
	assert(#a == #b and #a > 0, "the fights went differently")
	for i, hit in a do
		out[i] = { round = hit.round, share = b[i].damage / hit.damage - 1 }
	end
	return out
end

return function(t)
	local strong = { stats = { hp = 100000, atk = 10000 } }

	t.describe("Gear sets in battle", function()
		t.it("Snail Shell starts with a Shield", function()
			local unit = F.unit({ stats = { hp = 5000 } })
			unit.set = Gear.sets.snail.bonus
			local state = BattleSim.new({ unit, F.unit() }, F.dummies(1), 1)
			t.expect(state.units.A1.statuses.SHIELD.value).toBe(5000 * (Gear.sets.snail.bonus.shield :: number))
			t.expect(state.units.A2.statuses.SHIELD).toBe(nil)
		end)

		t.it("Early Bird hits harder for two rounds, and then not", function()
			local early = Gear.sets.bird.bonus.early :: any
			for _, hit in more("bird", strong, 4) do
				t.expect(hit.share).toBeCloseTo(if hit.round <= early.rounds then early.bonus else 0, 2)
			end
		end)

		t.it("Pepper Pot hits harder once the target burns", function()
			local kit = {
				ATTACK = F.move("ATTACK", {
					effects = { { op = "DAMAGE", mult = 1 }, { op = "STATUS", status = "BURN", duration = 5 } },
				}),
			}
			local shares = more("pepper", { stats = strong.stats, kit = kit }, 3)
			local bonus = (Gear.sets.pepper.bonus.versus :: any).bonus
			t.expect(shares[1].share).toBeCloseTo(0, 2)
			t.expect(shares[#shares].share).toBeCloseTo(bonus, 2)
		end)

		t.it("Snow Day hits harder on a Marked target, and Burn is nothing to it", function()
			local function kit(status: string): any
				return {
					ATTACK = F.move("ATTACK", {
						effects = { { op = "DAMAGE", mult = 1 }, { op = "STATUS", status = status, duration = 5 } },
					}),
				}
			end
			local marked = more("snow", { stats = strong.stats, kit = kit("MARK") }, 3)
			t.expect(marked[#marked].share).toBeCloseTo((Gear.sets.snow.bonus.versus :: any).bonus, 2)
			local burning = more("snow", { stats = strong.stats, kit = kit("BURN") }, 3)
			t.expect(burning[#burning].share).toBeCloseTo(0, 2)
		end)

		t.it("Tea Time makes the wearer's heals bigger", function()
			local kit = {
				ATTACK = F.move("ATTACK", { target = "SELF", effects = { { op = "HEAL", mult = 1 } } }),
				SKILL = F.move("SKILL", { target = "SELF", effects = { { op = "HEAL", mult = 1 } } }),
				ULT = F.move("ULT", { target = "SELF", effects = { { op = "HEAL", mult = 1 } } }),
			}
			local function healed(setId: string?): number
				local unit = F.unit({ stats = { hp = 100000, atk = 1000 }, kit = kit })
				unit.set = if setId then Gear.sets[setId].bonus else nil
				unit.startHp = 10000
				local _, log = BattleSim.run({ unit }, F.dummies(1), 1, { opener = "A", maxRounds = 1 })
				for _, e in log do
					if e.type == "HEAL_APPLIED" then
						return e.amount
					end
				end
				return 0
			end
			t.expect(healed("tea") / healed(nil)).toBeCloseTo(1 + (Gear.sets.tea.bonus.healing :: number), 2)
		end)

		t.it("Kite String makes a chase hit harder, and a plain hit not", function()
			local starter = F.unit({
				kit = {
					ATTACK = F.move("ATTACK", {
						effects = { { op = "DAMAGE", mult = 1 }, { op = "COMBO", state = "LOW_FLOAT" } },
					}),
					SKILL = F.move("SKILL", {
						effects = { { op = "DAMAGE", mult = 1 }, { op = "COMBO", state = "LOW_FLOAT" } },
					}),
				},
			})
			local chaser: any = {
				stats = strong.stats,
				kit = { CHASE = F.move("CHASE", { triggers = { "LOW_FLOAT" } }) },
			}
			local function damage(setId: string?): (number, number)
				local unit = F.unit(chaser)
				unit.set = if setId then Gear.sets[setId].bonus else nil
				local _, log = BattleSim.run(
					{ starter, unit },
					{ F.unit({ stats = { hp = 9999999, atk = 1 } }) },
					5,
					{ opener = "A", maxRounds = 1 }
				)
				local chasing, chase, plain = false, 0, 0
				for _, e in log do
					if e.type == "CHASE_TRIGGERED" then
						chasing = true
					elseif e.type == "TURN_START" then
						chasing = false
					elseif e.type == "HIT_LANDED" and e.attacker == "A2" then
						chase += if chasing then e.damage else 0
						plain += if chasing then 0 else e.damage
					end
				end
				return chase, plain
			end
			local chase, plain = damage(nil)
			local setChase, setPlain = damage("kite")
			t.expect(chase > 0 and plain > 0).toBe(true)
			t.expect(setChase / chase).toBeCloseTo(1 + (Gear.sets.kite.bonus.chase :: number), 2)
			t.expect(setPlain).toBe(plain)
		end)

		t.it("Drum Roll makes only the Ult bigger", function()
			local seen = { [true] = 0, [false] = 0 }
			for _, hit in more("drum", strong, 6) do
				local up = hit.share > 0.01
				seen[up] += 1
				if up then
					t.expect(hit.share).toBeCloseTo(Gear.sets.drum.bonus.ult :: number, 2)
				end
			end
			t.expect(seen[true] > 0 and seen[false] > seen[true]).toBe(true)
		end)
	end)
end
