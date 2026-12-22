--!strict
-- What the premium track holds, all of it, in plain words. Buying happens in
-- the shop.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../../UI")
local Router = require("../../App/Router")
local Screens = require("../../Screens")

local Cosmetics = require(ReplicatedStorage.Shared.Data.Cosmetics)
local Products = require(ReplicatedStorage.Shared.Data.Products)
local Season = require(ReplicatedStorage.Shared.Meta.Domains.Season)

local Theme = Kit.Theme

local Premium = {}

-- The product that opens this season's premium track.
function Premium.product(seasonId: string): Products.ProductDef?
	for _, product in Products.byId do
		if product.grants.season == seasonId then
			return product
		end
	end
	return nil
end

function Premium.open(view: Season.View)
	local product = Premium.product(view.id)
	if not product then
		return
	end
	local window = Kit.window({
		title = `{string.upper(view.name)} PREMIUM`,
		tone = "gold",
		size = Vector2.new(784, 480),
	})
	local body = window.body
	Kit.body(body, `{product.text} No extra power.`, {
		Name = "What",
		Size = UDim2.new(1, 0, 0, 44),
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	local n = 0
	for _, tier in view.tiers do
		for _, id in tier.paid.reward.cosmetics or {} do
			local def = Cosmetics.byId[id]
			local column, row = n % 6, n // 6
			n += 1
			local spot = Kit.group(body, {
				Name = id,
				Position = UDim2.fromOffset(column * 124, 52 + row * 134),
				Size = UDim2.fromOffset(120, 130),
			})
			Kit.cosmeticTile(spot, {
				cosmeticId = id,
				done = tier.paid.claimed,
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0),
				onPress = function(tile)
					Kit.tip(tile.root, def.name, def.text)
				end,
			})
			Kit.body(spot, def.name, {
				Name = "LookName",
				Position = UDim2.fromOffset(0, 92),
				Size = UDim2.new(1, 0, 0, 20),
				TextSize = Theme.NOTE,
				TextXAlignment = Enum.TextXAlignment.Center,
				fit = true,
			})
			Kit.heading(spot, `TIER {tier.tier}`, {
				Name = "At",
				Position = UDim2.fromOffset(0, 111),
				Size = UDim2.new(1, 0, 0, 18),
				TextSize = Theme.SMALL,
				TextColor3 = if tier.reached then Theme.GOOD else Theme.MUTED,
			})
		end
	end
	if view.premium then
		Kit.heading(body, "PREMIUM IS ON. ENJOY!", {
			Name = "On",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 0, 54),
			TextColor3 = Theme.GOOD,
		})
		return
	end
	Kit.body(body, "Your free rewards stay the same either way.", {
		Name = "Free",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, -330, 0, 54),
		TextColor3 = Theme.MUTED,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	if Screens.canOpen("Shop") then
		Kit.button(body, {
			Name = "ToShop",
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.fromScale(1, 1),
			Size = UDim2.fromOffset(310, 54),
			text = "SEE IT IN THE SHOP",
			icon = "SHOP",
			kind = "primary",
			onPress = function()
				Router.open("Shop", { skuId = product.skuId, placement = "season" })
			end,
		})
	end
end

return Premium
