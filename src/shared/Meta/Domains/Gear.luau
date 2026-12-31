--!strict
-- Equip, upgrade, salvage, favorite.

local Counters = require("../Counters")
local Economy = require("../../Data/Economy")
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

-- The active team's units, in turn order.
local function teamOf(p: Profile): { string }
	local out = {}
	for _, id in p.teams.presets[p.teams.active].slots do
		if p.roster[id] then
			table.insert(out, id)
		end
	end
	return out
end

-- How strong these units are together; each unique item counts once.
local function teamWorth(p: Profile, team: { string }): number
	local total = 0
	local seen: { [string]: boolean } = {}
	for _, id in team do
		local worth = Snapshot.unitPower(p, id)
		for _, slot in { "WEAPON", "CHARM" } do
			local uid = worn(p.roster[id], slot)
			local item = if uid then GearData.byId[p.gear[uid].defId].item else nil
			if item and not seen[item] then
				seen[item] = true
				worth *= ITEM_WORTH
			end
		end
		total += worth
	end
	return total
end

-- Lays the free gear and the team's own on one pile, and hands out what helps most first.
local function dealOut(p: Profile, team: { string }, wearers: { [string]: string })
	for _, id in team do
		wear(p.roster[id], "WEAPON", nil)
		wear(p.roster[id], "CHARM", nil)
	end
	type Offer = { unitId: string, slot: string, uid: string, gain: number, extra: number, item: string? }
	local offers: { Offer } = {}
	local uids = Table.sortedKeys(p.gear)
	for _, id in team do
		local bare = Snapshot.unitPower(p, id)
		local known: { [string]: number } = {} -- the bag is full of equal pieces
		for _, uid in uids do
			local piece = p.gear[uid]
			local def = GearData.byId[piece.defId]
			if wearers[uid] == nil or table.find(team, wearers[uid]) then
				local key = `{piece.defId}:{piece.level}:{piece.secondary}`
				local power = known[key]
					or Snapshot.unitPower(p, id, if def.slot == "WEAPON" then { weapon = uid } else { charm = uid })
				known[key] = power
				table.insert(offers, {
					unitId = id,
					slot = def.slot,
					uid = uid,
					gain = power - bare,
					extra = if def.item then power * (ITEM_WORTH - 1) else 0,
					item = def.item,
				})
			end
		end
	end
	local gone: { [string]: boolean } = {} -- pieces, and unique items the team has
	while true do
		local pick: Offer?, most = nil, 0
		for _, offer in offers do
			if not gone[offer.uid] and not worn(p.roster[offer.unitId], offer.slot) then
				local worth = offer.gain + (if offer.item and gone[offer.item] then 0 else offer.extra)
				if worth > most then
					pick, most = offer, worth
				end
			end
		end
		if not pick then
			return
		end
		wear(p.roster[pick.unitId], pick.slot, pick.uid)
		gone[pick.uid] = true
		if pick.item then
			gone[pick.item] = true
		end
	end
end

-- The same for the whole active team. Its units may swap among themselves; gear that anyone
-- else wears stays where it is. Never leaves the team weaker than it was.
local function equipTeam(p: Profile, _ctx: Ctx, _args: any): Result
	local team = teamOf(p)
	if #team == 0 then
		return { ok = false, err = "EMPTY_TEAM" }
	end
	local before: { [string]: { weapon: string?, charm: string? } } = {}
	for _, id in team do
		before[id] = { weapon = p.roster[id].weapon, charm = p.roster[id].charm }
	end
	local wearers = Gear.wearers(p)
	local old = teamWorth(p, team)
	dealOut(p, team, wearers)
	if teamWorth(p, team) <= old then
		for _, id in team do
			p.roster[id].weapon, p.roster[id].charm = before[id].weapon, before[id].charm
		end
		-- Handing out anew didn't help; a free piece for one of them still may.
		for _, id in team do
			equipBest(p, _ctx, { unitId = id })
		end
	end
	local changed = false
	for _, id in team do
		local unit = p.roster[id]
		changed = changed or unit.weapon ~= before[id].weapon or unit.charm ~= before[id].charm
	end
	return { ok = true, data = { changed = changed } }
end

-- The player saw their weapons, their charms, or all of it: nothing there is NEW any more.
local function look(p: Profile, ctx: Ctx, args: any): Result
	if args.slot and args.slot ~= "WEAPON" and args.slot ~= "CHARM" then
		return { ok = false, err = "BAD_ARGS" }
	end
	for _, slot in { "WEAPON", "CHARM" } do
		if not args.slot or args.slot == slot then
			p.gearSeen[slot] = ctx.now
		end
	end
	return { ok = true, data = {} }
end

local function upgrade(p: Profile, ctx: Ctx, args: any): Result
	local item = p.gear[args.uid]
	if not item then
		return { ok = false, err = "GEAR_NOT_FOUND" }
	end
	local levels: number = args.levels or 1
	if levels < 1 or levels > Economy.GEAR_MAX_LEVEL or levels ~= math.floor(levels) then
		return { ok = false, err = "BAD_ARGS" }
	end
	local costs = Upgrades.gearCost(item.defId, item.level, levels)
	if not costs then
		return { ok = false, err = "MAX_LEVEL" }
	end
	local short = Upgrades.shortOf(p, costs)
	if short then
		return { ok = false, err = short }
	end
	Ledger.spend(p, ctx, costs, "gear_upgrade")
	item.level += levels
	-- One per level, so +5 counts the same as +1 five times.
	Counters.add(p, "GEAR_UPGRADED", levels)
	Counters.add(p, "UPGRADES_DONE", levels)
	return { ok = true, data = { uid = args.uid, level = item.level } }
end

-- All of the items or none: one that can't be salvaged stops the whole call. An upgraded
-- piece only goes on its own, so it can't slip along with many others.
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
		elseif item.level > 0 and #uids > 1 then
			return { ok = false, err = "GEAR_UPGRADED" }
		end
		ore += Upgrades.salvageOre(item.defId, item.level)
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
	equipTeam = { args = {}, run = equipTeam },
	look = { args = { slot = "string?" }, run = look },
	upgrade = { args = { uid = "string", levels = "number?" }, run = upgrade },
	salvage = { args = { uids = "strings" }, run = salvage },
	favorite = { args = { uid = "string", on = "boolean" }, run = favorite },
}

Gear.actions = actions

return Gear
