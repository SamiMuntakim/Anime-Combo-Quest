--!strict
-- Equipping, upgrades, reforging and salvage.

local Counters = require("../../src/shared/Meta/Counters")
local Fixtures = require("../lib/MetaFixtures")
local GearData = require("../../src/shared/Data/Gear")
local Ledger = require("../../src/shared/Meta/Ledger")
local Meta = require("../../src/shared/Meta")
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

		t.it("upgrades to +5 for exactly 150 ore and 750 gold", function()
			local p, ctx, uids = setup({ "weapon_common" }, { GEAR_ORE = 150, GOLD = 750 })
			for level = 1, 5 do
				t.expect(run(p, ctx, "Gear.upgrade", { uid = uids[1] }).data.level).toBe(level)
			end
			t.expect(p.wallet.GEAR_ORE).toBe(0)
			t.expect(p.wallet.GOLD).toBe(0)
			t.expect(Counters.get(p, "life", "GEAR_UPGRADED")).toBe(5)
			fails(p, ctx, "Gear.upgrade", { uid = uids[1] }, "MAX_LEVEL")
			local plain = GearData.bonuses("weapon_common", 0, "CRIT_RATE")
			t.expect(GearData.bonuses("weapon_common", 5, "CRIT_RATE").ATK).toBeCloseTo(plain.ATK * 2)
		end)

		t.it("reforges to the chosen stat, never the main stat or one that isn't real", function()
			local p, ctx, uids = setup({ "weapon_common" }, { GEAR_ORE = 50, GOLD = 250 })
			fails(p, ctx, "Gear.reforge", { uid = uids[1], stat = "ATK" }, "BAD_STAT")
			fails(p, ctx, "Gear.reforge", { uid = uids[1], stat = "SPEED" }, "BAD_STAT")
			fails(p, ctx, "Gear.reforge", { uid = uids[1], stat = "CRIT_RATE" }, "SAME_STAT")
			t.expect(run(p, ctx, "Gear.reforge", { uid = uids[1], stat = "HP" }).data.secondary).toBe("HP")
			t.expect(p.wallet.GEAR_ORE).toBe(0)
			fails(p, ctx, "Gear.reforge", { uid = uids[1], stat = "DEF" }, "NOT_ENOUGH_GOLD")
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
