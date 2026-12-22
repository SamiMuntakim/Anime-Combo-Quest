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

-- Redraws `parent` (a chip row) from `statuses` and returns the height used.
function StatusChips.draw(
	parent: Frame,
	statuses: { [string]: Status },
	size: number,
	perRow: number,
	overhead: boolean
): number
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

	local pitch = size + 3
	for i, id in ids do
		local row, column = (i - 1) // perRow, (i - 1) % perRow
		local inRow = math.min(#ids - row * perRow, perRow)
		local x = column * pitch
		if overhead then
			x += (parent.Size.X.Offset - (inRow * pitch - 3)) / 2
		end
		local info, status = Theme.STATUS[id], statuses[id]
		local chip = Theme.frame(parent, {
			Name = id,
			AnchorPoint = Vector2.new(0, if overhead then 1 else 0),
			Position = if overhead then UDim2.new(0, x, 1, -row * pitch - 1) else UDim2.fromOffset(x, row * pitch),
			Size = UDim2.fromOffset(size, size),
			BackgroundColor3 = if info.buff then Theme.BUFF else Theme.DEBUFF,
		})
		Theme.edge(chip, if info.buff then Theme.MINT else Theme.PINK, 1)
		Theme.bevel(chip)
		Icons.glyph(chip, id, { Size = UDim2.fromScale(1, 1) })
		if status.turns > 0 then
			Theme.label(chip, {
				Name = "Turns",
				AnchorPoint = Vector2.new(1, 1),
				Position = UDim2.new(1, 3, 1, 3),
				Size = UDim2.fromOffset(12, 12),
				Text = tostring(status.turns),
				TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Right,
				ZIndex = 2,
			})
		end
		if status.stacks > 1 then
			Theme.label(chip, {
				Name = "Stacks",
				Position = UDim2.fromOffset(-2, -4),
				Size = UDim2.fromOffset(18, 12),
				Text = `x{status.stacks}`,
				TextSize = 11,
				TextColor3 = Theme.GOLD,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 2,
			})
		end
	end
	return math.ceil(#ids / perRow) * pitch
end

return StatusChips
