--!strict
-- Charm, Taunted (PROVOKE), Jade Empress's kit, and what story enemies' moves rely on.

local BattleSim = require("../../src/shared/BattleSim")
local Fixtures = require("../lib/Fixtures")
local Query = require("../../src/shared/BattleSim/Query")
local Snapshot = require("../../src/shared/Content/Snapshot")

local F = Fixtures

local function start(teamA: any, teamB: any, seed: number?)
	local state = BattleSim.new(teamA, teamB, seed or 1, { manual = { A = true, B = true } })
	F.stepUntilAwaiting(state, "A1")
	return state
end

local function give(state: any, id: string, status: string, value: number?, sourceId: string?)
	state.units[id].statuses[status] =
		{ id = status, duration = 2, stacks = 1, value = value or 0, sourceId = sourceId }
end

local function applying(effect: any): any
	return F.unit({ kit = { ATTACK = F.move("ATTACK", { effects = { effect } }) } })
end

return function(t)
	t.describe("Charm", function()
		local charmer = applying({ op = "STATUS", status = "CHARM" })

		t.it("skips one turn, then gives a turn of immunity to Charm and Stun", function()
			local state = start({ charmer, applying({ op = "STATUS", status = "STUN" }) }, F.dummies(2))
			BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			local b1 = state.units.B1
			t.expect(b1.statuses.CHARM ~= nil).toBeTruthy()
			local events = BattleSim.step(state)
			t.expect(#F.ofType(events, "CHARM_SKIPPED_TURN")).toBe(1)
			t.expect(#F.ofType(events, "ACTION_CAST")).toBe(0)
			t.expect(b1.statuses.CHARM).toBe(nil)
			F.stepUntilAwaiting(state, "A2")
			local blocked = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			t.expect(#F.ofType(blocked, "STATUS_BLOCKED")).toBe(1)
			t.expect(b1.statuses.STUN).toBe(nil)
		end)

		t.it("can't be stacked or extended", function()
			local state = start({ charmer }, F.dummies(1))
			give(state, "B1", "CHARM")
			local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			t.expect(#F.ofType(events, "STATUS_APPLIED") + #F.ofType(events, "STATUS_REFRESHED")).toBe(0)
		end)

		t.it("together with Stun costs only one turn", function()
			local state = start(F.dummies(1), F.dummies(1))
			give(state, "B1", "CHARM")
			give(state, "B1", "STUN")
			BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			BattleSim.step(state)
			t.expect(state.units.B1.statuses.CHARM).toBe(nil)
			t.expect(state.units.B1.statuses.STUN).toBe(nil)
		end)

		t.it("doesn't stop a chase", function()
			local launcher = applying({ op = "COMBO", state = "KNOCKBACK" })
			local state = start({ launcher, Snapshot.unit("jade_empress") }, F.dummies(1))
			give(state, "A2", "CHARM")
			local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			t.expect(#F.ofType(events, "CHASE_TRIGGERED")).toBe(1)
			t.expect(state.units.A2.statuses.CHARM ~= nil).toBeTruthy()
		end)
	end)

	t.describe("Jade Empress", function()
		local jade = Snapshot.unit("jade_empress")
		local hp = jade.stats.hp

		t.it("Camellia Grace removes control first and heals everyone by her max HP", function()
			local state = start({ jade, F.unit(), F.unit() }, F.dummies(1))
			for _, id in { "A1", "A2" } do
				state.units[id].hp -= 300
				give(state, id, "BURN", 1)
				give(state, id, "CHARM")
			end
			state.units.A3.alive, state.units.A3.hp = false, 0
			BattleSim.step(state, { slot = "SKILL" })
			for _, id in { "A1", "A2" } do
				local unit = state.units[id]
				t.expect(unit.statuses.CHARM).toBe(nil)
				t.expect(unit.statuses.BURN ~= nil).toBeTruthy()
				t.expect(unit.hp).toBe(unit.maxHp - 300 + math.floor(hp * 0.2))
			end
			t.expect(state.units.A3.alive).toBe(false)
		end)

		t.it("Silk Reversal heals the weakest ally even if the launch is resisted", function()
			local launcher = applying({ op = "COMBO", state = "KNOCKBACK" })
			local wall = F.unit({ passive = { id = "wall", name = "Wall", immuneComboStates = { "LOW_FLOAT" } } })
			local state = start({ launcher, jade }, { wall })
			state.units.A1.hp = 100
			local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			t.expect(#F.ofType(events, "COMBO_STATE_BLOCKED")).toBe(1)
			t.expect(state.units.A1.hp).toBe(100 + math.floor(hp * 0.05))
		end)

		t.it("Sovereign Vow shields the team and fills its bars by 15%, whatever the Charm rolls", function()
			local charmed = 0
			for seed = 1, 60 do
				local state = start({ jade, F.unit({ stats = { spd = 60 } }) }, F.dummies(4), seed)
				state.units.A1.cooldowns.ULT = 0
				local before = state.units.A2.bar
				local events = BattleSim.step(state, { slot = "ULT", targetId = "B1" })
				for _, id in { "A1", "A2" } do
					t.expect((state.units[id].statuses.SHIELD :: any).value).toBe(math.floor(hp * 0.24))
				end
				for _, e in F.ofType(events, "BAR_CHANGED") do
					if e.target == "A2" then
						t.expect(math.abs(e.bar - before - 0.15) < 1e-6).toBe(true)
					end
				end
				t.expect(#F.ofType(events, "BAR_CHANGED")).toBe(2)
				for _, id in state.sides.B do
					if state.units[id].statuses.CHARM then
						charmed += 1
					end
				end
			end
			t.expect(charmed > 240 * 0.5 and charmed < 240 * 0.7).toBeTruthy()
		end)

		t.it("Royal Favor heals the weakest ally once a round, however many she Charms", function()
			local sure = table.clone(jade)
			sure.kit = table.clone(jade.kit)
			sure.kit.ATTACK = F.move("ATTACK", {
				target = "AOE_ENEMY",
				effects = { { op = "STATUS", status = "CHARM" } },
			})
			local state = start({ sure, F.unit() }, F.dummies(3))
			state.units.A2.hp = 100
			local events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			t.expect(#F.ofType(events, "PASSIVE_TRIGGERED")).toBe(1)
			t.expect(state.units.A2.hp).toBe(100 + math.floor(hp * 0.06))
			t.expect(state.units.A1.inflictRound).toBe(1)
		end)
	end)

	t.describe("Story enemies", function()
		t.it("Hull Bash forces the target to attack Dredge, until Dredge falls", function()
			local state = BattleSim.new(
				F.dummies(1),
				{ Snapshot.unit("redwake_guard"), F.unit() },
				1,
				{ opener = "B", manual = { A = true } }
			)
			state.units.B1.bar = 1 -- he is slow
			F.stepUntilAwaiting(state, "A1")
			local targets = BattleSim.legalActions(state, "A1")[1].targets
			t.expect(#targets).toBe(1)
			t.expect(targets[1]).toBe("B1")
			state.units.B1.alive = false
			t.expect(BattleSim.legalActions(state, "A1")[1].targets[1]).toBe("B2")
		end)

		t.it("Breakwater hits the primary target hardest and only its neighbours", function()
			local state = start({ Snapshot.unit("redwake_headsman") }, F.dummies(4))
			local events = BattleSim.step(state, { slot = "SKILL", targetId = "B3" })
			local damage: { [string]: number } = {}
			for _, e in F.ofType(events, "HIT_LANDED") do
				damage[e.target] = e.damage
			end
			t.expect(damage.B1).toBe(nil)
			t.expect(damage.B3 > damage.B2 and damage.B3 > damage.B4).toBeTruthy()
			t.expect(F.ofType(events, "COMBO_STATE_APPLIED")[1].target).toBe("B3")
		end)

		t.it("Penny shoots the back row, Kip the front, Nettle whoever is weakest", function()
			local function targetOf(id: string, weakest: string?): string
				local state = BattleSim.new(F.dummies(4), { Snapshot.unit(id) }, 1, { opener = "B" })
				if weakest then
					state.units[weakest].hp = 50
				end
				return F.ofType((BattleSim.step(state)), "ACTION_CAST")[1].primary
			end
			t.expect(targetOf("redwake_marksman")).toBe("A2")
			t.expect(targetOf("redwake_deckhand")).toBe("A1")
			t.expect(targetOf("redwake_viper", "A4")).toBe("A4")
		end)

		t.it("Doc Brine heals the weakest pirate and never attacks", function()
			local state = BattleSim.new(
				F.dummies(1),
				{ Snapshot.unit("redwake_surgeon"), Snapshot.unit("redwake_brute") },
				1,
				{ opener = "B" }
			)
			local brute = state.units.B2
			brute.hp = 100
			BattleSim.step(state)
			t.expect(brute.hp).toBe(100 + math.floor(brute.maxHp * 0.15))
			t.expect(state.units.A1.hp).toBe(state.units.A1.maxHp)
		end)

		t.it("a weaker Defense Down never replaces a stronger one", function()
			local writ = applying({ op = "STATUS", status = "DEFENSE_DOWN", amount = 0.15 })
			local state = start({ writ }, { F.unit({ stats = { def = 100 } }) })
			BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			t.expect(Query.effectiveDef(state.units.B1)).toBe(85)
			give(state, "B1", "DEFENSE_DOWN") -- the usual 50%
			F.stepUntilAwaiting(state, "A1")
			give(state, "B1", "DEFENSE_DOWN")
			BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
			t.expect(Query.effectiveDef(state.units.B1)).toBe(50)
		end)
	end)
end
