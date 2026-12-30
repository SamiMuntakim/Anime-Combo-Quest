--!strict
-- Leveling and awakening, and the summon point exchange for a chosen unit.

local Banners = require("../../Data/Banners")
local Counters = require("../Counters")
local Ledger = require("../Ledger")
local Types = require("../Types")
local Units = require("../../Data/Units")
local Upgrades = require("../Upgrades")

type Profile = Types.Profile
type Ctx = Types.Ctx
type Result = Types.Result

local Roster = {}

local function levelUp(p: Profile, ctx: Ctx, args: any): Result
	local unit = p.roster[args.unitId]
	local levels: number, cap = args.levels, Upgrades.levelCap(p)
	if not unit then
		return { ok = false, err = "UNIT_NOT_OWNED" }
	elseif levels < 1 or levels > cap or levels ~= math.floor(levels) then
		return { ok = false, err = "BAD_ARGS" }
	elseif unit.level + levels > cap then
		return { ok = false, err = "MAX_LEVEL" }
	end
	local costs = Upgrades.levelCost(unit.level, levels, unit.xp)
	local short = Upgrades.shortOf(p, costs)
	if short then
		return { ok = false, err = short }
	end
	Ledger.spend(p, ctx, costs, "level_up")
	unit.level += levels
	unit.xp = nil -- the first of these levels used it up
	-- One per level, so +5 counts the same as +1 five times.
	Counters.add(p, "UNITS_LEVELED", levels)
	Counters.add(p, "UPGRADES_DONE", levels)
	return { ok = true, data = { unitId = args.unitId, level = unit.level } }
end

local function awaken(p: Profile, ctx: Ctx, args: any): Result
	local unit = p.roster[args.unitId]
	if not unit then
		return { ok = false, err = "UNIT_NOT_OWNED" }
	end
	local costs = Upgrades.awakenCost(unit.awakening)
	if not costs then
		return { ok = false, err = "MAX_AWAKENING" }
	elseif Upgrades.awakenLevel(unit) then
		return { ok = false, err = "AWAKEN_LEVEL" }
	end
	local short = Upgrades.shortOf(p, costs)
	if short then
		return { ok = false, err = short }
	end
	Ledger.spend(p, ctx, costs, "awaken")
	unit.awakening += 1
	Counters.add(p, "UNITS_AWAKENED")
	Counters.add(p, "UPGRADES_DONE")
	return { ok = true, data = { unitId = args.unitId, awakening = unit.awakening } }
end

local function exchange(p: Profile, ctx: Ctx, args: any): Result
	local unitId: string = args.unitId
	if not Units.byId[unitId] or not Banners.obtainable(unitId, ctx.previewUnits) then
		return { ok = false, err = "UNKNOWN_UNIT" }
	elseif p.roster[unitId] then
		return { ok = false, err = "ALREADY_OWNED" }
	end
	local costs = Upgrades.exchangeCost(unitId)
	local short = Upgrades.shortOf(p, costs)
	if short then
		return { ok = false, err = short }
	end
	Ledger.spend(p, ctx, costs, "point_exchange")
	Ledger.addUnit(p, ctx, unitId, "point_exchange")
	return { ok = true, data = { unitId = unitId } }
end

local actions: { [string]: Types.Action } = {
	levelUp = { args = { unitId = "string", levels = "number" }, run = levelUp },
	awaken = { args = { unitId = "string" }, run = awaken },
	exchange = { args = { unitId = "string" }, run = exchange },
}

Roster.actions = actions

return Roster
