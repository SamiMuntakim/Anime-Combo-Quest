--!strict
-- The point shop: save up for a unit you don't have, for an extra copy of one you do, or
-- trade points for supplies. No luck involved.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Badge = require("../Arena/Badge")
local EarnGuide = require("../../App/EarnGuide")
local Kit = require("../../UI")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Banners = require(ReplicatedStorage.Shared.Data.Banners)
local Economy = require(ReplicatedStorage.Shared.Data.Economy)
local Points = require(ReplicatedStorage.Shared.Meta.Domains.Points)
local Units = require(ReplicatedStorage.Shared.Data.Units)
local Upgrades = require(ReplicatedStorage.Shared.Meta.Upgrades)

local Theme = Kit.Theme

local Exchange = {}

local goal: string? = nil -- the unit this player is saving for, until they leave
local copyGoal: string? = nil -- the same for an extra copy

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

-- Units an extra copy would still help, the active team's first.
local function wanting(): { string }
	local p = Store.profile
	local team = p.teams.presets[p.teams.active].slots
	local out: { string } = {}
	for _, id in team do
		if p.roster[id] and Upgrades.needsCopy(p, id) then
			table.insert(out, id)
		end
	end
	for _, id in Banners.pool(Store.session.previewUnits) do
		if p.roster[id] and not table.find(team, id) and Upgrades.needsCopy(p, id) then
			table.insert(out, id)
		end
	end
	return out
end

type Offer = {
	list: () -> { string },
	chosen: () -> string?,
	choose: (unitId: string) -> (),
	cost: (unitId: string) -> number,
	note: (unitId: string) -> string?,
	trade: (button: Kit.Button, unitId: string) -> (),
}

local SIDE = 440 -- where the picked unit's panel begins

-- A grid of units, and the picked one with its price beside it.
local function drawUnits(area: Frame, size: Vector2, offer: Offer)
	local side = Kit.panel(area, {
		Name = "Chosen",
		tone = "raised",
		Position = UDim2.fromOffset(SIDE, 0),
		Size = UDim2.fromOffset(size.X - SIDE, size.Y),
	})
	local inside = Kit.group(side, { Size = UDim2.fromScale(1, 1) })

	local function drawSide()
		inside:ClearAllChildren()
		local unitId = offer.chosen() :: string
		local def = Units.byId[unitId]
		local have, cost = Store.profile.wallet.SUMMON_POINTS, offer.cost(unitId)
		Kit.plate(inside, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 12),
			text = string.upper(def.name),
			tone = def.rarity,
			width = 300,
			height = 42,
		})
		local note = offer.note(unitId)
		local scale = if note then 1.3 else 1.5 -- room for the note above
		Kit.figure(inside, { unitId = unitId, scale = scale, Position = UDim2.new(0.5, 0, 0, 246) })
		if note then
			Kit.pill(inside, {
				Name = "Note",
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 58),
				text = note,
				ZIndex = 5,
			})
		end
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
				if enough then
					offer.trade(button, unitId)
				else
					EarnGuide.open("SUMMON_POINTS")
				end
			end,
		})
	end

	local grid: Kit.Grid
	grid = Kit.grid(area, {
		Position = UDim2.fromOffset(0, 52),
		Size = UDim2.fromOffset(424, size.Y - 52),
		cell = Vector2.new(Kit.UNIT_SIZE.X, Kit.UNIT_SIZE.Y + 30),
		gap = 14,
		columns = 3,
		items = offer.list(),
		render = function(parent, unitId)
			local spot = Kit.group(parent, { Name = unitId, Size = UDim2.fromOffset(112, 186) })
			Kit.unitTile(spot, {
				unitId = unitId,
				selected = unitId == offer.chosen(),
				onPress = function()
					offer.choose(unitId)
					grid.refresh()
					drawSide()
				end,
			})
			local cost = offer.cost(unitId)
			Kit.pill(spot, {
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.fromScale(0.5, 1),
				icon = "POINTS",
				text = tostring(cost),
				textColor = if Store.profile.wallet.SUMMON_POINTS >= cost then Theme.GOOD else Theme.TEXT,
			})
			return spot
		end,
	})
	drawSide()
end

local ROW = 72

