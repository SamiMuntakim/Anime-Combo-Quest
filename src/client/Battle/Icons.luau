--!strict
-- Pixel icons for the HUD: drawn glyphs (statuses, combo states, elements), small
-- versions of them, and icons from the units' own sprites (moves, portraits). The
-- data comes from tools/ui/draw_icons.py. Show each at twice its size in canvas
-- pixels (glyphs 32, minis 18, moves 32, portraits 52, faces 24), or a whole
-- multiple of that, so its pixels match the rest of the screen.

local IconData = require("./IconData")
local Manifests = require("./Manifests")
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

Icons.GLYPH = UDim2.fromOffset(32, 32)
Icons.MINI = UDim2.fromOffset(18, 18)

local FACE = 12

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

local function setCell(label: ImageLabel, data: any, index: number?)
	label.Visible = index ~= nil
	if index then
		local cell, columns = data.cell, data.width // data.cell
		setCrop(label, (Sprites.shared(data)), { x = index % columns * cell, y = index // columns * cell, size = cell })
	end
end

function Icons.setGlyph(label: ImageLabel, name: string)
	setCell(label, IconData, (IconData.glyphs :: { [string]: number })[name])
end

function Icons.glyph(parent: Instance, name: string, props: { [string]: any }): ImageLabel
	local label = Icons.image(parent, props)
	Icons.setGlyph(label, name)
	return label
end

function Icons.setMini(label: ImageLabel, name: string)
	setCell(label, IconData.minis, (IconData.minis.cells :: { [string]: number })[name])
end

-- The small version of a status, combo-state or arrow icon.
function Icons.mini(parent: Instance, name: string, props: { [string]: any }): ImageLabel
	local label = Icons.image(parent, props)
	label.Size = Icons.MINI
	Icons.setMini(label, name)
	return label
end

-- `slot` is a kit slot or "PASSIVE".
function Icons.setMove(label: ImageLabel, defId: string, slot: string)
	local moves = IconData.moves
	local row = (moves.rows :: { [string]: number })[defId]
	local column = (moves.columns :: { [string]: number })[slot]
	if row and column then
		setCell(label, moves, row * (moves.width // moves.cell) + column)
	else
		Icons.setGlyph(label, (DRAWN[defId] or GENERIC)[slot])
	end
end

type Portrait = { x: number, y: number, size: number, faceX: number, faceY: number, faceSize: number? }

-- One small picture that holds both the portrait and the face, and its corner in the sheet.
local function headOf(defId: string, skin: Sprites.Skin?): (any, number, number)
	local at = (IconData.portraits :: { [string]: Portrait })[Manifests.sheetOf(defId)]
	if not at then
		return nil, 0, 0
	end
	local faceSize = at.faceSize or FACE
	local left, top = math.min(at.x, at.faceX), math.min(at.y, at.faceY)
	local right = math.max(at.x + at.size, at.faceX + faceSize)
	local bottom = math.max(at.y + at.size, at.faceY + faceSize)
	return Sprites.head(defId, skin, left, top, right - left, bottom - top), left, top
end

-- Draws a unit's head before it is needed.
function Icons.load(defId: string)
	headOf(defId)
end

local function setHead(
	label: ImageLabel,
	defId: string,
	element: string,
	look: number,
	close: boolean,
	skin: Sprites.Skin?
)
	local at = (IconData.portraits :: { [string]: Portrait })[Manifests.sheetOf(defId)]
	local content, left, top = headOf(defId, skin)
	if not content then
		Icons.setGlyph(label, element)
		return
	end
	local crop: Crop = if close
		then { x = at.faceX - left, y = at.faceY - top, size = at.faceSize or FACE }
		else { x = at.x - left, y = at.y - top, size = at.size }
	label.Visible = true
	setCrop(label, content, crop)
	if look < 0 then
		label.ImageRectOffset += Vector2.new(crop.size, 0)
		label.ImageRectSize = Vector2.new(-crop.size, crop.size)
	end
end

-- Head and shoulders of a unit, or its element for units without art. `look` mirrors it.
function Icons.setPortrait(label: ImageLabel, defId: string, element: string, look: number, skin: Sprites.Skin?)
	setHead(label, defId, element, look, false, skin)
end

-- Just the face, for small spaces.
function Icons.setFace(label: ImageLabel, defId: string, element: string, look: number)
	setHead(label, defId, element, look, true)
end

-- Backdrop that makes a move icon pop, tinted with the unit's own colours.
function Icons.backdrop(defId: string, element: string): Color3
	local style = Theme.style(defId, element)
	return Theme.PANEL_LOW:Lerp(style.main, 0.25)
end

return Icons
