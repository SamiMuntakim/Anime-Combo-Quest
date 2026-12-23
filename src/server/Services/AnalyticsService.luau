--!strict
-- Sends the economy log, the first-session funnel and custom events to Roblox
-- analytics. Calls wait in a queue: nothing here yields or throws, and the
-- server stays inside its part of Roblox's budget: 20 calls a minute per player,
-- plus 120 for the whole game, which nobody counts on.

local Players = game:GetService("Players")
local RobloxAnalytics = game:GetService("AnalyticsService")

local AnalyticsPlan = require("../Lib/AnalyticsPlan")
local RateLimiter = require("../Lib/RateLimiter")

type Queued = { player: Player, call: AnalyticsPlan.Call }

local MAX_QUEUE = 1000 -- drops new calls past this instead of growing forever
local LONG_SESSION_SECONDS = 600
local FIELD_KEYS = {
	Enum.AnalyticsCustomFieldKeys.CustomField01.Name,
	Enum.AnalyticsCustomFieldKeys.CustomField02.Name,
	Enum.AnalyticsCustomFieldKeys.CustomField03.Name,
}

local AnalyticsService = {}

local queue: { Queued } = {}
local budget = RateLimiter.new()
local progress: { [Player]: AnalyticsPlan.Progress } = {}
local draining = false
local warned = false

local function customFields(fields: { string }): { [string]: string }?
	if #fields == 0 then
		return nil
	end
	local out = {}
	for i, value in fields do
		out[FIELD_KEYS[i]] = value
	end
	return out
end

local function send(item: Queued)
	local player, call = item.player, item.call
	if call.kind == "economy" then
		RobloxAnalytics:LogEconomyEvent(
			player,
			if call.gain then Enum.AnalyticsEconomyFlowType.Source else Enum.AnalyticsEconomyFlowType.Sink,
			call.resource,
			call.amount,
			call.balance,
			call.transaction,
			call.source,
			customFields(call.fields) :: any
		)
	elseif call.kind == "funnel" then
		RobloxAnalytics:LogOnboardingFunnelStepEvent(player, call.step, call.name)
	else
		RobloxAnalytics:LogCustomEvent(player, call.name, call.value, customFields(call.fields) :: any)
	end
end

local function sendNext()
	local ok, message = pcall(send, table.remove(queue, 1) :: Queued)
	if not ok and not warned then
		warned = true -- once is enough to notice; it would fail the same way every time
		warn(`[AnalyticsService] a call failed: {message}`)
	end
end

local function drain()
	if draining then
		return
	end
	draining = true
	while #queue > 0 do
		local rate = 20 * math.max(1, #Players:GetPlayers()) / 60
		if RateLimiter.take(budget, "calls", { rate = rate, burst = 60 }, os.clock()) then
			sendNext()
		else
			task.wait(1)
		end
	end
	draining = false
end

local function push(player: Player, calls: { AnalyticsPlan.Call })
	for _, call in calls do
		if #queue < MAX_QUEUE then
			table.insert(queue, { player = player, call = call })
		end
	end
	if #queue > 0 then
		task.defer(drain)
	end
end

-- A change made through SessionService.
function AnalyticsService.record(player: Player, change: AnalyticsPlan.Change)
	for _, entry in change.log do
		if entry.name == "action_error" then
			warn(`[Meta] {entry.fields.action} failed: {entry.fields.message}`)
		end
	end
	local ok, message = pcall(function()
		push(player, AnalyticsPlan.fromLog(change.log))
		local reached = progress[player]
		if reached and change.ok then
			push(player, AnalyticsPlan.advance(reached, change.profile, change))
		end
	end)
	if not ok then
		warn(`[AnalyticsService] {change.action}: {message}`)
	end
end

-- Any other event. At most three fields reach Roblox; a number in
-- `fields.value` becomes the event's value.
function AnalyticsService.event(player: Player, name: string, fields: { [string]: any }?)
	push(player, { AnalyticsPlan.custom(name, fields or {}) })
end

function AnalyticsService.joined(player: Player, profile: any)
	progress[player] = AnalyticsPlan.progress(profile)
	task.delay(LONG_SESSION_SECONDS, function()
		if progress[player] then
			AnalyticsService.event(player, "session_10m_reached")
		end
	end)
end

-- The client is up and has its profile.
function AnalyticsService.ready(player: Player)
	local reached = progress[player]
	if reached then
		push(player, AnalyticsPlan.ready(reached))
	end
end

function AnalyticsService.left(player: Player)
	progress[player] = nil
end

-- Sends whatever is left when the server closes.
function AnalyticsService.flush()
	while #queue > 0 do
		sendNext()
	end
end

return AnalyticsService
