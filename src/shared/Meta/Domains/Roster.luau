--!strict
-- Leveling, awakening and using extra copies, and the summon point exchange for a chosen unit.

local Banners = require("../../Data/Banners")
local Counters = require("../Counters")
local Economy = require("../../Data/Economy")
local Ledger = require("../Ledger")
local Table = require("../Table")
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

-- Levels the active team evenly with everything there is to spend (Upgrades.teamPlan).
local function trainTeam(p: Profile, ctx: Ctx, _args: any): Result
	local plan = Upgrades.teamPlan(p)
	if plan.short then
		return { ok = false, err = plan.short }
	end
	Ledger.spend(p, ctx, plan.costs, "level_up")
	for id, level in plan.levels do
		local unit = p.roster[id]
		if level > unit.level then
			unit.level = level
			unit.xp = nil -- the first of its levels used it up
		end
	end
	-- One per level, as in levelUp.
	Counters.add(p, "UNITS_LEVELED", plan.gained)
	Counters.add(p, "UPGRADES_DONE", plan.gained)
	return { ok = true, data = { levels = plan.levels, gained = plan.gained } }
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

-- Spends extra copies from the bag for +1 each: `count` of them (1 without it), or none.
local function useCopy(p: Profile, ctx: Ctx, args: any): Result
	local unitId: string = args.unitId
	local unit, count: number = p.roster[unitId], args.count or 1
	if not unit then
		return { ok = false, err = "UNIT_NOT_OWNED" }
	elseif count < 1 or count > Economy.GRADE_MAX or count ~= math.floor(count) then
		return { ok = false, err = "BAD_ARGS" }
	elseif unit.grade + count > Economy.GRADE_MAX then
		return { ok = false, err = "MAX_PLUS" }
	end
	-- Paid copies first: the free ones can be sold by more players.
	local paid, free = {}, {}
	for _, uid in Table.sortedKeys(p.copies) do
		local copy = p.copies[uid]
		if copy.unitId == unitId then
			table.insert(if copy.paid then paid else free, uid)
		end
	end
	local uids = table.move(free, 1, #free, #paid + 1, paid)
	if #uids < count then
		return { ok = false, err = "NO_COPY" }
	end
	for i = 1, count do
		Ledger.takeItem(p, ctx, uids[i], "unit_plus")
		unit.grade += 1
		table.insert(ctx.log, { name = "unit_graded", fields = { unit = unitId, grade = unit.grade, source = "copy" } })
	end
	-- One per copy, as with levels.
	Counters.add(p, "UPGRADES_DONE", count)
	return { ok = true, data = { unitId = unitId, grade = unit.grade } }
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
	trainTeam = { args = {}, run = trainTeam },
	awaken = { args = { unitId = "string" }, run = awaken },
	useCopy = { args = { unitId = "string", count = "number?" }, run = useCopy },
	exchange = { args = { unitId = "string" }, run = exchange },
}

Roster.actions = actions

return Roster
