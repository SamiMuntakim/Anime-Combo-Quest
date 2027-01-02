--!strict
-- A guild's emblem: a small coloured plate with its picture.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../../UI")

local Guilds = require(ReplicatedStorage.Shared.Data.Guilds)

local Emblem = {}

function Emblem.new(parent: Instance, id: string, size: number, props: { [string]: any }): Frame
	local def = Guilds.emblems[id] or Guilds.EMBLEMS[1]
	local all: { [string]: any } = { Name = "Emblem", tone = def.tone, Size = UDim2.fromOffset(size, size) }
	for key, value in props do
		all[key] = value
	end
	local root = Kit.panel(parent, all)
	local inner = math.floor(size * 0.72)
	Kit.icon(root, def.icon, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(inner, inner),
		ZIndex = 2,
	})
	return root
end

return Emblem
