--!strict
-- Which screens have something waiting to be collected: the red dots.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Store = require("./Store")

local CheckIn = require(ReplicatedStorage.Shared.Meta.Domains.CheckIn)
local Economy = require(ReplicatedStorage.Shared.Data.Economy)
local Events = require(ReplicatedStorage.Shared.Meta.Domains.Events)
local Quests = require(ReplicatedStorage.Shared.Meta.Domains.Quests)
local Season = require(ReplicatedStorage.Shared.Meta.Domains.Season)
local Upgrades = require(ReplicatedStorage.Shared.Meta.Upgrades)

local Ready = {}

local function any(tasks: { any }): boolean
	for _, view in tasks do
		if view.ready then
			return true
		end
	end
	return false
end

local CHECKS: { [string]: (p: any, ctx: any) -> boolean } = {
	Quests = function(p, ctx)
		local view = Quests.view(p, ctx)
		return any(view.daily.tasks)
			or any(view.weekly.tasks)
			or any(view.achievements)
			or view.daily.track.ready
			or view.weekly.track.ready
	end,
	CheckIn = function(p, ctx)
		local view = CheckIn.view(p, ctx)
		return view.canClaim or #view.pending > 0
	end,
	Event = function(p, ctx)
		local view = Events.view(p, ctx)
		return view ~= nil and any(view.quests)
	end,
	Season = function(p, ctx)
		local view = Season.view(p, ctx)
		if view then
			for _, tier in view.tiers do
				if tier.free.ready or tier.paid.ready then
					return true
				end
			end
		end
		return false
	end,
	Inbox = function(p)
		for _, item in p.commerce.inbox do
			if item.reward then
				return true
			end
		end
		return false
	end,
	Summon = function(p)
		return p.wallet.FREE_GEMS >= Economy.PULL_COST * 10
	end,
	Units = function(p)
		for unitId in p.roster do
			local cost = Upgrades.awakenCost(p.roster[unitId].awakening)
			if cost and Upgrades.shortOf(p, cost) == nil then
				return true
			end
		end
		return false
	end,
}

-- True if this screen should wear a red dot.
function Ready.check(screenId: string): boolean
	local check = CHECKS[screenId]
	return check ~= nil and Store.ready and check(Store.profile, Store.ctx())
end

return Ready
