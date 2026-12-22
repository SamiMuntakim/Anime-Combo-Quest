--!strict
-- Pixel icons for the HUD: drawn glyphs (statuses, combo states, elements) and
-- crops of the units' own sprite sheets (moves, portraits). The data comes from
-- tools/ui/draw_icons.py.

local IconData = require("./IconData")
local Sprites = require("./Sprites")
local Theme = require("./Theme")

type Crop = { x: number, y: number, size: number }

local Icons = {}

-- Units without their own effect art get drawn icons instead.
local DRAWN: { [string]: { [string]: string } } = {
	cherry_blossom_medic = { ATTACK = "FIST", SKILL = "PALM", ULT = "QUAKE", CHASE = "UPPERCUT", PASSIVE = "BLOOM" },
}
local GENERIC: { [string]: string } =
	{ ATTACK = "SWORD", SKILL = "GEM", ULT = "BURST", CHASE = "LINK", PASSIVE = "BLOOM" }

local glyphSheet: any = nil

local function setCrop(label: ImageLabel, content: any, crop: Crop)
	label.ImageContent = content
	label.ImageRectOffset = Vector2.new(crop.x, crop.y)
	label.ImageRectSize = Vector2.new(crop.size, crop.size)
end

function Icons.image(parent: Instance, props: { [string]: any }): ImageLabel
	local label = Instance.new("ImageLabel")
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.ResampleMode = Enum.ResamplerMode.Pixelated
	for k, v in props do
		(label :: any)[k] = v
	end
	label.Parent = parent
	return label
end

function Icons.setGlyph(label: ImageLabel, name: string)
	local index = (IconData.glyphs :: { [string]: number })[name]
	label.Visible = index ~= nil
	if not index then
		return
	end
	if glyphSheet == nil then
		glyphSheet = Sprites.image(IconData)
	end
	local cell, columns = IconData.cell, IconData.width // IconData.cell
	setCrop(label, glyphSheet, { x = index % columns * cell, y = index // columns * cell, size = cell })
end

function Icons.glyph(parent: Instance, name: string, props: { [string]: any }): ImageLabel
	local label = Icons.image(parent, props)
	Icons.setGlyph(label, name)
	return label
end

-- `slot` is a kit slot or "PASSIVE".
function Icons.setMove(label: ImageLabel, defId: string, slot: string)
	local crops = (IconData.moves :: { [string]: { [string]: Crop } })[defId]
	local sheet = Sprites.get(defId)
	if crops and crops[slot] and sheet and sheet.effectContent then
		label.Visible = true
		setCrop(label, sheet.effectContent, crops[slot])
	else
		Icons.setGlyph(label, (DRAWN[defId] or GENERIC)[slot])
	end
end

-- Head shot of a unit, or its element for units without art. `look` mirrors it.
function Icons.setPortrait(label: ImageLabel, defId: string, element: string, look: number)
	local crop = (IconData.portraits :: { [string]: Crop })[defId]
	local sheet = Sprites.get(defId)
	if crop and sheet then
		label.Visible = true
		setCrop(label, sheet.content, crop)
		if look < 0 then
			label.ImageRectOffset += Vector2.new(crop.size, 0)
			label.ImageRectSize = Vector2.new(-crop.size, crop.size)
		end
	else
		Icons.setGlyph(label, element)
	end
end

-- Backdrop that makes a move icon pop, tinted with the unit's own colours.
function Icons.backdrop(defId: string, element: string): Color3
	local style = Theme.style(defId, element)
	return Theme.PANEL:Lerp(style.main, 0.34)
end

return Icons