local function drawSupplies(area: Frame, size: Vector2, redraw: () -> ())
	local p = Store.profile
	for i, item in Points.supplies(p, Store.ctx()) do
		local row = Kit.panel(area, {
			Name = "Supply_" .. item.id,
			tone = "raised",
			Position = UDim2.fromOffset(0, 52 + (i - 1) * (ROW + 6)),
			Size = UDim2.fromOffset(size.X, ROW),
		})
		local name = "1 Arena Ticket"
		if item.resources then
			local id, amount = next(item.resources)
			name = `{Text.number(amount :: number)} {Text.resource(id :: string)}`
			Kit.icon(row, id :: string, { Position = UDim2.fromOffset(18, 16), Size = UDim2.fromOffset(40, 40) })
		else
			Badge.ticket(row, true, { Position = UDim2.fromOffset(20, 24) })
		end
		Kit.heading(row, name, {
			Name = "What",
			Position = UDim2.fromOffset(74, 12),
			Size = UDim2.fromOffset(360, 26),
			TextSize = Theme.LABEL,
			TextXAlignment = Enum.TextXAlignment.Left,
			fit = true,
		})
		Kit.body(
			row,
			if item.err == "TICKETS_FULL" then "Your tickets are full." else `{item.left} of {item.week} left this week`,
			{
				Name = "Left",
				Position = UDim2.fromOffset(74, 40),
				Size = UDim2.fromOffset(360, 20),
				TextSize = Theme.NOTE,
				TextColor3 = Theme.MUTED,
			}
		)
		local enough = p.wallet.SUMMON_POINTS >= item.cost
		Kit.button(row, {
			Name = "Buy",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.fromOffset(200, 50),
			kind = if enough and not item.err then "good" else "quiet",
			enabled = item.err == nil,
			icon = "POINTS",
			text = if item.left == 0 then "NEXT WEEK" else `{item.cost} POINTS`,
			textSize = Theme.SMALL,
			onPress = function(button)
				if not enough then
					EarnGuide.open("SUMMON_POINTS")
				elseif Act.run(button, "Points.buy", { itemId = item.id }, { good = `You got {name}!` }).ok then
					redraw()
				end
			end,
		})
	end
end

-- `onGot(unitId)` runs after an exchange. `onChange` when another unit is picked, or
-- points were spent.
function Exchange.open(onGot: (unitId: string) -> (), onChange: () -> ())
	local window = Kit.window({ title = "POINT SHOP", tone = "violet", size = Vector2.new(800, 470) })
	local body = window.body
	local area = Kit.group(body, { Name = "Area", Size = UDim2.fromScale(1, 1) })
	local tab = if #Exchange.missing() > 0 then "heroes" else "copies"

	local function draw()
		if not body.Parent then
			return -- closed while the server was answering
		end
		area:ClearAllChildren()
		if tab == "supplies" then
			drawSupplies(area, window.size, function()
				onChange()
				draw()
			end)
		elseif tab == "copies" and #wanting() > 0 then
			drawUnits(area, window.size, {
				list = wanting,
				chosen = function()
					local list = wanting()
					return if copyGoal and table.find(list, copyGoal) then copyGoal else list[1]
				end,
				choose = function(unitId)
					copyGoal = unitId
				end,
				cost = Points.copyCost,
				note = function(unitId)
					local bag = Upgrades.copies(Store.profile, unitId)
					return `NOW +{Store.profile.roster[unitId].grade} OF +{Economy.GRADE_MAX}`
						.. (if bag > 0 then `, {bag} IN BAG` else "")
				end,
				trade = function(button, unitId)
					local good = `An extra {Units.byId[unitId].name} is in your bag!`
					if Act.run(button, "Points.copy", { unitId = unitId }, { good = good }).ok then
						onChange()
						draw()
					end
				end,
			})
		elseif tab == "heroes" and #Exchange.missing() > 0 then
			drawUnits(area, window.size, {
				list = Exchange.missing,
				chosen = Exchange.goal,
				choose = function(unitId)
					goal = unitId
					onChange()
				end,
				cost = Exchange.cost,
				note = function()
					return nil
				end,
				trade = function(button, unitId)
					if Act.run(button, "Roster.exchange", { unitId = unitId }).ok then
						window.close()
						onGot(unitId)
					end
				end,
			})
		else
			Kit.empty(area, {
				icon = "STAR",
				title = if tab == "heroes" then "YOU HAVE EVERYONE!" else "NO COPIES NEEDED!",
				text = if tab == "heroes"
					then "New units will show up here."
					else "Every unit you have can already reach +5.",
			})
		end
	end
	Kit.tabs(body, {
		Name = "Tabs",
		tabs = {
			{ id = "heroes", text = "NEW HEROES" },
			{ id = "copies", text = "COPIES" },
			{ id = "supplies", text = "SUPPLIES" },
		},
		tabWidth = 150,
		selected = tab,
		ZIndex = 5,
		onSelect = function(id: string)
			tab = id
			draw()
		end,
	})
	draw()
end

return Exchange
