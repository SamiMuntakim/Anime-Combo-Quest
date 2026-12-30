--!strict
-- XP for the units that fought: the split, the levels, and what Training then costs.

local Counters = require("../../src/shared/Meta/Counters")
local Economy = require("../../src/shared/Data/Economy")
local FightXp = require("../../src/shared/Meta/FightXp")
local Fixtures = require("../lib/MetaFixtures")
local Meta = require("../../src/shared/Meta")
local Upgrades = require("../../src/shared/Meta/Upgrades")

local TEAM = Fixtures.TEAM

return function(t)
	local function setup(wallet: any?)
		local ctx = Fixtures.ctx()
		return Fixtures.profile(ctx, wallet), ctx
	end
	local function settle(p: any, ctx: any, stageId: string, won: boolean): any
		local result: any = Meta.run(p, ctx, "Stages.settle", {
			stageId = stageId,
			won = won,
			maxCombo = 0,
			chases = 0,
			alliesLost = 0,
			rounds = 99,
			team = table.clone(TEAM),
		})
		assert(result.ok, result.err)
		return result.data
	end

	t.describe("Fight XP", function()
		t.it("is split evenly, and units at the top leave theirs to the others", function()
			local p = setup()
			for _, id in TEAM do
				p.roster[id].level = 20
			end
			for _, gain in FightXp.give(p, TEAM, 40) do
				t.expect({ gain.xp, gain.levels, gain.have }).toEqual({ 10, 0, 10 })
			end
			p.roster[TEAM[1]].level, p.roster[TEAM[2]].level = 30, 30
			local gains = FightXp.give(p, TEAM, 40)
			t.expect({ gains[1].xp, gains[2].xp, gains[3].xp, gains[4].xp }).toEqual({ 0, 0, 20, 20 })
			t.expect(gains[1].need).toBe(0)
		end)

		t.it("levels up for free, several at once, and stops at the top", function()
			local p = setup()
			local id = TEAM[1]
			p.roster[id].level = 1
			local gain = FightXp.give(p, { id }, Upgrades.levelXp(1) + Upgrades.levelXp(2) + 3)[1]
			t.expect({ gain.level, gain.levels, gain.have }).toEqual({ 3, 2, 3 })
			t.expect(Counters.get(p, "life", "UNITS_LEVELED")).toBe(2)
			FightXp.give(p, { id }, 1000000)
			t.expect(p.roster[id].level).toBe(30)
			t.expect((p.roster[id].xp :: number) < Upgrades.levelXp(30)).toBe(true)
			t.expect(#FightXp.give(p, { id }, 100)).toBe(0)
		end)

		t.it("makes the next level of Training cheaper by as much", function()
			local half = Upgrades.levelXp(20) / 2
			local full, rest = Upgrades.levelCost(20, 1), Upgrades.levelCost(20, 1, half)
			t.expect(rest.UNIT_XP).toBe(half)
			t.expect(rest.GOLD).toBe(full.GOLD / 2)
			local p, ctx = setup(rest)
			p.roster[TEAM[1]].level, p.roster[TEAM[1]].xp = 20, half
			t.expect((Meta.run(p, ctx, "Roster.levelUp", { unitId = TEAM[1], levels = 1 }, true)).ok).toBe(true)
			t.expect(p.roster[TEAM[1]].level).toBe(21)
			t.expect(p.roster[TEAM[1]].xp).toBe(nil)
			t.expect({ p.wallet.UNIT_XP, p.wallet.GOLD }).toEqual({ 0, 0 })
		end)

		t.it("starts after the first stage, grows with the stage, and follows the daily limits", function()
			local p, ctx = setup()
			p.ftue.step = "DONE"
			t.expect(settle(p, ctx, "s1-01", true).fightXp).toBe(nil)
			local early = settle(p, ctx, "s1-02", true).fightXp[1].xp
			t.expect(early > 0).toBe(true)
			t.expect(settle(p, ctx, "s5-01", true).fightXp[1].xp > early).toBe(true)
			t.expect(settle(p, ctx, "dummy", true).fightXp).toBe(nil)
			for _ = 1, Economy.FIGHT_XP_DEFEATS do
				local less = settle(p, ctx, "s1-02", false).fightXp[1].xp
				t.expect(less > 0 and less < early).toBe(true)
			end
			t.expect(settle(p, ctx, "s1-02", false).fightXp).toEqual({})
			for _ = 1, Economy.REPEATS_HALF do
				settle(p, ctx, "s1-02", true)
			end
			t.expect(settle(p, ctx, "s1-02", true).fightXp).toEqual({})
		end)
	end)
end
