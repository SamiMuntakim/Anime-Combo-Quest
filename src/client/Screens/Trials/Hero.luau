--!strict
-- Everything a borrowed hero can do, as it is in this fight. A trial has no luck in it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Icons = require("../../Battle/Icons")
local Kit = require("../../UI")
local MoveText = require("../../Battle/MoveText")
local Store = require("../../App/Store")

local Data = require(ReplicatedStorage.Shared.Data.Trials)
local TrialFight = require(ReplicatedStorage.Shared.Content.TrialFight)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

local Hero = {}

local PARTS = { "ATTACK", "SKILL", "ULT", "CHASE", "PASSIVE" }
local ROW = 74

-- `unit` is the hero as it is in that fight, `note` a line about lent heroes there.
function Hero.show(unit: any, note: string)
	local unitId = unit.defId
	local def = Units.byId[unitId]
	local window = Kit.window({ title = string.upper(def.name), size = Vector2.new(760, 470) })
	local body = window.body
	Kit.figure(body, { unitId = unitId, scale = 1, Position = UDim2.fromOffset(84, 190) })
	Kit.pill(body, {
		Name = "Borrowed",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(84, 206),
		tone = if Store.profile.roster[unitId] then "green" else "violet",
		text = if Store.profile.roster[unitId] then "YOU HAVE THIS ONE" else "BORROWED",
	})
	Kit.body(body, note, {
		Name = "Note",
		Position = UDim2.fromOffset(4, 244),
		Size = UDim2.fromOffset(164, 100),
		TextSize = Theme.NOTE,
		TextColor3 = Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
	for i, slot in PARTS do
		local move = if slot == "PASSIVE" then unit.passive else unit.kit[slot]
		local row = Kit.panel(body, {
			Name = "Part_" .. slot,
			tone = "raised",
			edge = if slot == "CHASE" then Theme.GOLD else nil,
			Position = UDim2.fromOffset(180, (i - 1) * ROW),
			Size = UDim2.new(1, -180, 0, ROW - 4),
		})
		local art = Icons.image(row, {
			Name = "Art",
			Position = UDim2.fromOffset(8, 8),
			Size = UDim2.fromOffset(54, 54),
			BackgroundTransparency = 0,
			BackgroundColor3 = Icons.backdrop(unitId, def.element),
		})
		Icons.setMove(art, unitId, slot)
		Kit.body(row, move.name, {
			Name = "PartName",
			Position = UDim2.fromOffset(72, 4),
			Size = UDim2.new(1, -176, 0, 20),
			TextColor3 = Theme.GOLD,
			fit = true,
		})
		Kit.heading(row, slot, {
			Name = "Slot",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -10, 0, 5),
			Size = UDim2.fromOffset(96, 18),
			TextSize = Theme.SMALL,
			TextColor3 = Theme.MUTED,
			TextXAlignment = Enum.TextXAlignment.Right,
		})
		local chase = slot == "CHASE"
		Kit.explained(row, if slot == "PASSIVE" then move.text else MoveText.describe(move), {
			Name = "Does",
			Position = UDim2.fromOffset(72, 24),
			Size = UDim2.new(1, -82, 0, if chase then 20 else 42),
			TextSize = Theme.NOTE,
			TextYAlignment = Enum.TextYAlignment.Top,
			fit = true,
		})
		if chase then
			local icons = Kit.chase(row, unitId, { Position = UDim2.fromOffset(72, 45), size = 22 })
			local left = 80 + icons.Size.X.Offset
			Kit.explained(row, `After {string.lower(MoveText.waitsFor(move))}`, {
				Name = "When",
				Position = UDim2.fromOffset(left, 45),
				Size = UDim2.new(1, -10 - left, 0, 22),
				TextSize = Theme.NOTE,
				TextColor3 = Theme.MUTED,
				TextYAlignment = Enum.TextYAlignment.Center,
				fit = true,
			})
		end
	end
end

function Hero.open(trial: Data.Trial, unitId: string)
	for _, unit in TrialFight.ticket(trial, TrialFight.order(trial)).teamA do
		if unit.defId == unitId then
			Hero.show(unit, "In a trial everyone is level 10, and nobody gets lucky hits.")
		end
	end
end

return Hero
