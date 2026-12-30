--!strict
-- The roster's reactive passives, and the effect fields their kits lean on.

local BattleSim = require("../../src/shared/BattleSim")
local Fixtures = require("../lib/Fixtures")
local Passives = require("../../src/shared/Data/Passives")
local Snapshot = require("../../src/shared/Content/Snapshot")

local F = Fixtures

local function start(teamA: any, teamB: any)
	local state = BattleSim.new(teamA, teamB, 1, { manual = { A = true, B = true } })
	F.stepUntilAwaiting(state, "A1")
	return state
end

local function give(state: any, id: string, status: string, value: number?)
	state.units[id].statuses[status] = { id = status, duration = 2, stacks = 1, value = value or 0 }
end

local function roster(id: string)
	return Snapshot.unit(id)
end

return function(t)
	t.describe("Passives", function()
		t.it("Chosen Prey: every hit on one enemy adds to the next, and it moves on when that enemy falls", function()
			local passive = Passives.light_hawk_passive
			local hunter = F.unit({
				stats = { atk = 1000, critRate = 0 },
				passive = passive,
				kit = { ATTACK = F.move("ATTACK", { hits = 2 }) },
			})
			local state = start({ hunter }, F.dummies(3))
			for _, id in { "B1", "B2", "B3" } do
				state.units[id].maxHp, state.units[id].hp = 1e6, 1e6
			end
			local first
			-- Plays one Attack; how much more than the first ever it did, in percent.
			local function strike(id: string): number
				local events = BattleSim.step(state, { slot = "ATTACK", targetId = id })
				local total = 0
				for _, e in F.ofType(events, "HIT_LANDED") do
					if e.attacker == "A1" then
						total += e.damage
					end
				end
				first = first or total / 1.04 -- the second hit already gained 8%
				F.stepUntilAwaiting(state, "A1")
				return math.floor((total / first - 1) * 100 + 0.5)
			end
			t.expect(strike("B1")).toBe(4)
			t.expect(strike("B1")).toBe(20) -- 16% and 24%
			t.expect(strike("B1")).toBe(36) -- 32% and 40%
			t.expect(strike("B1")).toBe(40)
			t.expect(state.units.A1.preyStacks).toBe(passive.prey.max)
			t.expect(strike("B2")).toBe(4) -- B1 still stands
			t.expect(strike("B2")).toBe(20)
			state.units.B2.hp = 1
			strike("B2")
			t.expect(state.units.B2.alive).toBe(false)
			t.expect(strike("B3")).toBe(40) -- six hits counted, five at most
			t.expect(state.units.A1.preyId).toBe("B3")
		end)

		t.it("Never Stay Down: survives a lethal turn once at 1 HP, cleansed, with a Dodge and his Ult", function()
			local fox = F.unit({ stats = { hp = 100 }, passive = Passives.orange_fox_ninja_passive })
			local killer = F.unit({
				stats = { atk = 1000 },
				kit = { ATTACK = F.move("ATTACK", { hits = 5 }) },
			})
			local state = start({ killer }, { fox, F.unit() })
			give(state, "B1", "BURN", 50)
			local b1 = state.units.B1
			b1.cooldowns.ULT = 5
			local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			t.expect(b1.alive).toBe(true)
			t.expect(b1.hp).toBe(1)
			t.expect(#F.ofType(events, "HIT_LANDED")).toBe(5) -- the rest of the move can't finish him
			t.expect(#F.ofType(events, "PASSIVE_TRIGGERED")).toBe(1)
			t.expect(b1.statuses.BURN).toBe(nil)
			t.expect(b1.cooldowns.ULT).toBe(0)

			-- The next move only hits a clone, the one after that is for real.
			F.stepUntilAwaiting(state, "A1")
			events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			t.expect(#F.ofType(events, "MOVE_DODGED")).toBe(1)
			t.expect(b1.hp).toBe(1)
			F.stepUntilAwaiting(state, "A1")
			BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			t.expect(b1.alive).toBe(false)
		end)

		t.it("Never Stay Down also survives Burn", function()
			local fox = F.unit({ stats = { hp = 100 }, passive = Passives.orange_fox_ninja_passive })
			local state = start(F.dummies(1), { fox })
			state.units.B1.hp = 5
			give(state, "B1", "BURN", 50)
			BattleSim.step(state, { slot = "SKILL", targetId = "B1" })
			BattleSim.step(state)
			t.expect(state.units.B1.alive).toBe(true)
		end)

		t.it("Who's Next: a kill readies his Skill and raises ATK", function()
			local state = start({ roster("lightning_avenger") }, F.dummies(2))
			state.units.B1.hp = 1
			BattleSim.step(state, { slot = "SKILL", targetId = "B1" })
			local a1 = state.units.A1
			t.expect(a1.cooldowns.SKILL).toBe(0)
			t.expect(a1.statuses.ATTACK_UP ~= nil).toBeTruthy()
		end)

		t.it("Who's Next needs a kill", function()
			local state = start({ roster("lightning_avenger") }, F.dummies(2))
			BattleSim.step(state, { slot = "SKILL", targetId = "B1" })
			t.expect(state.units.A1.cooldowns.SKILL).toBe(3)
			t.expect(state.units.A1.statuses.ATTACK_UP).toBe(nil)
		end)

		t.it("Never There: starts with a dodge, and dodging Silences the attacker's next turn", function()
			local state = start(F.dummies(1), { roster("crimson_crow") })
			t.expect(state.units.B1.statuses.DODGE ~= nil).toBeTruthy()
			local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			t.expect(#F.ofType(events, "MOVE_DODGED")).toBe(1)
			F.stepUntilAwaiting(state, "A1")
			local actions = BattleSim.legalActions(state, "A1")
			t.expect(#actions).toBe(1)
			t.expect(actions[1].slot).toBe("ATTACK")
		end)

		t.it("Never There can't be dodged by another Crow, whose own dodge stays up", function()
			local state = start({ roster("crimson_crow") }, { roster("crimson_crow") })
			BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			t.expect(state.units.A1.statuses.DODGE ~= nil).toBeTruthy()
			t.expect(state.units.A1.statuses.SILENCE ~= nil).toBeTruthy()
		end)

		t.it("Auto doesn't recast a dodge that is still up", function()
			local state = start({ roster("crimson_crow") }, F.dummies(1))
			t.expect(BattleSim.suggest(state, "A1").slot).toBe("ATTACK")
			state.units.A1.statuses.DODGE = nil
			t.expect(BattleSim.suggest(state, "A1").slot).toBe("SKILL")
		end)

		t.it("Infinity: a blocked launch takes a turn off his Skill", function()
			local state = start({ roster("limitless_frost") }, { roster("limitless_frost") })
			state.units.B1.cooldowns.SKILL = 3
			BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			t.expect(state.units.B1.cooldowns.SKILL).toBe(2)
		end)

		t.it("Already There: chases extra states on marked targets only, and the preview agrees", function()
			local launcher = F.unit({
				stats = { spd = 200 }, -- so it acts before the Flash
				kit = {
					ATTACK = F.move(
						"ATTACK",
						{ effects = { { op = "DAMAGE" }, { op = "COMBO", state = "KNOCKBACK" } } }
					),
				},
			})
			for _, marked in { false, true } do
				local state = start({ launcher, roster("yellow_flash") }, F.dummies(1))
				if marked then
					give(state, "B1", "DEFENSE_DOWN")
				end
				local expected = if marked then 1 else 0
				t.expect(#BattleSim.previewChain(state, "A1", "ATTACK", "B1").chasers).toBe(expected)
				local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
				t.expect(#F.ofType(events, "CHASE_TRIGGERED")).toBe(expected)
			end
		end)

		t.it("Already There waits for units that can chase normally, then adds one more link", function()
			local state = start(
				Snapshot.team({ "cherry_blossom_medic", "lightning_avenger", "orange_fox_ninja", "yellow_flash" }),
				F.dummies(1)
			)
			give(state, "B1", "DEFENSE_DOWN")
			local chasers = BattleSim.previewChain(state, "A1", "ATTACK", "B1").chasers
			t.expect(table.concat(chasers, ",")).toBe("A4,A2,A3,A1,A4")
			local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			local chased = {}
			for _, e in F.ofType(events, "CHASE_TRIGGERED") do
				table.insert(chased, e.chaser)
			end
			t.expect(table.concat(chased, ",")).toBe(table.concat(chasers, ","))
		end)

		t.it("Overflowing Bloom: half of the healing past full HP becomes a Shield", function()
			local medic = F.unit({
				passive = Passives.cherry_blossom_medic_passive,
				kit = { SKILL = roster("cherry_blossom_medic").kit.SKILL },
			})
			local state = start({ medic }, F.dummies(1))
			state.units.A1.hp -= 60
			BattleSim.step(state, { slot = "SKILL" }) -- heals 260
			local a1 = state.units.A1
			t.expect(a1.hp).toBe(a1.maxHp)
			t.expect(a1.statuses.SHIELD.value).toBe(100)
			t.expect(a1.statuses.ATTACK_UP ~= nil).toBeTruthy()
		end)

		t.it("Know Your Place: hits harder below half HP only", function()
			local function dealt(share: number): number
				local tyrant = F.unit({ passive = Passives.shrine_tyrant_passive })
				local state = start({ tyrant }, F.dummies(1))
				state.units.B1.hp = state.units.B1.maxHp * share
				local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
				local total = 0
				for _, e in F.ofType(events, "HIT_LANDED") do
					total += e.damage
				end
				return total
			end
			t.expect(dealt(0.5)).toBe(dealt(1))
			t.expect(dealt(0.49)).toBe(math.floor(dealt(1) * 1.2))
		end)

		t.it("Know Your Place: heals once for every enemy his Ult defeats", function()
			local state = start({ roster("shrine_tyrant") }, F.dummies(3))
			local a1 = state.units.A1
			a1.cooldowns.ULT = 0
			a1.hp = 1
			state.units.B1.hp, state.units.B2.hp = 1, 1
			BattleSim.step(state, { slot = "ULT", targetId = "B3" })
			t.expect(a1.hp).toBe(1 + 2 * math.floor(a1.maxHp * 0.15))
		end)

		t.it("Rising Tide: a chase takes a turn off his Ult, and keeps the target up for the next chaser", function()
			local state = start(Snapshot.team({ "tidebreaker", "limitless_frost", "shrine_tyrant" }), F.dummies(1))
			BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			F.stepUntilAwaiting(state, "A2")
			state.units.A1.cooldowns.ULT = 4
			state.units.B1.hp = state.units.B1.maxHp
			local chased = {}
			for _, e in F.ofType(BattleSim.step(state, { slot = "SKILL", targetId = "B1" }), "CHASE_TRIGGERED") do
				table.insert(chased, `{e.chaser} {e.trigger}`)
			end
			t.expect(table.concat(chased, ",")).toBe("A1 HIGH_FLOAT,A2 HIGH_FLOAT")
			t.expect(state.units.A1.cooldowns.ULT).toBe(3)
		end)
	end)

	t.describe("Kits", function()
		t.it("Breaker Cannon strips two buffs before it lands", function()
			local state = start({ roster("tidebreaker") }, F.dummies(1))
			state.units.A1.cooldowns.ULT = 0
			give(state, "B1", "SHIELD", 5000)
			give(state, "B1", "DEFENSE_UP")
			local events = BattleSim.step(state, { slot = "ULT", targetId = "B1" })
			t.expect(#F.ofType(events, "STATUS_DISPELLED")).toBe(2)
			t.expect(F.ofType(events, "HIT_LANDED")[1].shieldAbsorbed).toBe(0)
		end)

		t.it("Lightning Avenger's chase Burns, and Storm Lance always Stuns a Burning target", function()
			local launcher = F.unit({
				kit = {
					ATTACK = F.move(
						"ATTACK",
						{ effects = { { op = "DAMAGE" }, { op = "COMBO", state = "KNOCKDOWN" } } }
					),
				},
			})
			local state = start({ launcher, roster("lightning_avenger") }, F.dummies(1))
			BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			t.expect(state.units.B1.statuses.BURN ~= nil).toBeTruthy()

			for seed = 1, 20 do
				local fresh = BattleSim.new(
					{ roster("lightning_avenger") },
					F.dummies(1),
					seed,
					{ manual = { A = true } }
				)
				F.stepUntilAwaiting(fresh, "A1")
				give(fresh, "B1", "BURN", 1)
				BattleSim.step(fresh, { slot = "SKILL", targetId = "B1" })
				t.expect(fresh.units.B1.statuses.STUN ~= nil).toBeTruthy()
			end
		end)

		t.it("Blink Waltz always crits a marked target", function()
			for seed = 1, 20 do
				local state = BattleSim.new({ roster("yellow_flash") }, F.dummies(1), seed, { manual = { A = true } })
				F.stepUntilAwaiting(state, "A1")
				give(state, "B1", "DEFENSE_DOWN")
				local events = BattleSim.step(state, { slot = "SKILL", targetId = "B1" })
				t.expect(F.ofType(events, "HIT_LANDED")[1].isCrit).toBe(true)
			end
		end)

		t.it("Azure Collapse strips a Shield before it hits", function()
			local state = start({ roster("limitless_frost") }, F.dummies(1))
			give(state, "B1", "SHIELD", 5000)
			local events = BattleSim.step(state, { slot = "SKILL", targetId = "B1" })
			t.expect(#F.ofType(events, "STATUS_DISPELLED")).toBe(1)
			t.expect(F.ofType(events, "HIT_LANDED")[1].shieldAbsorbed).toBe(0)
		end)

		t.it("missingHpBonus grows as the caster loses HP", function()
			local ult = F.move("ATTACK", { effects = { { op = "DAMAGE", mult = 1, missingHpBonus = 0.5 } } })
			local state = start({ F.unit({ kit = { ATTACK = ult } }) }, F.dummies(1))
			state.units.A1.hp = state.units.A1.maxHp / 2
			local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			t.expect(F.ofType(events, "HIT_LANDED")[1].damage).toBe(125)
		end)
	end)
end
