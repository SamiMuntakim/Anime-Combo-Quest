--!strict
-- The way to one thing in the shop, for screens where it is useful. Offered
-- only when this player could really buy it now.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Router = require("./Router")
local Screens = require("../Screens")
local Session = require("./Store")

local Shop = require(ReplicatedStorage.Shared.Meta.Domains.Store)

local ShopLink = {}

function ShopLink.can(skuId: string): boolean
	local session = Session.session
	return Screens.canOpen("Shop")
		and Shop.canBuy(Session.profile, {
			now = math.floor(Session.now()),
			flags = session.flags,
			passes = session.passes,
			trials = session.trials,
			isStudio = session.isStudio,
			celebration = session.celebration,
		}, skuId).ok
end

-- `from` says where the tap came from. False if there is nothing to buy.
function ShopLink.open(skuId: string, from: string): boolean
	return ShopLink.can(skuId) and Router.open("Shop", { skuId = skuId, placement = from })
end

return ShopLink
