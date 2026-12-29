--!strict
-- Which screens have something waiting to be collected: the red dots.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Screens = require("../Screens")
local Store = require("./Store")

local Auction = require(ReplicatedStorage.Shared.Meta.Domains.Auction)
local Banners = require(ReplicatedStorage.Shared.Data.Banners)
local CheckIn = require(ReplicatedStorage.Shared.Meta.Domains.CheckIn)
local Codex = require(ReplicatedStorage.Shared.Meta.Domains.Codex)
local Events = require(ReplicatedStorage.Shared.Meta.Domains.Events)
local Ftue = require(ReplicatedStorage.Shared.Meta.Domains.Ftue)
local Pets = require(ReplicatedStorage.Shared.Meta.Domains.Pets)
local Quests = require(ReplicatedStorage.Shared.Meta.Domains.Quests)
local Season = require(ReplicatedStorage.Shared.Meta.Domains.Season)
local StageData = require(ReplicatedStorage.Shared.Data.Stages)
local Stages = require(ReplicatedStorage.Shared.Meta.Domains.Stages)
local Teams = require(ReplicatedStorage.Shared.Meta.Domains.Teams)
local Town = require(ReplicatedStorage.Shared.Meta.Domains.Town)
local Upgrades = require(ReplicatedStorage.Shared.Meta.Upgrades)

local Ready = {}

-- Rewards available through PLAY, including Story's star chests.
local MODES = { "Stages", "Event", "Arena", "Codex", "Raid" }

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
			or Town.ready(p, ctx)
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
	Arena = function(p)
		return p.arena.unseen > 0 -- someone fought the defence team
	end,
	Codex = Codex.ready,
	Raid = function(_, ctx)
		local room = Store.raid.room
		if not room then
			return ctx.flags.RAIDS == true and #Store.raid.lobbies > 0 -- someone is looking for a party
		end
		return room.phase ~= "LOBBY"
	end,
	Auction = function(p, ctx)
		return Auction.waiting(p, ctx.now)
	end,
	Modes = function()
		for _, id in MODES do
			if Screens.canOpen(id) and Ready.check(id) then
				return true
			end
		end
		return false
	end,
	Inbox = function(p)
		for _, item in p.commerce.inbox do
			if item.reward or item.skuId then
				return true
			end
		end
		return false
	end,
	Stages = function(p, ctx)
		for id in StageData.chapters do
			if Stages.chestReady(p, id) or (ctx.flags.HARD_MODE and Stages.chestReady(p, id, true)) then
				return true
			end
		end
		return false
	end,
	Summon = function(p, ctx)
		for _, banner in Banners.open(ctx.now, ctx.flags, false, ctx.restricted) do
			if p.wallet[banner.currency] >= banner.pullCost * 10 then
				return true
			end
		end
		return false
	end,
	Pets = Pets.canHatch,
	Units = function(p)
		if not Ftue.unlocked(p, "AWAKEN") then
			return false
		end
		-- Only the team's: with Shards saved up nearly every unit could be awakened.
		for _, unitId in Teams.active(p).slots do
			if p.roster[unitId] and Upgrades.canAwaken(p, unitId) then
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
