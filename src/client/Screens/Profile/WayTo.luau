--!strict
-- The screen where a cosmetic the player doesn't have yet can be earned or
-- bought. Nil when there is no such place, or it isn't open to them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Screens = require("../../Screens")
local Store = require("../../App/Store")

local Cosmetics = require(ReplicatedStorage.Shared.Data.Cosmetics)
local LiveOps = require(ReplicatedStorage.Shared.Meta.LiveOps)
local Products = require(ReplicatedStorage.Shared.Data.Products)

export type Way = { screen: string, params: { [string]: any }? }

-- By the `source` a cosmetic names. Events, seasons and products are looked up.
local PLACES: { [string]: Way } = {
	Achievements = { screen = "Quests", params = { tab = "achievements" } },
	["Check-in"] = { screen = "CheckIn" },
	["Chapter 1 star chest"] = { screen = "Stages" },
	Code = { screen = "Codes" },
}

local function find(cosmeticId: string): Way?
	local source = Cosmetics.byId[cosmeticId].source
	local ctx = Store.ctx()
	local event, season = LiveOps.event(ctx.now, ctx.flags), LiveOps.season(ctx.now, ctx.flags)
	if PLACES[source] then
		return PLACES[source]
	elseif event and event.name == source then
		return { screen = "Event", params = { tab = "shop" } }
	elseif season and string.find(source, season.name, 1, true) then
		return { screen = "Season" }
	end
	for _, product in Products.byId do
		if
			not product.giftOf
			and ctx.flags[product.flag]
			and table.find(product.grants.cosmetics or {}, cosmeticId)
		then
			return { screen = "Shop", params = { skuId = product.skuId, placement = "profile" } }
		end
	end
	return nil
end

return function(cosmeticId: string): Way?
	local way = find(cosmeticId)
	return if way and Screens.canOpen(way.screen) then way else nil
end
