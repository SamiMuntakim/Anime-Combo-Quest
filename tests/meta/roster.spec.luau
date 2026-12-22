--!strict
-- Leveling, awakening, the shard exchange, and what they do to battle stats.

local Counters = require("../../src/shared/Meta/Counters")
local Economy = require("../../src/shared/Data/Economy")
local Fixtures = require("../lib/MetaFixtures")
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
			t.expect(Upgrades.levelCost(1, 29)).toEqual({ UNIT_XP = 2465, GOLD = 4930 })
			local p, ctx = setup({ GOLD = 4930, UNIT_XP = 2465 })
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

		t.it("awakens three times and no more", function()
			local p, ctx = setup({ GOLD = 3500, AWAKEN_MAT = 175 })
			for tier = 1, 3 do
				local result: any = Meta.run(p, ctx, "Roster.awaken", { unitId = "crimson_crow" }, true)
				t.expect(result.data.awakening).toBe(tier)
			end
			t.expect(p.wallet.AWAKEN_MAT).toBe(0)
			t.expect(p.wallet.GOLD).toBe(0)
			t.expect(Counters.get(p, "life", "UNITS_AWAKENED")).toBe(3)
			fails(p, ctx, "Roster.awaken", { unitId = "crimson_crow" }, "MAX_AWAKENING")
			fails(p, ctx, "Roster.awaken", { unitId = "yellow_flash" }, "NOT_ENOUGH_GOLD")
		end)

		t.it("exchanges shards for a missing unit only", function()
			local p, ctx = setup({ AWAKEN_MAT = 275 })
			fails(p, ctx, "Roster.exchange", { unitId = "yellow_flash" }, "ALREADY_OWNED")
			fails(p, ctx, "Roster.exchange", { unitId = "nobody" }, "UNKNOWN_UNIT")
			fails(p, ctx, "Roster.exchange", { unitId = "gale_ronin" }, "UNKNOWN_UNIT") -- art not finished
			t.expect((Meta.run(p, ctx, "Roster.exchange", { unitId = "limitless_frost" }, true)).ok).toBe(true)
			t.expect(p.roster.limitless_frost.level).toBe(1)
			t.expect(p.wallet.AWAKEN_MAT).toBe(75)
			t.expect((Meta.run(p, ctx, "Roster.exchange", { unitId = "cherry_blossom_medic" }, true)).ok).toBe(true)
			t.expect(p.wallet.AWAKEN_MAT).toBe(0)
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
			t.expect(stats.atk).toBe(math.floor(140 * 1.2 * 1.5 * 1.05 * 1.24))
			t.expect(stats.critDmg).toBeCloseTo(1.77)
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
			end
			t.expect(Table.equal(Moves, moves)).toBe(true)
			t.expect(Table.equal(Passives, passives)).toBe(true)
			local ult = Snapshot.unit("yellow_flash", { awakening = 2 }).kit.ULT
			t.expect(ult.effects[1].mult).toBeCloseTo(1.4 * (1 + Economy.AWAKEN_POTENCY))
		end)

		t.it("puts the level-1 starter team near 1,000 power, whatever the order", function()
			local p = setup()
			local power = Snapshot.teamPower(p, p.teams.presets[1].slots)
			t.expect(power).toBeCloseTo(1000, 25)
			t.expect(Snapshot.teamPower(p, { "orange_fox_ninja", "crimson_crow", "yellow_flash", "lightning_avenger" }))
				.toBe(power)
			t.expect(Snapshot.unitPower(p, "yellow_flash", { level = 2 }) > Snapshot.unitPower(p, "yellow_flash"))
				.toBe(true)
		end)
	end)
end
