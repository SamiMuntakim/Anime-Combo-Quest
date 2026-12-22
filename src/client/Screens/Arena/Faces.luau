--!strict
-- A row of small faces for a saved team (Content/ArenaTeam), each with its
-- level.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../../UI")

local ArenaTeam = require(ReplicatedStorage.Shared.Content.ArenaTeam)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

local Faces = {}

-- `size` is one face; four and their gaps are 4 * size + 18 wide.
function Faces.row(parent: Instance, team: { string }, size: number, props: { [string]: any }): Frame
	local root = Kit.group(parent, { Name = "Faces", Size = UDim2.fromOffset(4 * size + 18, size) })
	for key, value in props do
		(root :: any)[key] = value
	end
	for i, look in ArenaTeam.looks(team) do
		local box = Instance.new("Frame")
		box.Name = "Face" .. i
		box.BackgroundColor3 = Theme.elementTone(Units.byId[look.unitId].element).base
		box.BorderSizePixel = 0
		box.Position = UDim2.fromOffset((i - 1) * (size + 6), 0)
		box.Size = UDim2.fromOffset(size, size)
		box.Parent = root
		Kit.portrait(box, look.unitId, { Size = UDim2.fromScale(1, 1) }, Kit.skin(look.skin))
		Kit.heading(box, tostring(look.level), {
			Name = "Level",
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -1, 1, 2),
			Size = UDim2.fromOffset(size, 16),
			TextSize = Theme.SMALL,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 2,
		})
	end
	return root
end

return Faces
