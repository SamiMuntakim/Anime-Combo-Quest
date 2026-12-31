--!strict
-- Opens Check-in by itself, once for each day's gift: when the player comes to the hub and
-- it is still waiting. Not on the very first day, when the guide shows the way to it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Overlay = require("../UI/Overlay")
local Router = require("./Router")
local Screens = require("../Screens")
local Store = require("./Store")

local Calendar = require(ReplicatedStorage.Shared.Meta.Calendar)
local CheckIn = require(ReplicatedStorage.Shared.Meta.Domains.CheckIn)

local DailyGift = {}

function DailyGift.start()
	local shown = -1 -- the day it opened; whoever goes back without taking it is left alone
	Router.changed:connect(function(screen: string)
		local today = Calendar.day(Store.now())
		if screen == "CheckIn" then
			shown = today
		elseif screen == "Home" and shown ~= today then
			-- Not in the middle of opening the hub itself.
			task.defer(function()
				local profile = Store.profile
				if
					Router.current() == "Home"
					and not Overlay.top()
					and profile.checkIn.days > 0
					and Screens.canOpen("CheckIn")
					and CheckIn.view(profile, Store.ctx()).canClaim
				then
					shown = today
					Router.open("CheckIn")
				end
			end)
		end
	end)
end

return DailyGift
