--!strict
-- A unit's crest: which one, for free and at any time, and its level, for Ore.

local Counters = require("../Counters")
local CrestData = require("../../Data/Crests")
local Ftue = require("./Ftue")
local Ledger = require("../Ledger")
local Types = require("../Types")
local Upgrades = require("../Upgrades")

type Profile = Types.Profile
type Ctx = Types.Ctx
type Result = Types.Result

local Crests = {}

local function choose(p: Profile, _ctx: Ctx, args: any): Result
	local unit = p.roster[args.unitId]
	if not unit then
		return { ok = false, err = "UNIT_NOT_OWNED" }
	elseif not Ftue.unlocked(p, "CRESTS") then
		return { ok = false, err = "NOT_REACHED" }
	elseif not CrestData.byId[args.crestId] then
		return { ok = false, err = "BAD_VALUE" }
	end
	unit.crest = args.crestId
	return { ok = true, data = { unitId = args.unitId, crest = unit.crest } }
end

local function raise(p: Profile, ctx: Ctx, args: any): Result
	local unit = p.roster[args.unitId]
	if not unit then
		return { ok = false, err = "UNIT_NOT_OWNED" }
	elseif not Ftue.unlocked(p, "CRESTS") then
		return { ok = false, err = "NOT_REACHED" }
	elseif not unit.crest then
		return { ok = false, err = "NO_CREST" }
	end
	local costs = Upgrades.crestCost(unit.crestLevel)
	if not costs then
		return { ok = false, err = "MAX_LEVEL" }
	end
	local short = Upgrades.shortOf(p, costs)
	if short then
		return { ok = false, err = short }
	end
	Ledger.spend(p, ctx, costs, "crest")
	local level = (unit.crestLevel or 0) + 1
	unit.crestLevel = level
	Counters.add(p, "UPGRADES_DONE")
	return { ok = true, data = { unitId = args.unitId, level = level } }
end

Crests.actions = {
	choose = { args = { unitId = "string", crestId = "string" }, run = choose },
	raise = { args = { unitId = "string" }, run = raise },
} :: { [string]: Types.Action }

return Crests
