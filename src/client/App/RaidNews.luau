--!strict
-- What happens in the player's raid, told in a line at the top while they are on
-- another screen or in their own battle. The Raid screen shows it by itself.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../UI")
local Router = require("./Router")
local Store = require("./Store")
local Text = require("./Text")

local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)
local Raids = require(ReplicatedStorage.Shared.Data.Raids)

local RaidNews = {}

-- Returns a function that picks out what is new since the last call. What was
-- already there the first time isn't.
function RaidNews.feed(room: Protocol.RaidView?): (room: Protocol.RaidView) -> { Protocol.RaidNews }
	local id, seen = if room then room.id else "", 0
	if room and #room.news > 0 then
		seen = room.news[#room.news].n
	end
	return function(now)
		local out = {}
		if now.id ~= id then
			id, seen = now.id, 0
		end
		for _, item in now.news do
			if item.n > seen then
				seen = item.n
				table.insert(out, item)
			end
		end
		return out
	end
end

local function line(room: Protocol.RaidView, item: Protocol.RaidNews): (string?, string)
	local boss = Raids.bosses[room.boss].name
	if item.kind == "JOIN" then
		return `{item.name} joined your raid!`, "info"
	elseif item.kind == "START" then
		return `The raid has begun! Send a team against {boss}.`, "info"
	elseif item.kind == "HIT" and item.value > 0 then
		return `{item.name} hit {boss} for {Text.number(item.value)}!`, "info"
	elseif item.kind == "WON" then
		return `{boss} is down! See your rewards on the raid page.`, "good"
	elseif item.kind == "LOST" then
		return `{boss} got away this time. See your rewards on the raid page.`, "info"
	end
	return nil, ""
end

function RaidNews.start()
	local me = (Players.LocalPlayer :: Player).UserId
	local fresh = RaidNews.feed(Store.raid.room)
	Store.on({ "raid" }, function()
		local room = Store.raid.room
		if not room then
			return
		end
		for _, item in fresh(room) do
			local text, kind = line(room, item)
			if text and item.userId ~= me and Router.current() ~= "Raid" then
				Kit.toast(text, kind :: any)
			end
		end
	end)
end

return RaidNews
