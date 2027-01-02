--!strict
-- Decides which Roblox analytics calls a change is worth. Pure: AnalyticsService
-- makes the calls.
--
-- Roblox keeps 3 custom fields per event and counts every call against a server
-- budget, so equal entries from one action become one call.

export type Call =
	{
		kind: "economy",
		gain: boolean,
		resource: string,
		amount: number,
		balance: number,
		transaction: string, -- the source without its details, e.g. "store"
		source: string,
		fields: { string },
	}
	| { kind: "funnel", step: number, name: string }
	| { kind: "custom", name: string, value: number, fields: { string } }

export type Change = {
	action: string,
	args: any,
	ok: boolean,
	profile: any, -- Meta Types.Profile, after the change
	log: { { name: string, fields: { [string]: any } } },
}

-- What a player had already reached, so nothing is reported twice.
export type Progress = { step: number, milestones: { [string]: boolean } }

local AnalyticsPlan = {}

local MAX_FIELDS = 3

-- Which fields to keep when an event has more than three. Events not listed
-- keep their first three by name.
local FIELDS: { [string]: { string } } = {
	summon_pull = { "banner", "rarity", "guaranteed" },
	action_error = { "action" }, -- the message goes to the server log instead
	shop_prompt = { "sku", "placement" },
	purchase_granted = { "sku", "placement" },
	purchase_refunded = { "sku", "placement" },
	gift_sent = { "sku", "placement" },
	battle_settled = { "stage", "won", "rounds" },
	arena_result = { "tier", "won", "rival" },
	raid_start = { "boss", "difficulty", "party" },
	raid_result = { "difficulty", "won", "party" },
	guild_result = { "boss" }, -- value: the damage
	hero_story_result = { "hero", "episode", "won" },
	margin_start = { "heat" },
	margin_fight = { "foes", "won", "heat" },
	margin_run = { "boss", "won", "heat" },
	trial_result = { "trial", "solved", "first" },
	auction_listed = { "kind", "item", "paid" }, -- value: the price, as in the four below
	auction_paid = { "kind", "item", "paid" },
	auction_returned = { "kind", "item", "paid" },
	auction_bought = { "kind", "item", "paid" },
	auction_missed = { "kind", "item", "paid" },
}

-- Different nearly every time, so useless as a breakdown. `value` is sent apart.
local SKIP = { uid = true, purchaseId = true, userId = true, at = true, message = true, value = true }

-- Never empty: Roblox needs text.
local function text(value: any): string
	local out = tostring(value)
	return if out == "" then "none" else out
end

