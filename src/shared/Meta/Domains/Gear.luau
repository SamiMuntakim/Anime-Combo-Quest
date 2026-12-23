--!strict
-- Equip, upgrade, salvage, favorite.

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

-- What equipBest thinks a set is worth: about as much as its bonus really is, which the
-- power number doesn't show.
local SET_WORTH = 1.015

-- The strongest free item for each slot, and the strongest of each set.
local function candidates(p: Profile, unitId: string, slot: string, wearers: { [string]: string }): { string }
	local best: { [string]: { uid: string, power: number } } = {}
	local current = worn(p.roster[unitId], slot)
	for _, uid in Table.sortedKeys(p.gear) do
		local def = GearData.byId[p.gear[uid].defId]
		if def.slot == slot and (wearers[uid] == nil or wearers[uid] == unitId) then
			local power = Snapshot.unitPower(p, unitId, if slot == "WEAPON" then { weapon = uid } else { charm = uid })
			for _, key in { "", def.set or "" } do
				-- What it wears already wins a draw.
				local known = best[key]
				if not known or power > known.power or (power == known.power and uid == current) then
					best[key] = { uid = uid, power = power }
				end
			end
		end
	end
	local out: { string } = {}
	for _, key in Table.sortedKeys(best) do
		if not table.find(out, best[key].uid) then
			table.insert(out, best[key].uid)
		end
	end
	return out
end

-- The items that would make the unit the strongest, without taking anything another unit
-- is wearing.
local function equipBest(p: Profile, _ctx: Ctx, args: any): Result
	local unitId: string = args.unitId
	local unit = p.roster[unitId]
	if not unit then
		return { ok = false, err = "UNIT_NOT_OWNED" }
	end
	local wearers = Gear.wearers(p)
	local before = { unit.weapon, unit.charm }
	local weapons: { string } = candidates(p, unitId, "WEAPON", wearers)
	local charms: { string } = candidates(p, unitId, "CHARM", wearers)
	local most = -1
	for _, weapon: string in if #weapons > 0 then weapons else { "" } do
		for _, charm: string in if #charms > 0 then charms else { "" } do
			local worth = Snapshot.unitPower(p, unitId, { weapon = weapon, charm = charm })
			if weapon ~= "" and charm ~= "" and GearData.setOf(p.gear[weapon].defId, p.gear[charm].defId) then
				worth *= SET_WORTH
			end
			local same = weapon == (before[1] or "") and charm == (before[2] or "")
			if worth > most or (worth == most and same) then
				most = worth
				unit.weapon = if weapon ~= "" then weapon else nil
				unit.charm = if charm ~= "" then charm else nil
			end
		end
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
	local costs = Upgrades.gearCost(item.defId, item.level)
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
	salvage = { args = { uids = "strings" }, run = salvage },
	favorite = { args = { uid = "string", on = "boolean" }, run = favorite },
}

Gear.actions = actions

return Gear
