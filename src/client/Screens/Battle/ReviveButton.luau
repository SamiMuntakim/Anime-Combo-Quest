--!strict
-- The quiet REVIVE button after a lost wave: go on from that wave with a revive
-- the player has, or one bought right there. It is one button among the others
-- and never pops up.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Buy = require("../Shop/Buy")
local Kit = require("../../UI")
local Prices = require("../../App/Prices")
local Results = require("./Results")
local ShopLink = require("../../App/ShopLink")
local Store = require("../../App/Store")

local Revive = require(ReplicatedStorage.Shared.Meta.Domains.Revive)

local SKU = "PRODUCT_REVIVE"

local Again = {}

-- Nil when a revive would do nothing here, or there is none to be had.
-- `onRevived` gets the wave to start. `isCurrent` tells whether this result is
-- still on screen when a purchase arrives; if not, the revive just waits.
function Again.choice(isCurrent: () -> boolean, onRevived: (wave: number) -> ()): Results.Choice?
	local view = Revive.view(Store.profile)
	if not view then
		return nil
	end
	local price = Prices.all()[SKU]
	if view.credits == 0 and not (price and ShopLink.can(SKU)) then
		return nil
	end
	local function use(button: Kit.Button?)
		local result = Act.run(button, "Revive.use")
		if result.ok then
			onRevived(result.data.wave)
		end
	end
	return {
		name = "Revive",
		text = "REVIVE",
		note = if view.credits > 0 then `You have {view.credits}` else `{price} Robux`,
		width = 132,
		onPress = function(button)
			if view.credits > 0 then
				use(button)
				return
			end
			Buy.start(button, SKU, "waves", function()
				if isCurrent() then
					use(nil)
				else
					Kit.toast("Your Wave Revive is saved for the next wave you lose.", "good")
				end
			end)
		end,
	}
end

-- Asks for the price if it may be needed.
function Again.load()
	if Revive.view(Store.profile) and Store.profile.commerce.revives == 0 and ShopLink.can(SKU) then
		Prices.load({ SKU })
	end
end

return Again
