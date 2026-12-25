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

-- What equipBest thinks a unique item's effect is worth: about as much as it really is,
-- which the power number doesn't show.
local ITEM_WORTH = 1.015

-- Unique items that somebody else on the active team wears: a second one does nothing.
local function taken(p: Profile, unitId: string): { [string]: boolean }
	local out: { [string]: boolean } = {}
	local slots = p.teams.presets[p.teams.active].slots
	for _, id in if table.find(slots, unitId) then slots else {} do
		local unit = p.roster[id]
		for _, uid in if unit and id ~= unitId then { unit.weapon or "", unit.charm or "" } else {} do
			local item = p.gear[uid] and GearData.byId[p.gear[uid].defId].item
			if item then
				out[item] = true
			end
		end
	end
	return out
end

-- The best free item for a slot, next to what the unit wears in the other one.
local function best(p: Profile, unitId: string, slot: string, wearers: { [string]: string }): string?
	local current = worn(p.roster[unitId], slot)
	local useless = taken(p, unitId)
	local pick: string?, most = nil, 0
	for _, uid in Table.sortedKeys(p.gear) do
		local def = GearData.byId[p.gear[uid].defId]
		if def.slot == slot and (wearers[uid] == nil or wearers[uid] == unitId) then
			local worth = Snapshot.unitPower(p, unitId, if slot == "WEAPON" then { weapon = uid } else { charm = uid })
			if def.item and not useless[def.item] then
				worth *= ITEM_WORTH
			end
			-- What it wears already wins a draw.
			if worth > most or (worth == most and uid == current) then
				pick, most = uid, worth
			end
		end
	end
	return pick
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
	local before = { weapon = unit.weapon, charm = unit.charm }
	unit.weapon = best(p, unitId, "WEAPON", wearers)
	unit.charm = best(p, unitId, "CHARM", wearers)
	return {
		ok = true,
		data = {
			weapon = unit.weapon,
			charm = unit.charm,
			changed = unit.weapon ~= before.weapon or unit.charm ~= before.charm,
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
