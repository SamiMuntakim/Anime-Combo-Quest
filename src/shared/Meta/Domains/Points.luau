--!strict
-- What Summon Points buy besides a missing unit (Roster.exchange): extra copies of a
-- unit, and supplies with a weekly limit. No luck, and no Shards: awakening never comes
-- from summons (PRD D-05).

local Arena = require("./Arena")
local ArenaData = require("../../Data/Arena")
local Calendar = require("../Calendar")
local Economy = require("../../Data/Economy")
local Ledger = require("../Ledger")
local Types = require("../Types")
local Units = require("../../Data/Units")
local Upgrades = require("../Upgrades")

type Profile = Types.Profile
type Ctx = Types.Ctx
type Result = Types.Result

export type Supply = {
	id: string,
	cost: number, -- points
	left: number, -- this week
	week: number, -- how many there are a week
	resources: { [string]: number }?, -- nil for an Arena ticket
	err: string?, -- why it can't be bought now, points aside
}

local Points = {}

local SOURCE = "point_shop"

-- Counted in the week's bucket, so the limits start over with the week.
local function key(id: string): string
	return `POINTS_{id}`
end

local function bought(p: Profile, ctx: Ctx, id: string): number
	local week = p.counters.week
	return if week.key == `w{Calendar.week(ctx.now)}` then week.values[key(id)] or 0 else 0
end

-- What is for sale to this player, in order. Tickets only where there is an Arena.
function Points.supplies(p: Profile, ctx: Ctx): { Supply }
	local out: { Supply } = {}
	for _, item in Economy.POINT_SUPPLIES do
		if item.resources or Arena.isOpen(p, ctx) then
			local left = math.max(0, item.week - bought(p, ctx, item.id))
			table.insert(out, {
				id = item.id,
				cost = item.cost,
				left = left,
				week = item.week,
				resources = item.resources,
				err = if left == 0
					then "OUT_OF_STOCK"
					elseif not item.resources and Arena.ticketsLeft(p, ctx) >= ArenaData.TICKETS then "TICKETS_FULL"
					else nil,
			})
		end
	end
	return out
end

local function buy(p: Profile, ctx: Ctx, args: any): Result
	for _, item in Points.supplies(p, ctx) do
		if item.id == args.itemId then
			if item.err then
				return { ok = false, err = item.err }
			elseif not Ledger.spend(p, ctx, { SUMMON_POINTS = item.cost }, SOURCE) then
				return { ok = false, err = "NOT_ENOUGH_SUMMON_POINTS" }
			end
			local values = p.counters.week.values
			values[key(item.id)] = (values[key(item.id)] or 0) + 1
			if not item.resources then
				p.arena.tickets += 1
			end
			return {
				ok = true,
				data = { granted = Ledger.grant(p, ctx, { resources = item.resources }, SOURCE) },
			}
		end
	end
	return { ok = false, err = "NOT_OFFERED" }
end

function Points.copyCost(unitId: string): number
	return (Economy.COPY_POINTS :: any)[Units.byId[unitId].rarity]
end

-- Only one that can still be used: points never turn into something to sell.
local function copy(p: Profile, ctx: Ctx, args: any): Result
	local unitId: string = args.unitId
	if not p.roster[unitId] then
		return { ok = false, err = "UNIT_NOT_OWNED" }
	elseif not Upgrades.needsCopy(p, unitId) then
		return { ok = false, err = "ENOUGH_COPIES" }
	elseif not Ledger.spend(p, ctx, { SUMMON_POINTS = Points.copyCost(unitId) }, SOURCE) then
		return { ok = false, err = "NOT_ENOUGH_SUMMON_POINTS" }
	end
	Ledger.addUnit(p, ctx, unitId, SOURCE)
	return { ok = true, data = { unitId = unitId } }
end

Points.actions = {
	buy = { args = { itemId = "string" }, run = buy },
	copy = { args = { unitId = "string" }, run = copy },
} :: { [string]: Types.Action }

return Points
