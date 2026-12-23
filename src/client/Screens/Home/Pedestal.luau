--!strict
-- Pedestals with the skins the shop features right now, worn by their units. They only
-- show the look and its name; a tap opens the shop on it. Without a featured shelf
-- (ROTATING_SHOP, SHOP_EXPANDED) flowers stand there instead.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Homes = require("../../UI/Scenes/Plaza/Homes")
local Kit = require("../../UI")
local Press = require("../../UI/Press")
local Screens = require("../../Screens")
local ShopLink = require("../../App/ShopLink")
local Store = require("../../App/Store")

local PlazaData = require(ReplicatedStorage.Shared.Data.Plaza)
local Shop = require(ReplicatedStorage.Shared.Meta.Domains.Store)

local Theme = Kit.Theme

local Pedestal = {}

export type Featured = { skuId: string, cosmeticId: string, unitId: string, name: string }

-- One for each pedestal, or none at all.
function Pedestal.featured(): { Featured }
	local out: { Featured } = {}
	if not Screens.canOpen("Shop") then
		return out
	end
	for _, section in Shop.shelf(Store.profile, ShopLink.ctx(), {}) do
		if section.id == "FEATURED" then
			for _, card in section.cards :: { any } do
				if card.cosmeticId and card.unitId and #out < #PlazaData.PEDESTALS then
					table.insert(
						out,
						{ skuId = card.skuId, cosmeticId = card.cosmeticId, unitId = card.unitId, name = card.name }
					)
				end
			end
		end
	end
	return if #out == #PlazaData.PEDESTALS then out else {}
end

function Pedestal.key(featured: { Featured }): string
	local key = ""
	for _, it in featured do
		key ..= it.skuId .. " "
	end
	return key
end

function Pedestal.new(world: Frame, it: Featured, x: number, base: number, onTap: () -> ())
	local root = Kit.group(world, {
		Name = "Pedestal_" .. it.cosmeticId,
		Position = UDim2.fromOffset(x, base),
		Size = UDim2.fromOffset(2, 2),
		ZIndex = 5,
	})
	local art = Homes.pedestal()
	local image = Instance.new("ImageLabel")
	image.Name = "Stone"
	image.AnchorPoint = Vector2.new(0.5, 1)
	image.BackgroundTransparency = 1
	image.ResampleMode = Enum.ResamplerMode.Pixelated
	image.Size = UDim2.fromOffset(art.width * 2, art.height * 2)
	if art.content then
		image.ImageContent = art.content
	end
	image.Parent = root
	Kit.figure(root, {
		unitId = it.unitId,
		skin = it.cosmeticId,
		look = if x < PlazaData.PEDESTALS[1] + 1 then 1 else -1,
		Position = UDim2.fromOffset(0, -Homes.TOP * 2),
		ZIndex = 2,
	})
	Kit.body(root, it.name, {
		Name = "SkinName",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromOffset(0, -Homes.TOP * 2 - 126),
		Size = UDim2.fromOffset(132, 36),
		TextSize = Theme.NOTE,
		TextColor3 = Theme.GOLD,
		TextStrokeColor3 = Theme.INK,
		TextStrokeTransparency = 0,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Bottom,
		ZIndex = 3,
	})
	local tap = Press.button("TapPedestal")
	tap.AnchorPoint = Vector2.new(0.5, 1)
	tap.Selectable = false
	tap.Size = UDim2.fromOffset(116, 220)
	tap.ZIndex = 5
	tap.Parent = root
	tap.Activated:Connect(function()
		onTap()
	end)
end

return Pedestal
