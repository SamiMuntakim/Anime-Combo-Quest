--!strict
-- What each unique item does in battle. (A battle without one is what it always was:
-- tests/battlesim/pets compares event logs with those from before.)

local BattleSim = require("../../src/shared/BattleSim")
local Fixtures = require("../lib/Fixtures")
local Gear = require("../../src/shared/Data/Gear")

local F = Fixtures

local STRONG = { hp = 100000, atk = 10000 }

local function wearing(item: string?, fields: any): any
	local unit = F.unit(fields)
	unit.items = if item then { Gear.items[item].effect } else nil
	return unit
end

local function run(teamA: any, teamB: any, rounds: number): (any, { any })
	return BattleSim.run(teamA, teamB, 5, { opener = "A", maxRounds = rounds })
end

local function target(hp: number?): any
	return F.unit({ stats = { hp = hp or 9999999, atk = 1 } })
end

-- How much more an item makes each hit on B1 do, side by side, by round.
local function more(item: string, rounds: number, foe: any): { { round: number, share: number } }
	local function hits(id: string?): { any }
		local _, log = run({ wearing(id, { stats = STRONG }) }, { foe }, rounds)
		local out, round = {}, 0
		for _, e in log do
			round = if e.type == "ROUND_START" then e.round else round
			if e.type == "HIT_LANDED" and e.target == "B1" then
				table.insert(out, { round = round, damage = e.damage })
			end
		end
		return out
	end
	local a, b, out = hits(nil), hits(item), {}
	assert(#a == #b and #a > 0, "the fights went differently")
	for i, hit in a do
		out[i] = { round = hit.round, share = b[i].damage / hit.damage - 1 }
	end
	return out
end

local function count(log: { any }, item: string): number
	local n = 0
	for _, e in log do
		n += if e.type == "ITEM_TRIGGERED" and e.item == item then 1 else 0
	end
	return n
end

return function(t)
	t.describe("Unique items in battle", function()
		t.it("Life Ring gives one Shield, the first time below half HP", function()
			local foes = { F.unit({ stats = { hp = 9999999, atk = 900 } }) }
			local state, log = run({ wearing("life_ring", { stats = { hp = 5000, atk = 1, def = 0 } }) }, foes, 15)
			t.expect(state.units.A1.alive).toBe(false) -- it doesn't keep anyone alive for good
			t.expect(count(log, "life_ring")).toBe(1)
			for i, e in log do
				if e.type == "ITEM_TRIGGERED" then
					local shield = log[i + 1]
					t.expect(shield.type).toBe("STATUS_APPLIED")
					t.expect(shield.status).toBe("SHIELD")
				end
			end
		end)

		t.it("Rusty Hook lowers the Defense of the first enemy only", function()
			local _, log = run({ wearing("rusty_hook", { stats = STRONG }) }, { target(), target() }, 4)
			t.expect(count(log, "rusty_hook")).toBe(1)
			local lowered = 0
			for _, e in log do
				lowered += if e.type == "STATUS_APPLIED" and e.status == "DEFENSE_DOWN" then 1 else 0
			end
			t.expect(lowered).toBe(1)
		end)

		t.it("Smoke Pellet dodges one move", function()
			local state = BattleSim.new({ wearing("smoke_pellet", nil), F.unit() }, F.dummies(1), 1)
			t.expect(state.units.A1.statuses.DODGE ~= nil).toBe(true)
			t.expect(state.units.A2.statuses.DODGE).toBe(nil)
		end)

		t.it("Shadow Kunai poisons with chases, not with plain hits", function()
			local launch = { { op = "DAMAGE", mult = 1 }, { op = "COMBO", state = "LOW_FLOAT" } }
			local starter = F.unit({
				kit = { ATTACK = F.move("ATTACK", { effects = launch }), SKILL = F.move("SKILL", { effects = launch }) },
			})
			local chaser = wearing("shadow_kunai", {
				kit = { CHASE = F.move("CHASE", { triggers = { "LOW_FLOAT" } }) },
			})
			local function poisoned(team: any): number
				local n = 0
				for _, e in select(2, run(team, { target() }, 1)) :: any do
					n += if e.type == "STATUS_APPLIED" and e.status == "POISON" then 1 else 0
				end
				return n
			end
			t.expect(poisoned({ starter, chaser })).toBe(1)
			t.expect(poisoned({ chaser })).toBe(0)
		end)

		t.it("Last Bell answers when a teammate falls", function()
			local team = { F.unit({ stats = { hp = 1, atk = 1 } }), wearing("last_bell", { stats = STRONG }) }
			local state, log = run(team, { F.unit({ stats = { hp = 9999999, atk = 500 } }) }, 3)
			t.expect(state.units.A1.alive).toBe(false)
			t.expect(count(log, "last_bell")).toBe(1)
		end)

		t.it("Bell Blade hits harder below half HP, and only there", function()
			local bonus = (Gear.items.bell_blade.effect.lowHp :: any).bonus
			for _, hit in more("bell_blade", 3, target()) do
				t.expect(hit.share).toBeCloseTo(0, 2)
			end
			local hurt = target()
			hurt.startHp = 3000000
			for _, hit in more("bell_blade", 3, hurt) do
				t.expect(hit.share).toBeCloseTo(bonus, 2)
			end
		end)

		t.it("Snail Shell starts with a Shield", function()
			local state =
				BattleSim.new({ wearing("snail_shell", { stats = { hp = 5000 } }), F.unit() }, F.dummies(1), 1)
			t.expect(state.units.A1.statuses.SHIELD.value).toBe(500)
			t.expect(state.units.A2.statuses.SHIELD).toBe(nil)
		end)

		t.it("Bottomless Tea Cup makes the wearer's heals bigger", function()
			local kit = {}
			for _, slot in { "ATTACK", "SKILL", "ULT" } do
				kit[slot] = F.move(slot :: any, { target = "SELF", effects = { { op = "HEAL", mult = 1 } } })
			end
			local function healed(item: string?): number
				local unit = wearing(item, { stats = { hp = 100000, atk = 1000 }, kit = kit })
				unit.startHp = 10000
				for _, e in select(2, run({ unit }, F.dummies(1), 1)) :: any do
					if e.type == "HEAL_APPLIED" then
						return e.amount
					end
				end
				return 0
			end
			t.expect(healed("tea_cup") / healed(nil)).toBeCloseTo(1.2, 2)
		end)

		t.it("Early Beak hits harder for two rounds, and then not", function()
			for _, hit in more("early_beak", 4, target()) do
				t.expect(hit.share).toBeCloseTo(if hit.round <= 2 then 0.1 else 0, 2)
			end
		end)

		t.it("never launch, stun or keep anyone from falling", function()
			for id, item in Gear.items do
				local effect: any = item.effect
				for _, list in
					{
						effect.onBattleStart or {},
						effect.onFirstHit or {},
						effect.onChase or {},
						effect.onAllyDefeated or {},
						if effect.onBelow then effect.onBelow.effects else {},
					}
				do
					for _, e in list do
						assert(e.op ~= "COMBO", id)
						assert(not table.find({ "STUN", "FREEZE", "SLEEP", "CHARM" }, e.status or ""), id)
					end
				end
			end
		end)
	end)
end
