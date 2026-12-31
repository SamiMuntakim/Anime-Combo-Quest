--!strict
-- Equipping, upgrades, reforging and salvage.

local Counters = require("../../src/shared/Meta/Counters")
local Fixtures = require("../lib/MetaFixtures")
local GearData = require("../../src/shared/Data/Gear")
local Ledger = require("../../src/shared/Meta/Ledger")
local Meta = require("../../src/shared/Meta")
local Profile = require("../../src/shared/Meta/Profile")
local Snapshot = require("../../src/shared/Content/Snapshot")
local Table = require("../../src/shared/Meta/Table")
local Upgrades = require("../../src/shared/Meta/Upgrades")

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

		t.it("unique items have four qualities, with the numbers of plain gear", function()
			for _, id in GearData.itemOrder do
				local item = GearData.items[id]
				t.expect(#item.text <= 80).toBe(true)
				t.expect(item.effect.id).toBe(id)
				t.expect(item.secondary ~= item.main).toBe(true)
				for _, quality in GearData.ITEM_QUALITIES do
					local def = GearData.byId[GearData.itemId(id, quality)]
					t.expect({ def.item :: any, def.quality, def.slot }).toEqual({ id, quality, item.slot })
				end
			end
			t.expect(GearData.bonuses("rusty_hook_epic", 5, "HP"))
				.toEqual(GearData.bonuses("weapon_masterwork", 5, "HP"))
			-- Mythic is only a lucky drop.
			for defId, def in GearData.byId do
				t.expect(def.quality ~= "MYTHIC" or def.item ~= nil).toBe(true)
				t.expect(GearData.effect(defId) ~= nil).toBe(def.item ~= nil)
			end
		end)

		t.it("a unique item works for whoever wears it, once per team", function()
			local p, ctx, uids = setup({ "smoke_pellet_rare", "smoke_pellet_mythic", "bell_blade_epic" })
			t.expect(p.gear[uids[1]].secondary).toBe("ATK")
			run(p, ctx, "Gear.equip", { unitId = "yellow_flash", uid = uids[1] })
			run(p, ctx, "Gear.equip", { unitId = "crimson_crow", uid = uids[2] })
			run(p, ctx, "Gear.equip", { unitId = "crimson_crow", uid = uids[3] })
			local function ids(team: { string }): { [string]: { string } }
				local out = {}
				for _, unit in Snapshot.teamFromProfile(p, team) do
					local list = {}
					for _, item in unit.items or {} do
						table.insert(list, item.id)
					end
					out[unit.defId] = list
				end
				return out
			end
			t.expect(ids({ "yellow_flash", "crimson_crow" }))
				.toEqual({ yellow_flash = { "smoke_pellet" }, crimson_crow = { "bell_blade" } })
			t.expect(#ids({ "crimson_crow" }).crimson_crow).toBe(2)
		end)

		t.it("equips a unique item before plain gear that is only as good", function()
			local p, ctx, uids = setup({ "weapon_masterwork", "bell_blade_epic", "bell_blade_epic", "weapon_astral" })
			run(p, ctx, "Gear.favorite", { uid = uids[4], on = true })
			run(p, ctx, "Gear.equip", { unitId = "limitless_frost", uid = uids[4] })
			local best = run(p, ctx, "Gear.equipBest", { unitId = "yellow_flash" }).data.weapon
			-- Clearly better numbers win.
			t.expect(p.gear[best].defId).toBe("weapon_astral")
			run(p, ctx, "Gear.equip", { unitId = "lightning_avenger", uid = uids[4] })
			run(p, ctx, "Gear.equipBest", { unitId = "yellow_flash" })
			t.expect(p.gear[p.roster.yellow_flash.weapon].defId).toBe("bell_blade_epic")
			-- A second one would do nothing on this team.
			run(p, ctx, "Gear.equipBest", { unitId = "crimson_crow" })
			t.expect(p.gear[p.roster.crimson_crow.weapon].defId).toBe("weapon_masterwork")
		end)

		t.it("turns the pieces of old sets into plain gear", function()
			local p = Fixtures.profile(Fixtures.ctx())
			local old: any = Table.clone(p)
			old.schemaVersion = 1
			old.gear.a = { defId = "weapon_kite_astral", level = 3, secondary = "CRIT_RATE" }
			old.gear.b = { defId = "charm_snail_masterwork", level = 0, secondary = "HP" }
			old.gear.c = { defId = "charm_hp_masterwork", level = 0, secondary = "ATK" }
			old.commerce.inbox = { { id = "m", reward = { gear = { { defId = "charm_tea_astral" } } } } }
			old.cosmetics.title_raid_basalt = { source = "EARNED", at = 0 }
			old.cosmetics.title_raid_brrr = { source = "EARNED", at = 0 }
			old.equipped.TITLE = "title_raid_brrr"
			local new = Profile.upgrade(old, 0)
			t.expect(new.gear.a.defId).toBe("weapon_astral")
			t.expect(new.gear.a.level).toBe(3)
			t.expect(new.gear.b.defId).toBe("charm_def_masterwork")
			t.expect(new.gear.c.defId).toBe("charm_hp_masterwork")
			t.expect((new.commerce.inbox[1].reward :: any).gear[1].defId).toBe("charm_hp_astral")
			t.expect(new.cosmetics.title_raid_brrr).toBe(nil)
			t.expect(new.cosmetics.title_raid_basalt).toBe(nil)
			t.expect((new.equipped :: any).TITLE).toBe(nil)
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

		t.it("salvaging gives back exactly the ore that was put in, for every piece and level", function()
			local start = { GEAR_ORE = 5000, GOLD = 50000 }
			for defId in GearData.byId do
				for level = 0, 10 do
					local p, ctx, uids = setup({ defId }, start)
					ctx.passes.PASS_DOUBLE_DROPS = true -- boosts must not add to it
					if level > 0 then
						t.expect(run(p, ctx, "Gear.upgrade", { uid = uids[1], levels = level }).ok).toBe(true)
					end
					local gold, ore = p.wallet.GOLD, Upgrades.salvageOre(defId, level)
					t.expect(run(p, ctx, "Gear.salvage", { uids = uids }).data.ore).toBe(ore)
					t.expect(p.gear[uids[1]]).toBe(nil)
					t.expect(p.wallet.GEAR_ORE).toBe(start.GEAR_ORE + Upgrades.salvageOre(defId))
					t.expect(p.wallet.GOLD).toBe(gold) -- stays spent
				end
			end
		end)

		t.it("an upgraded piece that is worn or has a heart stays safe; one from the market pays once", function()
			local p, ctx, uids = setup({ "weapon_common", "bell_blade_epic" }, { GEAR_ORE = 25, GOLD = 125 })
			run(p, ctx, "Gear.upgrade", { uid = uids[1], levels = 2 })
			run(p, ctx, "Gear.equip", { unitId = "yellow_flash", uid = uids[1] })
			fails(p, ctx, "Gear.salvage", { uids = { uids[1] } }, "GEAR_EQUIPPED")
			run(p, ctx, "Gear.unequip", { unitId = "yellow_flash", slot = "WEAPON" })
			run(p, ctx, "Gear.favorite", { uid = uids[1], on = true })
			fails(p, ctx, "Gear.salvage", { uids = { uids[1] } }, "GEAR_FAVORITE")
			run(p, ctx, "Gear.favorite", { uid = uids[1], on = false })
			-- As the auction house moves it: out of one bag, into another.
			local buyer = Fixtures.profile(ctx)
			Ledger.putItem(buyer, ctx, Ledger.takeItem(p, ctx, uids[1], "auction"), "auction", false)
			fails(p, ctx, "Gear.salvage", { uids = { uids[1] } }, "GEAR_NOT_FOUND")
			t.expect(run(buyer, ctx, "Gear.salvage", { uids = { uids[1] } }).data.ore).toBe(5 + 25)
			fails(buyer, ctx, "Gear.salvage", { uids = { uids[1] } }, "GEAR_NOT_FOUND")
		end)

		t.it("upgrades several levels at once for the same price, or none of them", function()
			local p, ctx, uids = setup({ "weapon_common" }, { GEAR_ORE = 400, GOLD = 3500 })
			for _, levels in { 0, -1, 1.5, 11 } do
				fails(p, ctx, "Gear.upgrade", { uid = uids[1], levels = levels }, "BAD_ARGS")
			end
			t.expect(Upgrades.affordableGear(p, "weapon_common", 0)).toBe(10)
			run(p, ctx, "Gear.upgrade", { uid = uids[1] })
			fails(p, ctx, "Gear.upgrade", { uid = uids[1], levels = 10 }, "MAX_LEVEL")
			t.expect(run(p, ctx, "Gear.upgrade", { uid = uids[1], levels = 9 }).data.level).toBe(10)
			t.expect({ p.wallet.GEAR_ORE, p.wallet.GOLD }).toEqual({ 0, 0 })
			t.expect(Counters.get(p, "life", "GEAR_UPGRADED")).toBe(10)
			t.expect(Upgrades.affordableGear(p, "weapon_common", 10)).toBe(0)
		end)

		t.it("shares out the best gear in the whole team, and leaves others theirs", function()
			local p, ctx, uids = setup({
				"weapon_astral",
				"weapon_masterwork",
				"weapon_refined",
				"weapon_common",
				"charm_hp_refined",
			})
			local team = { "yellow_flash", "crimson_crow", "", "" }
			p.teams.presets[p.teams.active].slots = team
			run(p, ctx, "Gear.equip", { unitId = "lightning_avenger", uid = uids[1] })
			run(p, ctx, "Gear.equip", { unitId = "yellow_flash", uid = uids[4] })
			local before = Snapshot.teamPower(p, team)
			t.expect(run(p, ctx, "Gear.equipTeam", {}).data.changed).toBe(true)
			t.expect(Snapshot.teamPower(p, team) > before).toBe(true)
			t.expect(p.roster.lightning_avenger.weapon).toBe(uids[1])
			local worn = { p.roster.yellow_flash.weapon, p.roster.crimson_crow.weapon }
			table.sort(worn)
			local best = { uids[2], uids[3] }
			table.sort(best)
			t.expect(worn).toEqual(best)
			t.expect((p.roster.yellow_flash.charm or p.roster.crimson_crow.charm)).toBe(uids[5])
			t.expect(run(p, ctx, "Gear.equipTeam", {}).data.changed).toBe(false)
		end)

		t.it("remembers when the player last looked at each kind", function()
			local p, ctx = setup({})
			ctx.now += 100
			run(p, ctx, "Gear.look", { slot = "WEAPON" })
			t.expect(p.gearSeen).toEqual({ WEAPON = ctx.now, CHARM = ctx.now - 100 })
			run(p, ctx, "Gear.look", {})
			t.expect(p.gearSeen.CHARM).toBe(ctx.now)
			fails(p, ctx, "Gear.look", { slot = "HAT" }, "BAD_ARGS")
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
			fails(p, ctx, "Gear.salvage", { uids = { uids[1], uids[5] } }, "GEAR_UPGRADED")
			local result = run(p, ctx, "Gear.salvage", { uids = { uids[1], uids[2], uids[3] } })
			t.expect(result.data.ore).toBe(35)
			t.expect(p.wallet.GEAR_ORE).toBe(35)
			t.expect(Ledger.gearCount(p)).toBe(2)
		end)
	end)
end
