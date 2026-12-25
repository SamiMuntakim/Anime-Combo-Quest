--!strict
-- The bar at the top of every screen but the hub and battles: back, the
-- screen's name, and the player's currencies.

local EarnGuide = require("./EarnGuide")
local Kit = require("../UI")
local Screen = require("./Screen")
local Store = require("./Store")

local Header = {}

function Header.new(parent: Frame, screen: any, scope: Kit.Scope, onBack: () -> ())
	local root = Kit.group(parent, { Name = "Header", Size = UDim2.new(1, 0, 0, 64), ZIndex = 5 })
	local left = Kit.group(root, { Name = "Left", Size = UDim2.new(0, 460, 1, 0) })
	Kit.iconButton(left, "ARROW_LEFT", {
		Name = "Back",
		Position = UDim2.fromOffset(0, 8),
		quietPress = true,
		onPress = function()
			Kit.Sound.back()
			onBack()
		end,
	})
	local title = Kit.plate(left, {
		Name = "TitlePlate",
		Position = UDim2.fromOffset(44, 8),
		text = string.upper(screen.title), -- events and seasons bring their own names
		tone = screen.tone or "blue",
		width = math.clamp(#screen.title * 18 + 80, 200, 400),
		height = 48,
		textSize = Kit.Theme.HEADING,
	})
	Kit.Motion.slide(title, -40, 0, 0.2)
	scope:add(Screen.watchCorner(function(corner)
		left.Position = UDim2.fromOffset(12 + corner, 0)
	end))

	local resources = screen.wallet or { "GOLD", "FREE_GEMS" }
	if #resources > 0 then
		local strip = Kit.currencies(root, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -12, 0, 10),
			resources = resources,
			onPlus = EarnGuide.open,
		})
		scope:add(Screen.watchSide(function(side)
			strip.root.Position = UDim2.new(1, side - 12, 0, 10)
		end))
		scope:add(Store.watch({ "wallet" }, function()
			strip.set(Store.profile.wallet)
		end))
	end
end

return Header
