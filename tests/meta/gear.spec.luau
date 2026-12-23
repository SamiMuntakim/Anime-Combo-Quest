--!strict
-- Equipping, upgrades, reforging and salvage.

local Counters = require("../../src/shared/Meta/Counters")
local Fixtures = require("../lib/MetaFixtures")
local GearData = require("../../src/shared/Data/Gear")
local Ledger = require("../../src/shared/Meta/Ledger")
local Meta = require("../../src/shared/Meta")
local Snapshot = require("../../src/shared/Content/Snapshot")
local Table = require("../../src/shared/Meta/Table")

return function(t)
	-- A player with the given items; returns their uids in the same order.
	local function setup(items: { string }, wallet: any?)
		local ctx = Fixtures.ctx()
		local p = Fixtures.profile(ctx, wallet)
		local gear = {}
		for i, defId in items do
			gear[i] = { defId = defId }
		end
		return p, ctx, Ledger.grant(p, ctx, { gear = gear }, "test").gear
	end
	local function run(p: any, ctx: any, action: string, args: any): any
		return (Meta.run(p, ctx, action, args, true))
	end
	local function fails(p: any, ctx: any, action: string, args: any, err: string)
		local before = Table.clone(p)
		t.expect(run(p, ctx, action, args).err).toBe(err)
		t.expect(p).toEqual(before)
	end

	t.describe("Gear", function()
		t.it("keeps an item on one unit only", function()
			local p, ctx, uids = setup({ "weapon_common", "charm_hp_common" })
			run(p, ctx, "Gear.equip", { unitId = "yellow_flash", uid = uids[1] })
			run(p, ctx, "Gear.equip", { unitId = "yellow_flash", uid = uids[2] })
			t.expect(p.roster.yellow_flash.weapon).toBe(uids[1])
			t.expect(p.roster.yellow_flash.charm).toBe(uids[2])
			local moved = run(p, ctx, "Gear.equip", { unitId = "crimson_crow", uid = uids[1] })
			t.expect(moved.data.movedFrom).toBe("yellow_flash")
			t.expect(p.roster.yellow_flash.weapon).toBe(nil)
			t.expect(p.roster.crimson_crow.weapon).toBe(uids[1])
			run(p, ctx, "Gear.unequip", { unitId = "crimson_crow", slot = "WEAPON" })
			t.expect(p.roster.crimson_crow.weapon).toBe(nil)
			fails(p, ctx, "Gear.equip", { unitId = "limitless_frost", uid = uids[1] }, "UNIT_NOT_OWNED")
			fails(p, ctx, "Gear.equip", { unitId = "yellow_flash", uid = "nope" }, "GEAR_NOT_FOUND")
			fails(p, ctx, "Gear.unequip", { unitId = "yellow_flash", slot = "HAT" }, "BAD_ARGS")
		end)

		t.it("equips the best free items and takes nothing from other units", function()
			local p, ctx, uids =
				setup({ "weapon_common", "weapon_masterwork", "weapon_refined", "charm_hp_refined", "charm_hp_common" })
			run(p, ctx, "Gear.equip", { unitId = "crimson_crow", uid = uids[2] })
			local result = run(p, ctx, "Gear.equipBest", { unitId = "yellow_flash" })
			t.expect(result.data).toEqual({ weapon = uids[3], charm = uids[4], changed = true })
			t.expect(p.roster.crimson_crow.weapon).toBe(uids[2])
			t.expect(run(p, ctx, "Gear.equipBest", { unitId = "yellow_flash" }).data.changed).toBe(false)
		end)

		t.it("a set is a weapon and a charm of one name, whatever their quality", function()
			for _, id in GearData.setOrder do
				for _, quality in { "masterwork", "astral" } do
					local weapon = GearData.setPiece(id, "weapon", quality)
					local charm = GearData.setPiece(id, "charm", "astral")
					t.expect((GearData.setOf(weapon, charm) :: any).id).toBe(id)
					t.expect((GearData.setOf(charm, weapon) :: any).id).toBe(id)
					t.expect(GearData.setOf(weapon, weapon)).toBe(nil)
					t.expect(GearData.setOf(weapon, "charm_hp_astral")).toBe(nil)
					-- A piece alone is exactly an item of its quality.
					t.expect(GearData.bonuses(weapon, 5, "CRIT_RATE"))
						.toEqual(GearData.bonuses(`weapon_{quality}`, 5, "CRIT_RATE"))
				end
				t.expect(#GearData.sets[id].text <= 80).toBe(true)
			end
			t.expect(GearData.setOf(nil, "charm_hp_astral")).toBe(nil)
			t.expect(GearData.setOf("weapon_astral", "charm_hp_astral")).toBe(nil)
		end)

		t.it("puts a set's bonus on whoever wears both pieces", function()
			local p, ctx, uids = setup({ "weapon_snail_masterwork", "charm_snail_astral" })
			run(p, ctx, "Gear.equip", { unitId = "yellow_flash", uid = uids[1] })
			t.expect(Snapshot.fromProfile(p, "yellow_flash").set).toBe(nil)
			run(p, ctx, "Gear.equip", { unitId = "yellow_flash", uid = uids[2] })
			t.expect(Snapshot.fromProfile(p, "yellow_flash").set).toEqual(GearData.sets.snail.bonus)
			t.expect(Snapshot.fromProfile(p, "crimson_crow").set).toBe(nil)
		end)

		t.it("equips a set before a pair that is only as good", function()
			local p, ctx, uids = setup({ "weapon_masterwork", "weapon_snail_masterwork", "charm_snail_masterwork" })
			local best = run(p, ctx, "Gear.equipBest", { unitId = "yellow_flash" }).data
			t.expect({ best.weapon, best.charm }).toEqual({ uids[2], uids[3] })
			-- But not before clearly better numbers.
			local q, ctx2, more = setup({ "weapon_astral", "weapon_snail_masterwork", "charm_snail_masterwork" })
			t.expect(run(q, ctx2, "Gear.equipBest", { unitId = "yellow_flash" }).data.weapon).toBe(more[1])
		end)

		t.it("salvages set pieces like any other, for the ore of their quality", function()
			local p, ctx, uids = setup({ "weapon_kite_masterwork", "weapon_masterwork" })
			local set = run(p, ctx, "Gear.salvage", { uids = { uids[1] } }).data.ore
			t.expect(run(p, ctx, "Gear.salvage", { uids = { uids[2] } }).data.ore).toBe(set)
		end)

		t.it("upgrades to +10 for exactly 400 ore and 3,500 gold", function()
			local p, ctx, uids = setup({ "weapon_common" }, { GEAR_ORE = 400, GOLD = 3500 })
			for level = 1, 10 do
				t.expect(run(p, ctx, "Gear.upgrade", { uid = uids[1] }).data.level).toBe(level)
			end
			t.expect(p.wallet.GEAR_ORE).toBe(0)
			t.expect(p.wallet.GOLD).toBe(0)
			t.expect(Counters.get(p, "life", "GEAR_UPGRADED")).toBe(10)
			fails(p, ctx, "Gear.upgrade", { uid = uids[1] }, "MAX_LEVEL")
			local plain = GearData.bonuses("weapon_common", 0, "CRIT_RATE")
			t.expect(GearData.bonuses("weapon_common", 10, "CRIT_RATE").ATK).toBeCloseTo(plain.ATK * 2)
		end)

		t.it("salvages loose items and protects the rest", function()
			local p, ctx, uids = setup(
				{ "weapon_common", "weapon_refined", "charm_hp_masterwork", "charm_def_common", "weapon_common" },
				{ GEAR_ORE = 10, GOLD = 50 }
			)
			run(p, ctx, "Gear.equip", { unitId = "yellow_flash", uid = uids[4] })
			run(p, ctx, "Gear.favorite", { uid = uids[5], on = true })
			fails(p, ctx, "Gear.salvage", { uids = { uids[1], uids[4] } }, "GEAR_EQUIPPED")
			fails(p, ctx, "Gear.salvage", { uids = { uids[5] } }, "GEAR_FAVORITE")
			fails(p, ctx, "Gear.salvage", { uids = { uids[1], uids[1] } }, "GEAR_NOT_FOUND")
			fails(p, ctx, "Gear.salvage", { uids = {} }, "BAD_ARGS")
			run(p, ctx, "Gear.favorite", { uid = uids[5], on = false })
			run(p, ctx, "Gear.upgrade", { uid = uids[5] })
			fails(p, ctx, "Gear.salvage", { uids = { uids[5] } }, "GEAR_UPGRADED")
			local result = run(p, ctx, "Gear.salvage", { uids = { uids[1], uids[2], uids[3] } })
			t.expect(result.data.ore).toBe(35)
			t.expect(p.wallet.GEAR_ORE).toBe(35)
			t.expect(Ledger.gearCount(p)).toBe(2)
		end)
	end)
end
