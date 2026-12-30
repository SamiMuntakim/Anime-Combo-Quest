--!strict
-- The bar at the top of every screen but the hub and battles: back, the
-- screen's name, and the player's currencies.

local EarnGuide = require("./EarnGuide")
local Kit = require("../UI")
local Ready = require("./Ready")
local Screen = require("./Screen")
local Store = require("./Store")

local Header = {}

function Header.new(
	parent: Frame,
	screen: any,
	scope: Kit.Scope,
	onBack: () -> (),
	heroTab: string?,
	onSelect: ((string) -> ())?
)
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
		Position = UDim2.fromOffset(56, 8), -- clear of the back button
		text = if heroTab then "HEROES" else string.upper(screen.title),
		tone = screen.tone or "blue",
		width = if heroTab then 134 else math.clamp(#screen.title * 18 + 80, 200, 400),
		height = 48,
		textSize = if heroTab then Kit.Theme.LABEL else Kit.Theme.HEADING,
	})
	local heroTabs: Frame? = nil
	if heroTab then
		local tabs = Kit.tabs(left, {
			Name = "HeroTabs",
			Position = UDim2.fromOffset(174, 10),
			tabs = { { id = "Team", text = "TEAM" }, { id = "Units", text = "UNITS" } },
			tabWidth = 110,
			selected = heroTab,
			onSelect = onSelect,
		})
		heroTabs = tabs.root
		scope:add(Store.watch({ "teams", "roster", "wallet", "story" }, function()
			tabs.setReady("Units", Ready.check("Units"))
		end))
	else
		Kit.Motion.slide(title, -40, 0, 0.2)
	end
	scope:add(Screen.watchCorner(function(corner)
		left.Position = UDim2.fromOffset(12 + corner, 0)
		-- Leave room for all three counters when Roblox's own buttons extend farther in.
		if heroTabs then
			title.Visible = corner <= 60
			heroTabs.Position = UDim2.fromOffset(if title.Visible then 174 else 56, 10)
		end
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
