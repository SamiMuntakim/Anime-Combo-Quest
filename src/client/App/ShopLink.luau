--!strict
-- The way to one thing in the shop, for screens where it is useful. Offered
-- only when this player could really buy it now.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Router = require("./Router")
local Screens = require("../Screens")
local Session = require("./Store")

local Shop = require(ReplicatedStorage.Shared.Meta.Domains.Store)

local ShopLink = {}

-- What the shop's rules need to know about this player.
function ShopLink.ctx(): Shop.ShopCtx
	local session = Session.session
	return {
		now = math.floor(Session.now()),
		flags = session.flags,
		passes = session.passes,
		trials = session.trials,
		restricted = session.policy.paidRandomRestricted,
		policyPending = not session.policy.ready,
		testPurchases = session.testPurchases,
		disabled = session.disabledProducts,
		disabledArt = session.disabledArt,
		celebration = session.celebration,
	}
end

function ShopLink.can(skuId: string): boolean
	return Screens.canOpen("Shop") and Shop.canBuy(Session.profile, ShopLink.ctx(), skuId).ok
end

-- `from` says where the tap came from: one of PLACEMENTS in the server's
-- CommerceService. False if there is nothing to buy.
function ShopLink.open(skuId: string, from: string): boolean
	return ShopLink.can(skuId) and Router.open("Shop", { skuId = skuId, placement = from })
end

return ShopLink
