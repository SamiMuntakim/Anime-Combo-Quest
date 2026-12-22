--!strict
-- A row of status icons with the turns left on each. Red chips are bad for the
-- unit, teal ones are good. Overhead rows are centred and stack upwards; others
-- start top left.

local Icons = require("./Icons")
local Theme = require("./Theme")

export type Status = {
	turns: number,
	stacks: number,
	value: number, -- Burn: damage per turn
	sourceName: string?, -- who applied it
	allyName: string?, -- Guard: who is protected
}

local StatusChips = {}

local SIZE = 22 -- the icon with a coloured border
local PITCH = 36 -- room for the turns left beside it
local ROW = 24

function StatusChips.border(buff: boolean): Color3
	return if buff then Theme.MINT else Theme.PINK
end

-- Redraws `parent` (a chip row) from `statuses` and returns the height used.
function StatusChips.draw(parent: Frame, statuses: { [string]: Status }, perRow: number, overhead: boolean): number
	parent:ClearAllChildren()
	local ids = {}
	for id in statuses do
		if Theme.STATUS[id] then
			table.insert(ids, id)
		end
	end
	table.sort(ids, function(a, b)
		return Theme.STATUS[a].order < Theme.STATUS[b].order
	end)

	for i, id in ids do
		local row, column = (i - 1) // perRow, (i - 1) % perRow
		local inRow = math.min(#ids - row * perRow, perRow)
		local x = column * PITCH
		if overhead then
			x += math.floor((parent.Size.X.Offset - (inRow * PITCH - 2)) / 4) * 2
		end
		local info, status = Theme.STATUS[id], statuses[id]
		-- The chip's own colour is its border; StatusTips lights it up.
		local chip = Theme.frame(parent, {
			Name = id,
			AnchorPoint = Vector2.new(0, if overhead then 1 else 0),
			Position = if overhead then UDim2.new(0, x, 1, -row * ROW) else UDim2.fromOffset(x, row * ROW),
			Size = UDim2.fromOffset(SIZE, SIZE),
			BackgroundColor3 = StatusChips.border(info.buff),
		})
		Theme.frame(chip, {
			Position = UDim2.fromOffset(2, 2),
			Size = UDim2.new(1, -4, 1, -4),
			BackgroundColor3 = if info.buff then Theme.BUFF else Theme.DEBUFF,
		})
		Icons.mini(chip, id, { Position = UDim2.fromOffset(2, 2) })
		if status.turns > 0 then
			Theme.label(chip, {
				Name = "Turns",
				Position = UDim2.fromOffset(SIZE + 2, 4),
				Size = UDim2.fromOffset(12, 14),
				Text = tostring(status.turns),
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 2,
			})
		end
		if status.stacks > 1 then
			Theme.label(chip, {
				Name = "Stacks",
				Position = UDim2.fromOffset(0, -8),
				Size = UDim2.fromOffset(SIZE, 14),
				Text = `x{status.stacks}`,
				TextColor3 = Theme.GOLD,
				ZIndex = 2,
			})
		end
	end
	return math.ceil(#ids / perRow) * ROW
end

return StatusChips
