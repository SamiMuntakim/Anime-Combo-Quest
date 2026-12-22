--!strict
-- Equip, upgrade, reforge, salvage, favorite.

local Counters = require("../Counters")
local GearData = require("../../Data/Gear")
local Ledger = require("../Ledger")
local Snapshot = require("../../Content/Snapshot")
local Table = require("../Table")
local Types = require("../Types")
local Upgrades = require("../Upgrades")

type Profile = Types.Profile
type Ctx = Types.Ctx
type Result = Types.Result
type RosterUnit = Types.RosterUnit

local Gear = {}

local function worn(unit: RosterUnit, slot: string): string?
	return if slot == "WEAPON" then unit.weapon else unit.charm
end

local function wear(unit: RosterUnit, slot: string, uid: string?)
	if slot == "WEAPON" then
		unit.weapon = uid
	else
		unit.charm = uid
	end
end

-- Which unit has each equipped item: uid -> unit id.
function Gear.wearers(p: Profile): { [string]: string }
	local out = {}
	for unitId, unit in p.roster do
		for _, uid in { unit.weapon or "", unit.charm or "" } do
			if uid ~= "" then
				out[uid] = unitId
			end
		end
	end
	return out
end

local function put(p: Profile, unitId: string, uid: string): string?
	local slot = GearData.byId[p.gear[uid].defId].slot
	local from = Gear.wearers(p)[uid]
	if from then
		wear(p.roster[from], slot, nil)
	end
	wear(p.roster[unitId], slot, uid)
	return if from ~= unitId then from else nil
end

local function equip(p: Profile, _ctx: Ctx, args: any): Result
	if not p.roster[args.unitId] then
		return { ok = false, err = "UNIT_NOT_OWNED" }
	elseif not p.gear[args.uid] then
		return { ok = false, err = "GEAR_NOT_FOUND" }
	end
	return { ok = true, data = { movedFrom = put(p, args.unitId, args.uid) } }
end

local function unequip(p: Profile, _ctx: Ctx, args: any): Result
	local unit = p.roster[args.unitId]
	if not unit then
		return { ok = false, err = "UNIT_NOT_OWNED" }
	elseif args.slot ~= "WEAPON" and args.slot ~= "CHARM" then
		return { ok = false, err = "BAD_ARGS" }
	end
	wear(unit, args.slot, nil)
	return { ok = true, data = {} }
end

-- The items that would give the unit the most power, without taking anything
-- another unit is wearing.
local function equipBest(p: Profile, _ctx: Ctx, args: any): Result
	local unitId: string = args.unitId
	local unit = p.roster[unitId]
	if not unit then
		return { ok = false, err = "UNIT_NOT_OWNED" }
	end
	local wearers = Gear.wearers(p)
	local before = { unit.weapon, unit.charm }
	for _, slot in { "WEAPON", "CHARM" } do
		local bestUid, bestPower = worn(unit, slot), Snapshot.unitPower(p, unitId)
		for _, uid in Table.sortedKeys(p.gear) do
			if GearData.byId[p.gear[uid].defId].slot == slot and (wearers[uid] == nil or wearers[uid] == unitId) then
				local power =
					Snapshot.unitPower(p, unitId, if slot == "WEAPON" then { weapon = uid } else { charm = uid })
				if power > bestPower then
					bestUid, bestPower = uid, power
				end
			end
		end
		wear(unit, slot, bestUid)
	end
	return {
		ok = true,
		data = {
			weapon = unit.weapon,
			charm = unit.charm,
			changed = unit.weapon ~= before[1] or unit.charm ~= before[2],
		},
	}
end

local function upgrade(p: Profile, ctx: Ctx, args: any): Result
	local item = p.gear[args.uid]
	if not item then
		return { ok = false, err = "GEAR_NOT_FOUND" }
	end
	local costs = Upgrades.gearCost(item.level)
	if not costs then
		return { ok = false, err = "MAX_LEVEL" }
	end
	local short = Upgrades.shortOf(p, costs)
	if short then
		return { ok = false, err = short }
	end
	Ledger.spend(p, ctx, costs, "gear_upgrade")
	item.level += 1
	Counters.add(p, "GEAR_UPGRADED")
	Counters.add(p, "UPGRADES_DONE")
	return { ok = true, data = { uid = args.uid, level = item.level } }
end

-- The player picks the new stat. Nothing is rolled.
local function reforge(p: Profile, ctx: Ctx, args: any): Result
	local item = p.gear[args.uid]
	if not item then
		return { ok = false, err = "GEAR_NOT_FOUND" }
	elseif not table.find(GearData.legalSecondaries(item.defId), args.stat) then
		return { ok = false, err = "BAD_STAT" }
	elseif item.secondary == args.stat then
		return { ok = false, err = "SAME_STAT" }
	end
	local costs = Upgrades.reforgeCost()
	local short = Upgrades.shortOf(p, costs)
	if short then
		return { ok = false, err = short }
	end
	Ledger.spend(p, ctx, costs, "gear_reforge")
	item.secondary = args.stat
	Counters.add(p, "UPGRADES_DONE")
	return { ok = true, data = { uid = args.uid, secondary = item.secondary } }
end

-- All of the items or none: one that can't be salvaged stops the whole call.
local function salvage(p: Profile, ctx: Ctx, args: any): Result
	local uids: { string } = args.uids
	if #uids == 0 then
		return { ok = false, err = "BAD_ARGS" }
	end
	local wearers = Gear.wearers(p)
	local ore = 0
	for _, uid in uids do
		local item = p.gear[uid] -- gone already if the list names it twice
		if not item then
			return { ok = false, err = "GEAR_NOT_FOUND" }
		elseif wearers[uid] then
			return { ok = false, err = "GEAR_EQUIPPED" }
		elseif item.favorite then
			return { ok = false, err = "GEAR_FAVORITE" }
		elseif item.level > 0 then
			return { ok = false, err = "GEAR_UPGRADED" }
		end
		ore += Upgrades.salvageOre(item.defId)
		Ledger.removeGear(p, ctx, uid, "salvage")
	end
	Ledger.grant(p, ctx, { resources = { GEAR_ORE = ore } }, "salvage")
	return { ok = true, data = { ore = ore, count = #uids } }
end

local function favorite(p: Profile, _ctx: Ctx, args: any): Result
	local item = p.gear[args.uid]
	if not item then
		return { ok = false, err = "GEAR_NOT_FOUND" }
	end
	item.favorite = args.on
	return { ok = true, data = {} }
end

local actions: { [string]: Types.Action } = {
	equip = { args = { unitId = "string", uid = "string" }, run = equip },
	unequip = { args = { unitId = "string", slot = "string" }, run = unequip },
	equipBest = { args = { unitId = "string" }, run = equipBest },
	upgrade = { args = { uid = "string" }, run = upgrade },
	reforge = { args = { uid = "string", stat = "string" }, run = reforge },
	salvage = { args = { uids = "strings" }, run = salvage },
	favorite = { args = { uid = "string", on = "boolean" }, run = favorite },
}

Gear.actions = actions

return Gear
