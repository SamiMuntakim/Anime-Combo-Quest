--!strict
-- Pieces of the pages where a fight is picked with a lent team: Combo Trials and
-- Hero Stories.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../../UI")
local MoveText = require("../../Battle/MoveText")
local Press = require("../../UI/Press")

local BattleSim = require(ReplicatedStorage.Shared.BattleSim)

local Theme = Kit.Theme

local Pieces = {}

-- A panel that can be tapped.
function Pieces.card(parent: Instance, name: string, props: { [string]: any }, onPress: (() -> ())?): GuiButton
	local button = Press.button(name)
	button.Position, button.Size = props.Position, props.Size
	button.Parent = parent
	Kit.panel(button, { Name = "Back", tone = props.tone, edge = props.edge, Size = UDim2.fromScale(1, 1), ZIndex = 0 })
	Press.bind(button, { press = onPress or function() end })
	return button
end

-- The face of a fighter, `size` wide. Tapping an enemy says what it does; for one
-- of the team pass `onPress`.
function Pieces.face(
	parent: Instance,
	name: string,
	unit: BattleSim.UnitSnapshot,
	position: UDim2,
	size: number,
	onPress: (() -> ())?
): GuiButton
	local face: GuiButton
	face = Pieces.card(parent, name, {
		Position = position,
		Size = UDim2.fromOffset(size, size),
		tone = "raised",
		edge = if onPress then Theme.GOOD else Theme.BAD,
	}, onPress or function()
		local lines = { MoveText.describe(unit.kit.ATTACK :: BattleSim.MoveDef) }
		if unit.kit.SKILL then
			table.insert(lines, `{unit.kit.SKILL.name}: {MoveText.describe(unit.kit.SKILL)}`)
		end
		if unit.passive and unit.passive.text then
			table.insert(lines, `{unit.passive.name}: {unit.passive.text}`)
		end
		Kit.tip(face, unit.name, table.concat(lines, "\n"), true)
	end)
	Kit.portrait(face, unit.defId, { Position = UDim2.fromOffset(4, 3), Size = UDim2.fromOffset(size - 8, size - 8) })
	return face
end

-- What a first win pays, as small icons with numbers along the bottom of a button.
function Pieces.pays(face: Instance, resources: { [string]: number }, width: number)
	local row = Kit.stack(face, {
		Name = "Pays",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -3),
		Size = UDim2.fromOffset(width, 22),
		across = true,
		alignX = "Center",
		gap = 2,
	})
	local n = 0
	for _, id in { "FREE_GEMS", "GOLD", "UNIT_XP", "GEAR_ORE", "AWAKEN_MAT" } do
		if resources[id] then
			n += 2
			Kit.icon(row, id, { LayoutOrder = n - 1, Size = UDim2.fromOffset(20, 20) })
			Kit.heading(row, tostring(resources[id]), {
				LayoutOrder = n,
				Size = UDim2.fromOffset(if resources[id] > 99 then 36 else 24, 20),
				TextSize = Theme.SMALL,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
		end
	end
end

return Pieces
