--!strict
-- "How do I get more?" Opens from the + beside a currency. It lists ways to
-- earn it by playing and never leads to the shop. Paid Gems are the one thing
-- that can't be earned, and it says so.

local Kit = require("../UI")
local Text = require("./Text")

local EarnGuide = {}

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
		Kit.body(row, way, {
			Position = UDim2.fromOffset(56, 0),
			Size = UDim2.new(1, -68, 1, 0),
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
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
