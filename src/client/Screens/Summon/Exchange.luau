--!strict
-- The point exchange: pick any unit you don't have and save up for it. No luck
-- involved.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local EarnGuide = require("../../App/EarnGuide")
local Kit = require("../../UI")
local Store = require("../../App/Store")

local Banners = require(ReplicatedStorage.Shared.Data.Banners)
local Units = require(ReplicatedStorage.Shared.Data.Units)
local Upgrades = require(ReplicatedStorage.Shared.Meta.Upgrades)

local Theme = Kit.Theme

local Exchange = {}

local goal: string? = nil -- the unit this player is saving for, until they leave

function Exchange.cost(unitId: string): number
	return Upgrades.exchangeCost(unitId).SUMMON_POINTS
end

-- Units still missing, cheapest first.
function Exchange.missing(): { string }
	local out: { string } = {}
	local pool = Banners.pool(Store.session.previewUnits)
	for _, id in pool do
		if not Store.profile.roster[id] then
			table.insert(out, id)
		end
	end
	local at = table.clone(out)
	table.sort(out, function(a: string, b: string)
		local x, y = Exchange.cost(a), Exchange.cost(b)
		return if x == y then (table.find(at, a) :: number) < (table.find(at, b) :: number) else x < y
	end)
	return out
end

-- The unit being saved for: the one picked, else the cheapest missing one.
function Exchange.goal(): string?
	local missing = Exchange.missing()
	return if goal and table.find(missing, goal) then goal else missing[1]
end

-- `onGot(unitId)` runs after an exchange. `onChange` when another unit is picked.
function Exchange.open(onGot: (unitId: string) -> (), onChange: () -> ())
	local window = Kit.window({ title = "POINT EXCHANGE", tone = "violet", size = Vector2.new(800, 470) })
	local body = window.body
	local missing = Exchange.missing()
	if #missing == 0 then
		Kit.empty(body, {
			icon = "STAR",
			title = "YOU HAVE EVERYONE!",
			text = "New units will show up here. Keep your points until then!",
			button = "NICE!",
			onPress = window.close,
		})
		return
	end
	Kit.body(body, "Every summon with Gems gives a point. Trade them for the unit you want.", {
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.fromOffset(420, 24),
		TextColor3 = Theme.MUTED,
		fit = true,
	})
	local side = Kit.panel(body, {
		Name = "Chosen",
		tone = "raised",
		Position = UDim2.fromOffset(440, 0),
		Size = UDim2.fromOffset(window.size.X - 440, window.size.Y),
	})
	local inside = Kit.group(side, { Size = UDim2.fromScale(1, 1) })

	local function drawSide()
		inside:ClearAllChildren()
		local unitId = Exchange.goal() :: string
		local def = Units.byId[unitId]
		local have, cost = Store.profile.wallet.SUMMON_POINTS, Exchange.cost(unitId)
		Kit.plate(inside, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 12),
			text = string.upper(def.name),
			tone = def.rarity,
			width = 300,
			height = 42,
		})
		Kit.figure(inside, { unitId = unitId, scale = 1.5, Position = UDim2.new(0.5, 0, 0, 246) })
		Kit.icon(inside, "POINTS", { Position = UDim2.fromOffset(14, 264) })
		Kit.bar(inside, {
			Position = UDim2.fromOffset(52, 268),
			Size = UDim2.new(1, -68, 0, 26),
			value = have,
			max = cost,
			tone = "violet",
		})
		local enough = have >= cost
		Kit.button(inside, {
			Name = "Trade",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -14),
			Size = UDim2.new(1, -28, 0, 56),
			text = if enough then `TRADE {cost} POINTS` else "HOW TO GET POINTS",
			textSize = Theme.LABEL,
			kind = if enough then "primary" else "secondary",
			onPress = function(button)
				if not enough then
					EarnGuide.open("SUMMON_POINTS")
				elseif Act.run(button, "Roster.exchange", { unitId = unitId }).ok then
					window.close()
					onGot(unitId)
				end
			end,
		})
	end

	local grid: Kit.Grid
	grid = Kit.grid(body, {
		Position = UDim2.fromOffset(0, 30),
		Size = UDim2.fromOffset(424, window.size.Y - 30),
		cell = Vector2.new(Kit.UNIT_SIZE.X, Kit.UNIT_SIZE.Y + 30),
		gap = 14,
		columns = 3,
		items = missing,
		render = function(parent, unitId)
			local spot = Kit.group(parent, { Name = unitId, Size = UDim2.fromOffset(112, 186) })
			Kit.unitTile(spot, {
				unitId = unitId,
				selected = unitId == Exchange.goal(),
				onPress = function()
					goal = unitId
					grid.refresh()
					drawSide()
					onChange()
				end,
			})
			Kit.pill(spot, {
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.fromScale(0.5, 1),
				icon = "POINTS",
				text = tostring(Exchange.cost(unitId)),
				textColor = if Store.profile.wallet.SUMMON_POINTS >= Exchange.cost(unitId)
					then Theme.GOOD
					else Theme.TEXT,
			})
			return spot
		end,
	})
	drawSide()
end

return Exchange
