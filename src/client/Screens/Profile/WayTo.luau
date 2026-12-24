--!strict
-- The screen where a cosmetic the player doesn't have yet can be earned or
-- bought. Nil when there is no such place, or it isn't open to them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Screens = require("../../Screens")
local ShopLink = require("../../App/ShopLink")
local Store = require("../../App/Store")

local Cosmetics = require(ReplicatedStorage.Shared.Data.Cosmetics)
local LiveOps = require(ReplicatedStorage.Shared.Meta.LiveOps)
local Products = require(ReplicatedStorage.Shared.Data.Products)
local Shop = require(ReplicatedStorage.Shared.Meta.Domains.Store)

export type Way = { screen: string, params: { [string]: any }? }

-- By the `source` a cosmetic names. Chapters, events, seasons and products are
-- looked up.
local PLACES: { [string]: Way } = {
	Achievements = { screen = "Quests", params = { tab = "achievements" } },
	["Check-in"] = { screen = "CheckIn" },
	Code = { screen = "Codes" },
	["Combo Trials"] = { screen = "Trials" },
	["Hero Stories"] = { screen = "HeroStories" },
	Codex = { screen = "Codex", params = { tab = "goals" } },
	["The Margins"] = { screen = "Margins" },
	["Hard raids"] = { screen = "Raid" },
	["Extreme raids"] = { screen = "Raid" },
}

local function find(cosmeticId: string): Way?
	local source = Cosmetics.byId[cosmeticId].source
	local ctx = Store.ctx()
	local event, season = LiveOps.event(ctx.now, ctx.flags), LiveOps.season(ctx.now, ctx.flags)
	local chapter = string.match(source, "^Chapter (%d+) star chest$")
	if PLACES[source] then
		return PLACES[source]
	elseif chapter then
		return { screen = "Stages", params = { stageId = `s{chapter}-10` } }
	elseif event and event.name == source then
		return { screen = "Event", params = { tab = "shop" } }
	elseif season and string.find(source, season.name, 1, true) then
		return { screen = "Season" }
	end
	for _, skuId in Products.order do
		local product = Products.byId[skuId]
		if
			not product.giftOf
			and table.find(product.grants.cosmetics or {}, cosmeticId)
			and Shop.sells(ShopLink.ctx(), skuId)
		then
			return { screen = "Shop", params = { skuId = skuId, placement = "profile" } }
		end
	end
	return nil
end

return function(cosmeticId: string): Way?
	local way = find(cosmeticId)
	return if way and Screens.canOpen(way.screen) then way else nil
end
