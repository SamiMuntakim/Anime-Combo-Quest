--!strict
-- Any icon by name: menu icons first (tools/ui/draw_menu_icons.py), then the
-- battle's status, element and combo-state icons. Resource ids work as names.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Icons = require("../Battle/Icons")
local MenuIconData = require("./MenuIconData")
local Sprites = require("../Battle/Sprites")

local Fighters = require(ReplicatedStorage.Shared.Data.Fighters)

local Icon = {}

local ALIAS: { [string]: string } = {
	FREE_GEMS = "GEMS",
	UNIT_XP = "XP",
	SUMMON_POINTS = "POINTS",
	AWAKEN_MAT = "SHARDS",
	GEAR_ORE = "ORE",
	EVENT_TOKENS = "TOKEN",
	SEASON_XP = "SEASON",
}

-- False without image memory for the menu's icons.
function Icon.load(): boolean
	local _, ok = Sprites.shared(MenuIconData)
	return ok
end

function Icon.set(label: ImageLabel, name: string)
	local id = ALIAS[name] or name
	local index = (MenuIconData.glyphs :: { [string]: number })[id]
	if not index then
		Icons.setGlyph(label, id)
		return
	end
	local cell, columns = MenuIconData.cell, MenuIconData.width // MenuIconData.cell
	label.Visible = true
	label.ImageContent = (Sprites.shared(MenuIconData))
	label.ImageRectOffset = Vector2.new(index % columns * cell, index // columns * cell)
	label.ImageRectSize = Vector2.new(cell, cell)
end

-- Icons are 16×16: sizes of 32 and 48 look sharpest.
function Icon.new(parent: Instance, name: string, props: { [string]: any }): ImageLabel
	local label = Icons.image(parent, { Name = "Icon", Size = UDim2.fromOffset(32, 32) })
	for key, value in props do
		(label :: any)[key] = value
	end
	Icon.set(label, name)
	return label
end

-- A unit's head shot, wearing `skin` if given. Without its art (or image memory
-- for it) it is the unit's element.
function Icon.portrait(parent: Instance, unitId: string, props: { [string]: any }, skin: Sprites.Skin?): ImageLabel
	local label = Icons.image(parent, { Name = "Portrait", Size = UDim2.fromOffset(90, 90) })
	for key, value in props do
		(label :: any)[key] = value
	end
	Icons.setPortrait(label, unitId, Fighters.get(unitId).element, 1, skin)
	return label
end

return Icon