function AnalyticsPlan.fields(name: string, fields: { [string]: any }): { string }
	local keys = FIELDS[name]
	if not keys then
		keys = {}
		for key in fields do
			if not SKIP[key] then
				table.insert(keys, key)
			end
		end
		table.sort(keys)
	end
	local out = {}
	for i = 1, math.min(#keys, MAX_FIELDS) do
		out[i] = `{keys[i]}: {text(fields[keys[i]])}`
	end
	return out
end

function AnalyticsPlan.custom(name: string, fields: { [string]: any }): Call
	return {
		kind = "custom",
		name = name,
		value = if type(fields.value) == "number" then fields.value else 1,
		fields = AnalyticsPlan.fields(name, fields),
	}
end

local function economy(gain: boolean, fields: { [string]: any }): Call
	local source = text(fields.source)
	return {
		kind = "economy",
		gain = gain,
		resource = fields.resource,
		amount = fields.amount,
		balance = fields.balance,
		transaction = string.match(source, "^[^:]+") or source,
		source = source,
		fields = if fields.boost > 0 then { "boosted" } else {},
	}
end

function AnalyticsPlan.fromLog(log: { { name: string, fields: { [string]: any } } }): { Call }
	local calls: { Call } = {}
	local byKey: { [string]: any } = {}
	for _, entry in log do
		local gain = entry.name == "economy_grant"
		local call: any = if gain or entry.name == "economy_spend"
			then economy(gain, entry.fields)
			else AnalyticsPlan.custom(entry.name, entry.fields)
		local key = table.concat({
			entry.name,
			text(call.resource),
			text(call.source),
			table.concat(call.fields, "|"),
		}, "/")
		local same = byKey[key]
		if not same then
			byKey[key] = call
			table.insert(calls, call)
		elseif call.kind == "economy" then
			same.amount += call.amount
			same.balance = call.balance
		else
			same.value += call.value
		end
	end
	return calls
end

local function cleared(profile: any, stageId: string): boolean
	return (profile.story.stars[stageId] or 0) > 0
end

local function did(profile: any, counter: string): boolean
	return (profile.counters.life.values[counter] or 0) > 0
end

local function isPrologue(change: Change?, action: string): boolean
	return change ~= nil and change.ok and change.action == action and change.args.stageId == "prologue"
end

-- The first-session funnel from analytics-and-growth.md §2.1, in order. Mostly
-- read from the save, so it can't drift from what really happened.
local STEPS: { { name: string, reached: (profile: any, change: Change?) -> boolean } } = {
	{
		name = "player_ready", -- reported by hello
		reached = function()
			return false
		end,
	},
	{
		name = "prologue_started",
		reached = function(_, change)
			return isPrologue(change, "Stages.begin")
		end,
	},
	{
		name = "first_chain_seen",
		reached = function(_, change)
			return isPrologue(change, "Stages.settle") and (change :: any).args.chases > 0
		end,
	},
	{
		name = "prologue_won",
		reached = function(_, change)
			return isPrologue(change, "Stages.settle") and (change :: any).args.won
		end,
	},
	{
		name = "starter_team_claimed",
		reached = function(profile)
			return next(profile.roster) ~= nil
		end,
	},
	{
		name = "first_summon_completed",
		reached = function(profile)
			return did(profile, "SUMMONS_PERFORMED")
		end,
	},
	{
		name = "stage_1_cleared",
		reached = function(profile)
			return cleared(profile, "s1-01")
		end,
	},
	{
		name = "first_upgrade_completed",
		reached = function(profile)
			return did(profile, "UPGRADES_DONE")
		end,
	},
	{
		name = "first_team_change",
		reached = function(_, change)
			return change ~= nil and change.ok and change.action == "Teams.setPreset"
		end,
	},
	{
		name = "stage_5_cleared",
		reached = function(profile)
			return cleared(profile, "s1-05")
		end,
	},
	{
		name = "chapter_1_cleared",
		reached = function(profile)
			return cleared(profile, "s1-10")
		end,
	},
}

local function funnel(step: number): Call
	return { kind = "funnel", step = step, name = STEPS[step].name }
end

-- Can happen in any order, so they are not funnel steps.
local MILESTONES: { [string]: (profile: any) -> boolean } = {
	first_team_test = function(profile)
		return did(profile, "TEAM_TESTED")
	end,
	first_20_hit_chain = function(profile)
		return (profile.counters.life.values.MAX_COMBO_REACHED or 0) >= 20
	end,
}

-- New funnel steps and milestones. Roblox fills in skipped steps by itself, so
-- only steps past the furthest one matter.
function AnalyticsPlan.advance(progress: Progress, profile: any, change: Change?): { Call }
	local calls: { Call } = {}
	for step = progress.step + 1, #STEPS do
		if STEPS[step].reached(profile, change) then
			progress.step = step
			table.insert(calls, funnel(step))
		end
	end
	for name, reached in MILESTONES do
		if not progress.milestones[name] and reached(profile) then
			progress.milestones[name] = true
			table.insert(calls, AnalyticsPlan.custom(name, {}))
		end
	end
	return calls
end

-- Where a loaded save already is.
function AnalyticsPlan.progress(profile: any): Progress
	local progress: Progress = { step = 0, milestones = {} }
	AnalyticsPlan.advance(progress, profile, nil)
	return progress
end

-- The client is up and the save is loaded.
function AnalyticsPlan.ready(progress: Progress): { Call }
	if progress.step > 0 then
		return {}
	end
	progress.step = 1
	return { funnel(1) }
end

return table.freeze(AnalyticsPlan)
