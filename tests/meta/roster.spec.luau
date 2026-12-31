--!strict
-- Leveling, awakening, the point exchange, and what they do to battle stats.

local Awakening = require("../../src/shared/Content/Awakening")
local Counters = require("../../src/shared/Meta/Counters")
local Economy = require("../../src/shared/Data/Economy")
local Fixtures = require("../lib/MetaFixtures")
local Ladder = require("../lib/Ladder")
local Ledger = require("../../src/shared/Meta/Ledger")
local Meta = require("../../src/shared/Meta")
local Moves = require("../../src/shared/Data/Moves")
local Passives = require("../../src/shared/Data/Passives")
local Snapshot = require("../../src/shared/Content/Snapshot")
local Table = require("../../src/shared/Meta/Table")
local Units = require("../../src/shared/Data/Units")
local Upgrades = require("../../src/shared/Meta/Upgrades")

local RICH = { GOLD = 1000000, UNIT_XP = 1000000, AWAKEN_MAT = 10000 }

return function(t)
	local function setup(wallet: any?, overrides: any?)
		local ctx = Fixtures.ctx(overrides)
		return Fixtures.profile(ctx, wallet), ctx
	end
	local function fails(p: any, ctx: any, action: string, args: any, err: string)
		local before = Table.clone(p)
		local result: any = Meta.run(p, ctx, action, args, true)
		t.expect(result.err).toBe(err)
		t.expect(p).toEqual(before)
	end

	t.describe("Roster", function()
		t.it("charges the documented total from level 1 to 30", function()
			t.expect(Upgrades.levelCost(1, 29)).toEqual({ UNIT_XP = 7325, GOLD = 19110 })
			local p, ctx = setup({ GOLD = 19110, UNIT_XP = 7325 })
			t.expect(Upgrades.affordableLevels(p, "yellow_flash")).toBe(29)
			t.expect((Meta.run(p, ctx, "Roster.levelUp", { unitId = "yellow_flash", levels = 29 }, true)).ok).toBe(true)
			t.expect(p.roster.yellow_flash.level).toBe(30)
			t.expect(p.wallet.GOLD).toBe(0)
			t.expect(p.wallet.UNIT_XP).toBe(0)
			t.expect(Counters.get(p, "life", "UNITS_LEVELED")).toBe(29)
			t.expect(Counters.get(p, "life", "UPGRADES_DONE")).toBe(29)
		end)

		t.it("refuses bad levels", function()
			local p, ctx = setup(RICH)
			for _, levels in { 0, -1, 1.5, 31 } do
				fails(p, ctx, "Roster.levelUp", { unitId = "yellow_flash", levels = levels }, "BAD_ARGS")
			end
			fails(p, ctx, "Roster.levelUp", { unitId = "yellow_flash", levels = 30 }, "MAX_LEVEL")
			fails(p, ctx, "Roster.levelUp", { unitId = "limitless_frost", levels = 1 }, "UNIT_NOT_OWNED")
			p.wallet.UNIT_XP = 14
			fails(p, ctx, "Roster.levelUp", { unitId = "yellow_flash", levels = 1 }, "NOT_ENOUGH_UNIT_XP")
			p.wallet.GOLD = 29
			fails(p, ctx, "Roster.levelUp", { unitId = "yellow_flash", levels = 1 }, "NOT_ENOUGH_GOLD")
		end)

		t.it("trains the team evenly, for the price of single levels", function()
			local p, ctx = setup({ GOLD = 5100, UNIT_XP = 950 })
			local team = { "yellow_flash", "crimson_crow" }
			p.teams.presets[p.teams.active].slots = { team[1], "", team[2], "" }
			p.roster.yellow_flash.level, p.roster.crimson_crow.level = 7, 4
			p.roster.yellow_flash.xp = 20
			local single = Table.clone(p)
			local plan = Upgrades.teamPlan(p)
			local result: any = Meta.run(p, ctx, "Roster.trainTeam", {}, true)
			t.expect(result.data).toEqual({ levels = plan.levels, gained = plan.gained })
			t.expect(math.abs(p.roster.yellow_flash.level - p.roster.crimson_crow.level) <= 1).toBe(true)
			t.expect(p.roster.yellow_flash.xp).toBe(nil)
			t.expect(Counters.get(p, "life", "UNITS_LEVELED")).toBe(plan.gained)
			t.expect(Counters.get(p, "life", "UPGRADES_DONE")).toBe(plan.gained)
			-- The same levels one tap at a time cost the same.
			for _, id in team do
				while single.roster[id].level < p.roster[id].level do
					local args = { unitId = id, levels = 1 }
					t.expect((Meta.run(single, ctx, "Roster.levelUp", args, true)).ok).toBe(true)
				end
			end
			t.expect(single.wallet).toEqual(p.wallet)
			-- Nothing is left that would buy another level.
			local after = Upgrades.teamPlan(p)
			t.expect(after.gained).toBe(0)
			fails(p, ctx, "Roster.trainTeam", {}, after.short :: string)
		end)

		t.it("trains one hero alone, stops at the cap, and refuses an empty team", function()
			local p, ctx = setup(RICH)
			local slots = { "yellow_flash", "", "", "" }
			p.teams.presets[p.teams.active].slots = slots
			local result: any = Meta.run(p, ctx, "Roster.trainTeam", {}, true)
			t.expect(result.data.gained).toBe(29)
			t.expect(p.roster.yellow_flash.level).toBe(30)
			t.expect(p.roster.crimson_crow.level).toBe(1) -- not on the team
			fails(p, ctx, "Roster.trainTeam", {}, "MAX_LEVEL")
			p.teams.presets[p.teams.active].slots = { "", "", "", "" }
			fails(p, ctx, "Roster.trainTeam", {}, "EMPTY_TEAM")
		end)

		t.it("raises the level cap with the story's bosses, and saves nothing", function()
			local p, ctx = setup(RICH)
			local before = Table.clone(p)
			t.expect(Upgrades.levelCap(p)).toBe(30)
			t.expect({ Upgrades.nextCap(p) }).toEqual({ 1, 5 })
			t.expect(p).toEqual(before)
			p.story.stars["s1-09"], p.story.stars["s2-09"], p.story.stars["h1-10"] = 3, 3, 3
			t.expect(Upgrades.levelCap(p)).toBe(30)
			for chapter = 1, 9 do
				p.story.stars[string.format("s%d-10", chapter)] = 1
				t.expect(Upgrades.levelCap(p)).toBe(30 + 5 * chapter)
			end
			t.expect(Upgrades.levelCap(p)).toBe(75)
			t.expect({ Upgrades.nextCap(p) }).toEqual({ 10, 5 })
			p.story.stars["s10-10"] = 1
			t.expect(Upgrades.levelCap(p)).toBe(80)
			t.expect((Upgrades.nextCap(p))).toBe(nil)
			t.expect((Meta.run(p, ctx, "Roster.levelUp", { unitId = "yellow_flash", levels = 79 }, true)).ok).toBe(true)
			fails(p, ctx, "Roster.levelUp", { unitId = "yellow_flash", levels = 1 }, "MAX_LEVEL")
		end)

		t.it("asks more for every level, and clearly more from LEVEL_LATE on", function()
			for _, resource in { "UNIT_XP", "GOLD" } do
				for level = 1, 78 do
					local now, later =
						Upgrades.levelCost(level, 1)[resource], Upgrades.levelCost(level + 1, 1)[resource]
					t.expect(later > now).toBe(true)
				end
				local late = Economy.LEVEL_LATE
				t.expect(Upgrades.levelCost(late, 1)[resource] > 3 * Upgrades.levelCost(late - 1, 1)[resource])
					.toBe(true)
			end
		end)

		t.it("awakens five times and no more, the last two at a high level", function()
			local gold, shards = 0, 0
			for _, tier in Economy.AWAKEN do
				gold, shards = gold + tier.gold, shards + tier.shards
			end
			local p, ctx = setup({ GOLD = gold, AWAKEN_MAT = shards })
			for tier = 1, 5 do
				local unit = p.roster.crimson_crow -- an action may replace the table
				local level = Economy.AWAKEN[tier].level
				if level then
					unit.level = level - 1
					t.expect(Upgrades.canAwaken(p, "crimson_crow")).toBe(false)
					fails(p, ctx, "Roster.awaken", { unitId = "crimson_crow" }, "AWAKEN_LEVEL")
					unit.level = level
				end
				t.expect(Upgrades.canAwaken(p, "crimson_crow")).toBe(true)
				local result: any = Meta.run(p, ctx, "Roster.awaken", { unitId = "crimson_crow" }, true)
				t.expect(result.data.awakening).toBe(tier)
			end
			t.expect(p.wallet.AWAKEN_MAT).toBe(0)
			t.expect(p.wallet.GOLD).toBe(0)
			t.expect(Counters.get(p, "life", "UNITS_AWAKENED")).toBe(5)
			fails(p, ctx, "Roster.awaken", { unitId = "crimson_crow" }, "MAX_AWAKENING")
			fails(p, ctx, "Roster.awaken", { unitId = "yellow_flash" }, "NOT_ENOUGH_GOLD")
		end)

		t.it("exchanges points for a missing unit only", function()
			local p, ctx = setup({ SUMMON_POINTS = 360 })
			fails(p, ctx, "Roster.exchange", { unitId = "yellow_flash" }, "ALREADY_OWNED")
			fails(p, ctx, "Roster.exchange", { unitId = "nobody" }, "UNKNOWN_UNIT")
			fails(p, ctx, "Roster.exchange", { unitId = "flame_fist" }, "UNKNOWN_UNIT") -- an engine-test unit
			t.expect((Meta.run(p, ctx, "Roster.exchange", { unitId = "limitless_frost" }, true)).ok).toBe(true)
			t.expect(p.roster.limitless_frost.level).toBe(1)
			t.expect(p.wallet.SUMMON_POINTS).toBe(60)
			fails(p, ctx, "Roster.exchange", { unitId = "jade_empress" }, "NOT_ENOUGH_SUMMON_POINTS")
			t.expect((Meta.run(p, ctx, "Roster.exchange", { unitId = "tidebreaker" }, true)).ok).toBe(true)
			t.expect(p.wallet.SUMMON_POINTS).toBe(0)
		end)

		t.it("uses extra copies for five +, and pays Gold for a Rare or Epic with no use", function()
			local p, ctx = setup()
			fails(p, ctx, "Roster.useCopy", { unitId = "yellow_flash" }, "NO_COPY")
			fails(p, ctx, "Roster.useCopy", { unitId = "limitless_frost" }, "UNIT_NOT_OWNED")
			for _, id in { "yellow_flash", "crimson_crow" } do
				for _ = 1, Economy.GRADE_MAX do
					t.expect(Upgrades.duplicate(p, id)).toEqual({ copy = true })
					Ledger.addUnit(p, ctx, id, "summon")
				end
			end
			-- Five in the bag are as good as five used.
			t.expect(Upgrades.duplicate(p, "crimson_crow")).toEqual({ gold = Economy.DUPLICATE_GOLD.EPIC })
			for grade = 1, Economy.GRADE_MAX do
				for _, id in { "yellow_flash", "crimson_crow" } do
					t.expect((Meta.run(p, ctx, "Roster.useCopy", { unitId = id }, true)).ok).toBe(true)
					t.expect(p.roster[id].grade).toBe(grade)
					t.expect(Upgrades.copies(p, id)).toBe(Economy.GRADE_MAX - grade)
				end
			end
			t.expect(Upgrades.duplicate(p, "yellow_flash")).toEqual({ copy = true })
			t.expect(Upgrades.duplicate(p, "crimson_crow")).toEqual({ gold = Economy.DUPLICATE_GOLD.EPIC })
			Ledger.addUnit(p, ctx, "yellow_flash", "summon")
			Ledger.addUnit(p, ctx, "crimson_crow", "summon")
			t.expect(#Table.sortedKeys(p.copies)).toBe(1)
			t.expect(p.wallet.GOLD).toBe(Economy.DUPLICATE_GOLD.EPIC)
			t.expect(p.wallet.AWAKEN_MAT).toBe(0)
			fails(p, ctx, "Roster.useCopy", { unitId = "yellow_flash" }, "MAX_PLUS")
		end)

		t.it("uses several copies at once, or none, and counts each as an upgrade", function()
			local p, ctx = setup()
			for _ = 1, 3 do
				Ledger.addUnit(p, ctx, "yellow_flash", "summon")
			end
			local paid = Ledger.addUnit(p, ctx, "yellow_flash", "paid_summon").copy :: string
			for _, count in { 0, -1, 1.5, 6 } do
				fails(p, ctx, "Roster.useCopy", { unitId = "yellow_flash", count = count }, "BAD_ARGS")
			end
			fails(p, ctx, "Roster.useCopy", { unitId = "yellow_flash", count = 5 }, "NO_COPY")
			local result: any = Meta.run(p, ctx, "Roster.useCopy", { unitId = "yellow_flash", count = 3 }, true)
			t.expect(result.data.grade).toBe(3)
			t.expect(p.copies[paid]).toBe(nil)
			t.expect(Upgrades.copies(p, "yellow_flash")).toBe(1)
			t.expect(Counters.get(p, "day", "UPGRADES_DONE")).toBe(3)
			t.expect(Counters.get(p, "life", "UNITS_LEVELED")).toBe(0)
			fails(p, ctx, "Roster.useCopy", { unitId = "yellow_flash", count = 3 }, "MAX_PLUS")
		end)

		t.it("uses up a paid copy before one that anybody can sell", function()
			local p, ctx = setup()
			local free = Ledger.addUnit(p, ctx, "yellow_flash", "summon").copy :: string
			Ledger.addUnit(p, ctx, "yellow_flash", "paid_summon")
			Meta.run(p, ctx, "Roster.useCopy", { unitId = "yellow_flash" }, true)
			t.expect(Table.sortedKeys(p.copies)).toEqual({ free })
		end)
	end)

	t.describe("Snapshot", function()
		t.it("feeds level, awakening and gear into the stats", function()
			local p = setup()
			local unit = p.roster.yellow_flash
			local base = Snapshot.fromProfile(p, "yellow_flash").stats
			t.expect(base).toEqual(Snapshot.stats("yellow_flash", 1))
			unit.level = 11
			t.expect(Snapshot.fromProfile(p, "yellow_flash").stats.hp).toBe(math.floor(490 * 1.2 * 1.5))
			unit.awakening = 3
			t.expect(Snapshot.fromProfile(p, "yellow_flash").stats.hp).toBe(math.floor(490 * 1.2 * 1.5 * 1.05))
			p.gear.w = {
				defId = "weapon_masterwork",
				level = 5,
				secondary = "CRIT_DMG",
				origin = "test",
				paidDerived = false,
				bound = true,
				favorite = false,
				createdAt = 0,
			}
			unit.weapon = "w"
			local stats = Snapshot.fromProfile(p, "yellow_flash").stats
			t.expect(stats.atk).toBe(math.floor(140 * 1.2 * 1.5 * 1.05 * 1.18))
			t.expect(stats.critDmg).toBeCloseTo(1.5 + 0.135 * 1.5)
		end)

		t.it("awakening changes every unit's passive and Ult, and never the shared data", function()
			local moves, passives = Table.clone(Moves), Table.clone(Passives)
			for _, id in Units.order do
				local plain = Snapshot.unit(id)
				local first = Snapshot.unit(id, { awakening = 1 })
				local second = Snapshot.unit(id, { awakening = 2 })
				local a: any, b: any = Table.clone(plain.passive), Table.clone(first.passive)
				a.text, b.text = nil, nil
				if Table.equal(a, b) then
					error(`{id}: the first awakening does nothing`)
				end
				t.expect(first.kit.ULT).toBe(plain.kit.ULT)
				if Table.equal(second.kit.ULT, plain.kit.ULT) then
					error(`{id}: the second awakening does nothing`)
				end
				t.expect(second.stats).toEqual(plain.stats)
				local third, fourth = Snapshot.unit(id, { awakening = 3 }), Snapshot.unit(id, { awakening = 4 })
				t.expect(third.kit.SKILL).toBe(plain.kit.SKILL)
				if Table.equal(fourth.kit.SKILL, plain.kit.SKILL) then
					error(`{id}: the fourth awakening does nothing`)
				end
				t.expect(fourth.stats).toEqual(third.stats)
				t.expect(Snapshot.unit(id, { awakening = 5 }).stats.hp > fourth.stats.hp).toBe(true)
			end
			t.expect(Table.equal(Moves, moves)).toBe(true)
			t.expect(Table.equal(Passives, passives)).toBe(true)
			local ult = Snapshot.unit("yellow_flash", { awakening = 2 }).kit.ULT
			local plain = Units.byId.yellow_flash.kit.ULT
			t.expect(ult.effects[1].mult).toBeCloseTo((Moves[plain].effects[1] :: any).mult * (1 + Economy.AWAKEN_ULT))
		end)

		t.it("says what the first awakening does, for every unit", function()
			for _, id in Units.order do
				local passive = Passives[Units.byId[id].passive]
				local gain = Awakening.gain(passive)
				t.expect(#gain > 10).toBe(true)
				if gain == passive.text then
					error(`{id}: the first awakening reads like nothing changes`)
				end
			end
		end)

		t.it("raises HP, ATK and DEF with every grade", function()
			local p = setup()
			local base = Snapshot.fromProfile(p, "yellow_flash").stats
			p.roster.yellow_flash.grade = 5
			local top = Snapshot.fromProfile(p, "yellow_flash").stats
			for _, stat in { "hp", "atk", "def" } do
				local ratio = (top :: any)[stat] / (base :: any)[stat]
				t.expect(math.abs(ratio - 1.1) < 0.02).toBe(true) -- whole numbers
			end
			t.expect(top.spd).toBe(base.spd)
			t.expect(top.critRate).toBe(base.critRate)
		end)

		t.it("puts a level-1 team of Rares near 1,000 power, whatever the order", function()
			local starters: { string } = Ladder.CREW
			local p = Fixtures.profile(Fixtures.ctx(), nil, starters)
			local power = Snapshot.teamPower(p, starters)
			t.expect(power).toBeCloseTo(1000, 25)
			t.expect(Snapshot.teamPower(p, { starters[4], starters[2], starters[1], starters[3] })).toBe(power)
			t.expect(Snapshot.unitPower(p, starters[1], { level = 2 }) > Snapshot.unitPower(p, starters[1])).toBe(true)
		end)
	end)
end
