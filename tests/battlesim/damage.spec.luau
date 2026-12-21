--!strict
local BattleSim = require("../../src/shared/BattleSim")
local Fixtures = require("../lib/Fixtures")

local F = Fixtures
local Config = BattleSim.Config

local function firstHit(attacker, defender)
	local state = BattleSim.new({ attacker }, { defender }, 1, { manual = { A = true } })
	F.stepUntilAwaiting(state, "A1")
	local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
	return F.ofType(events, "HIT_LANDED")[1]
end

return function(t)
	t.describe("Damage", function()
		t.it("follows ATK × mult × K/(K+DEF)", function()
			local hit = firstHit(F.unit(), F.unit({ stats = { def = Config.K } }))
			t.expect(hit.damage).toBe(50) -- DEF = K halves damage
		end)

		t.it("DEF always helps but never makes a unit immune", function()
			local hit = firstHit(F.unit({ stats = { atk = 1 } }), F.unit({ stats = { def = 1e9 } }))
			t.expect(hit.damage).toBe(Config.MIN_DAMAGE)
		end)

		t.it("element advantage adds damage and flat crit; disadvantage glances and never crits", function()
			local adv = firstHit(F.unit({ element = "FIRE" }), F.unit({ element = "WIND" }))
			t.expect(adv.isGlancing).toBe(false)

			local glance =
				firstHit(F.unit({ element = "WIND", stats = { critRate = 1 } }), F.unit({ element = "FIRE" }))
			t.expect(glance.isGlancing).toBe(true)
			t.expect(glance.isCrit).toBe(false)
			t.expect(glance.damage).toBe(math.floor(100 * Config.GLANCE_DAMAGE))

			local neutralCrit0 =
				firstHit(F.unit({ element = "FIRE", stats = { critRate = 0 } }), F.unit({ element = "WIND" }))
			t.expect(neutralCrit0.damage >= math.floor(100 * Config.ELEMENT_ADV_DAMAGE)).toBeTruthy()
		end)

		t.it("Light and Dark both have advantage over each other", function()
			local Query = require("../../src/shared/BattleSim/Query")
			t.expect(Query.elementRelation("LIGHT", "DARK")).toBe(1)
			t.expect(Query.elementRelation("DARK", "LIGHT")).toBe(1)
			t.expect(Query.elementRelation("FIRE", "WIND")).toBe(1)
			t.expect(Query.elementRelation("WIND", "FIRE")).toBe(-1)
			t.expect(Query.elementRelation("WATER", "WATER")).toBe(0)
		end)

		t.it("crits multiply by crit damage", function()
			local hit = firstHit(F.unit({ stats = { critRate = 1 } }), F.unit())
			t.expect(hit.isCrit).toBe(true)
			t.expect(hit.damage).toBe(150)
		end)

		t.it("multi-hit moves split damage exactly, remainder on the last hit", function()
			local attacker = F.unit({ kit = { ATTACK = F.move("ATTACK", { hits = 3 }) } })
			local state = BattleSim.new({ attacker }, F.dummies(1), 1, { manual = { A = true } })
			F.stepUntilAwaiting(state, "A1")
			local hits = F.ofType(BattleSim.step(state, { slot = "ATTACK", targetId = "B1" }), "HIT_LANDED")
			t.expect(#hits).toBe(3)
			t.expect(hits[1].damage + hits[2].damage + hits[3].damage).toBe(100)
			t.expect(hits[3].damage).toBe(34)
		end)

		t.it("Guard redirects a share of damage to the guardian", function()
			local state = BattleSim.new(F.dummies(1), F.dummies(2), 1, { manual = { A = true } })
			F.stepUntilAwaiting(state, "A1")
			state.units.B2.statuses.GUARD = { id = "GUARD", duration = 2, stacks = 1, value = 0, allyId = "B1" }
			local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			local redirect = F.ofType(events, "GUARD_REDIRECT")[1]
			t.expect(redirect.guardian).toBe("B2")
			t.expect(redirect.damage).toBe(50)
			t.expect(F.ofType(events, "HIT_LANDED")[1].damage).toBe(50)
		end)
	end)

	t.describe("AI", function()
		t.it("uses Ult, then Skill, then Attack", function()
			local state = BattleSim.new(F.dummies(1), F.dummies(1), 1)
			local a = state.units.A1
			t.expect(BattleSim.suggest(state, "A1").slot).toBe("SKILL")
			a.cooldowns.ULT = 0
			t.expect(BattleSim.suggest(state, "A1").slot).toBe("ULT")
			a.cooldowns.ULT, a.cooldowns.SKILL = 2, 2
			t.expect(BattleSim.suggest(state, "A1").slot).toBe("ATTACK")
		end)

		t.it("holds pure heals until an ally is hurt", function()
			local heal =
				F.move("SKILL", { target = "LOWEST_HP_ALLY", hits = 0, effects = { { op = "HEAL", mult = 1 } } })
			local state = BattleSim.new({ F.unit({ kit = { SKILL = heal } }) }, F.dummies(1), 1)
			t.expect(BattleSim.suggest(state, "A1").slot).toBe("ATTACK")
			state.units.A1.hp = state.units.A1.maxHp * 0.5
			t.expect(BattleSim.suggest(state, "A1").slot).toBe("SKILL")
		end)

		t.it("respects the focus target, else prefers element advantage, then lowest HP", function()
			local enemies =
				{ F.unit({ element = "WIND" }), F.unit({ element = "WATER" }), F.unit({ element = "WATER" }) }
			local state = BattleSim.new({ F.unit({ element = "WATER" }) }, enemies, 1, { focus = { A = "B3" } })
			t.expect(BattleSim.suggest(state, "A1").targetId).toBe("B3")

			local fire = BattleSim.new({ F.unit({ element = "FIRE" }) }, enemies, 1)
			t.expect(BattleSim.suggest(fire, "A1").targetId).toBe("B1") -- Fire beats Wind

			local neutral = BattleSim.new({ F.unit({ element = "LIGHT" }) }, enemies, 1)
			neutral.units.B2.hp = 10
			t.expect(BattleSim.suggest(neutral, "A1").targetId).toBe("B2")
		end)

		t.it("prefers a target the team can actually chain on", function()
			local starter = F.move("ATTACK", { effects = { { op = "DAMAGE" }, { op = "COMBO", state = "KNOCKDOWN" } } })
			local teamA = {
				F.unit({ kit = { ATTACK = starter, SKILL = starter, ULT = starter } }),
				F.unit({ kit = { CHASE = F.move("CHASE", { triggers = { "KNOCKDOWN" } }) } }),
			}
			local immune = F.unit({ passive = { id = "p", name = "p", immuneComboStates = { "KNOCKDOWN" } } })
			local state = BattleSim.new(teamA, { immune, F.unit() }, 1)
			state.units.B1.hp = 1 -- lowest HP, but chaining is worth more
			t.expect(BattleSim.suggest(state, "A1").targetId).toBe("B2")
		end)
	end)
end
