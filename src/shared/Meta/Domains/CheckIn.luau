--!strict
-- Cumulative daily check-in. Missed days never reset anything: `days` only
-- counts the days a player came.

local Calendar = require("../Calendar")
local Counters = require("../Counters")
local Data = require("../../Data/CheckIn")
local Economy = require("../../Data/Economy")
local Ledger = require("../Ledger")
local Tasks = require("../Tasks")
local Types = require("../Types")
local Units = require("../../Data/Units")

type Profile = Types.Profile
type Ctx = Types.Ctx
type Reward = Types.Reward

local NEWCOMER_DAYS = #Data.NEWCOMER

-- A unit choice that was reached and not made yet.
export type Pending = { milestone: string, rarity: Types.Rarity, options: { string }, shards: number }

export type DayView = {
	day: number, -- counted from the player's first check-in
	reward: Reward, -- everything that day pays, gems included
	choice: Data.Choice?,
	claimed: boolean,
	next: boolean, -- the day the next check-in gives
}

export type View = {
	canClaim: boolean,
	nextAt: number, -- when the next check-in opens; ctx.now if it is open
	days: number, -- check-ins so far
	newcomer: boolean, -- still in the first 7 days
	calendar: { DayView }, -- the current 7 newcomer or 28 veteran days
	pending: { Pending },
}

local CheckIn = {}

local function canClaim(p: Profile, ctx: Ctx): boolean
	return Calendar.day(ctx.now) > p.checkIn.lastDay
end

local function ownsAll(p: Profile, ids: { string }): boolean
	for _, id in ids do
		if not p.cosmetics[id] then
			return false
		end
	end
	return true
end

-- What a check-in day pays on top of the daily gems.
local function milestone(p: Profile, day: number): (Reward?, Data.Choice?)
	if day <= NEWCOMER_DAYS then
		local def = Data.NEWCOMER[day]
		return def.reward, def.choice
	end
	local cycleDay = (day - NEWCOMER_DAYS - 1) % Data.CYCLE_DAYS + 1
	for _, def in Data.VETERAN do
		if def.day == cycleDay then
			local owned = ownsAll(p, def.reward.cosmetics or {})
			return if owned then def.again else def.reward, nil
		end
	end
	return nil, nil
end

local function dayReward(p: Profile, day: number): (Reward, Data.Choice?)
	local extra, choice = milestone(p, day)
	return Tasks.merge({ { resources = { FREE_GEMS = Economy.CHECK_IN_GEMS } }, extra or {} }), choice
end

-- Units the player may pick: that rarity, not owned yet, in roster order.
function CheckIn.options(p: Profile, ctx: Ctx, rarity: string): { string }
	local out = {}
	for _, id in Units.order do
		local def = Units.byId[id]
		if def.rarity == rarity and not p.roster[id] and (ctx.previewUnits or not def.isFixture) then
			table.insert(out, id)
		end
	end
	return out
end

local function choiceDay(milestoneId: string): (Data.Choice?, number)
	for _, def in Data.NEWCOMER do
		if def.choice and def.choice.id == milestoneId then
			return def.choice, def.day
		end
	end
	return nil, 0
end

function CheckIn.view(p: Profile, ctx: Ctx): View
	local days = p.checkIn.days
	local open = canClaim(p, ctx)
	-- The calendar turns its page once the last day on it has passed.
	local shown = if open then days + 1 else math.max(days, 1)
	local newcomer = shown <= NEWCOMER_DAYS
	local first, count = 1, NEWCOMER_DAYS
	if not newcomer then
		count = Data.CYCLE_DAYS
		first = shown - (shown - NEWCOMER_DAYS - 1) % count
	end
	local calendar = {}
	for day = first, first + count - 1 do
		local reward, choice = dayReward(p, day)
		table.insert(calendar, {
			day = day,
			reward = reward,
			choice = choice,
			claimed = day <= days,
			next = day == days + 1,
		})
	end
	local pending = {}
	for _, def in Data.NEWCOMER do
		local choice = def.choice
		if choice and def.day <= days and not p.checkIn.claimed[choice.id] then
			table.insert(pending, {
				milestone = choice.id,
				rarity = choice.rarity,
				options = CheckIn.options(p, ctx, choice.rarity),
				shards = choice.shards,
			})
		end
	end
	return {
		canClaim = open,
		nextAt = if open then ctx.now else Calendar.nextDay(ctx.now),
		days = days,
		newcomer = newcomer,
		calendar = calendar,
		pending = pending,
	}
end

CheckIn.actions = {
	claim = {
		args = {},
		run = function(p: Profile, ctx: Ctx): Types.Result
			if not canClaim(p, ctx) then
				return { ok = false, err = "ALREADY_CLAIMED" }
			end
			local day = p.checkIn.days + 1
			local reward, choice = dayReward(p, day)
			p.checkIn.days = day
			p.checkIn.lastDay = Calendar.day(ctx.now)
			Counters.add(p, "DAYS_PLAYED")
			if choice and #CheckIn.options(p, ctx, choice.rarity) == 0 then
				-- Nothing left to choose: the shards come right away.
				reward = Tasks.merge({ reward, { resources = { AWAKEN_MAT = choice.shards } } })
				p.checkIn.claimed[choice.id] = true
				choice = nil
			end
			table.insert(ctx.log, { name = "check_in", fields = { day = day } })
			return {
				ok = true,
				data = {
					day = day,
					granted = Ledger.grant(p, ctx, reward, "check_in"),
					choose = if choice then choice.id else nil, -- open the picker for this
				},
			}
		end,
	},
	-- `unitId` may be left out only when there is nothing left to choose.
	choose = {
		args = { milestone = "string", unitId = "string?" },
		run = function(p: Profile, ctx: Ctx, args: any): Types.Result
			local choice, day = choiceDay(args.milestone)
			if not choice then
				return { ok = false, err = "UNKNOWN_MILESTONE" }
			elseif p.checkIn.days < day then
				return { ok = false, err = "NOT_REACHED" }
			elseif p.checkIn.claimed[choice.id] then
				return { ok = false, err = "ALREADY_CLAIMED" }
			end
			local offered = CheckIn.options(p, ctx, choice.rarity)
			local reward: Reward = { resources = { AWAKEN_MAT = choice.shards } }
			if #offered > 0 then
				if not table.find(offered, args.unitId) then
					return { ok = false, err = "NOT_OFFERED" }
				end
				local unit: Reward = { units = { args.unitId } }
				reward = unit
			end
			p.checkIn.claimed[choice.id] = true
			return { ok = true, data = { granted = Ledger.grant(p, ctx, reward, "check_in") } }
		end,
	},
} :: { [string]: Types.Action }

return CheckIn
