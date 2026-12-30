--!strict
-- "How do I get more?" Opens from the + beside a currency. It lists ways to
-- earn it by playing and never leads to the shop. Paid Gems are the one thing
-- that can't be earned, and it says so.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../UI")
local Screens = require("../Screens")
local Store = require("./Store")
local Text = require("./Text")

local Stages = require(ReplicatedStorage.Shared.Meta.Domains.Stages)

type Router = {
	open: (id: string, params: { [string]: any }?) -> boolean,
	current: () -> (string?, { [string]: any }?),
}

local EarnGuide = {}

-- App/Router puts itself here: it needs the header, and the header needs this.
EarnGuide.router = nil :: any -- a Router

-- Whether a button could take the player there: not to where they are already.
local function leads(way: Text.Way): boolean
	local router: Router?, screen = EarnGuide.router, way.screen
	if not router or not screen or router.current() == screen or not Screens.canOpen(screen) then
		return false
	end
	return not way.waves or Stages.wavesOpen(Store.profile)
end

function EarnGuide.open(resource: string)
	local ways = Text.earn(resource)
	local name = Text.resource(resource)
	local window = Kit.window({
		title = `GET {string.upper(name)}`,
		tone = if resource == "GOLD" then "gold" else "blue",
		size = Vector2.new(520, 128 + #ways * 56),
	})
	for i, way in ways do
		local row = Kit.panel(window.body, {
			Name = "Way" .. i,
			tone = "raised",
			Position = UDim2.fromOffset(0, (i - 1) * 56 + 4),
			Size = UDim2.new(1, 0, 0, 50),
		})
		Kit.icon(row, resource, { Position = UDim2.fromOffset(12, 9) })
		local go = leads(way)
		Kit.body(row, way.text, {
			Position = UDim2.fromOffset(56, 0),
			Size = UDim2.new(1, if go then -142 else -68, 1, 0),
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
		if go then
			Kit.button(row, {
				Name = "Go",
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -6, 0.5, 0),
				Size = UDim2.fromOffset(68, 42),
				kind = "secondary",
				text = "GO",
				textSize = Kit.Theme.SMALL,
				onPress = function()
					window.close()
					-- A copy: screens keep notes in their params.
					EarnGuide.router.open(way.screen :: string, table.clone(way.params or {}))
				end,
			})
		end
	end
	Kit.body(
		window.body,
		if resource == "PAID_GEMS" then `You can't earn {name} by playing.` else `Everyone can earn {name} by playing.`,
		{
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 0, 24),
			TextColor3 = Kit.Theme.MUTED,
			TextSize = Kit.Theme.NOTE,
		}
	)
end

return EarnGuide
