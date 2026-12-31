--!strict
-- The bar at the top of every screen but the hub and battles: back, the
-- screen's name, and the player's currencies.

local EarnGuide = require("./EarnGuide")
local Kit = require("../UI")
local Ready = require("./Ready")
local Screen = require("./Screen")
local Screens = require("../Screens")
local Store = require("./Store")

local Header = {}

-- Pets fight beside the team, so they are one tap from it. The hub has a button for them too.
local HEROES = { { id = "Team", text = "TEAM" }, { id = "Units", text = "UNITS" }, { id = "Pets", text = "PETS" } }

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
	if heroTab then
		-- They say where we are, so there is no title: Units needs the room for three counters.
		local list: { Kit.Tab } = {}
		for _, tab in HEROES do
			if Screens.visible(tab.id) then
				local locked = not Screens.canOpen(tab.id)
				table.insert(list, {
					id = tab.id,
					text = tab.text,
					icon = if locked then "LOCK" else nil,
					width = if locked then 124 else nil,
				})
			end
		end
		local tabs: Kit.Tabs
		tabs = Kit.tabs(left, {
			Name = "HeroTabs",
			Position = UDim2.fromOffset(56, 10), -- clear of the back button
			tabs = list,
			tabWidth = 104,
			selected = heroTab,
			onSelect = function(id: string)
				if Screens.canOpen(id) then
					(onSelect :: (string) -> ())(id)
				else
					tabs.select(heroTab)
					Kit.toast(Screens.lockHint(id), "info")
				end
			end,
		})
		scope:add(Store.watch({ "teams", "roster", "wallet", "story", "pets" }, function()
			for _, tab in list do
				tabs.setReady(tab.id, Screens.canOpen(tab.id) and Ready.check(tab.id))
			end
		end))
	else
		local title = Kit.plate(left, {
			Name = "TitlePlate",
			Position = UDim2.fromOffset(56, 8), -- clear of the back button
			text = string.upper(screen.title),
			tone = screen.tone or "blue",
			width = math.clamp(#screen.title * 18 + 80, 200, 400),
			height = 48,
			textSize = Kit.Theme.HEADING,
		})
		Kit.Motion.slide(title, -40, 0, 0.2)
	end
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
