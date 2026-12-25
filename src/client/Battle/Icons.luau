--!strict
-- Pixel icons for the HUD: drawn glyphs (statuses, combo states, elements), small
-- versions of them, and icons from the units' own sprites (moves, portraits). The
-- data comes from tools/ui/draw_icons.py. Moves use individual FX crops up to
-- 200 px, scaled to fit the card. Glyphs and minis keep their pixel grid.

local IconData = require("./IconData")
local Manifests = require("./Manifests")
local Sprites = require("./Sprites")
local Theme = require("./Theme")

type Crop = { x: number, y: number, size: number }

local Icons = {}

-- Units without their own effect art use icons the game already has: a glyph, or
-- another unit's move (a file in MoveIcons).
Icons.BORROWED = {
	iron_monk = {
		ATTACK = "FIST",
		SKILL = "SHIELD",
		ULT = "WATER",
		CHASE = "orange_fox_ninja_PASSIVE", -- the ground bursting
		PASSIVE = "DEFENSE_UP",
	},
	gale_ronin = {
		ATTACK = "lightning_avenger_ATTACK", -- a crescent slash
		SKILL = "WIND",
		ULT = "yellow_flash_CHASE", -- a whirl
		CHASE = "tidebreaker_PASSIVE", -- a green rising arc
		PASSIVE = "MARK",
	},
	venom_shade = {
		ATTACK = "shrine_tyrant_ATTACK", -- a thin streak
		SKILL = "SILENCE",
		ULT = "DARK",
		CHASE = "crimson_crow_ATTACK", -- a kunai
		PASSIVE = "POISON",
	},
	lotus_sage = {
		ATTACK = "PALM",
		SKILL = "BLOOM",
		ULT = "jade_empress_SKILL", -- a white flower in green light
		CHASE = "yellow_flash_ULT", -- a burst of light
		PASSIVE = "REGEN",
	},
	cherry_blossom_medic = { ATTACK = "FIST", SKILL = "PALM", ULT = "QUAKE", CHASE = "UPPERCUT", PASSIVE = "BLOOM" },
} :: { [string]: { [string]: string } }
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
	local folder = script.Parent:FindFirstChild("MoveIcons")
	local borrowed = if Icons.BORROWED[defId] then Icons.BORROWED[defId][slot] else nil
	local module = if folder then folder:FindFirstChild(borrowed or `{Manifests.artOf(defId)}_{slot}`) else nil
	if module then
		local icon = (require :: any)(module)
		local content, ready = Sprites.shared(icon)
		if ready then
			label.Visible = true
			label.ResampleMode = Enum.ResamplerMode.Default
			setCrop(label, content, { x = 0, y = 0, size = icon.cell })
			return
		end
	end
	label.ResampleMode = Enum.ResamplerMode.Pixelated
	local glyphs = IconData.glyphs :: { [string]: number }
	Icons.setGlyph(label, if borrowed and glyphs[borrowed] then borrowed else GENERIC[slot])
end

type Portrait = { x: number, y: number, size: number, faceX: number, faceY: number, faceSize: number? }

local function headOf(defId: string, skin: Sprites.Skin?): (Sprites.Head?, Portrait?)
	local at = (IconData.portraits :: { [string]: Portrait })[Manifests.sheetOf(defId)]
	return if at then Sprites.head(defId, { x = at.x, y = at.y, size = at.size }, skin) else nil, at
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
	local head, at = headOf(defId, skin)
	if not at or not head then
		Icons.setGlyph(label, element)
		return
	end
	local crop: Crop = if close
		then { x = at.faceX - at.x, y = at.faceY - at.y, size = at.faceSize or FACE }
		else { x = 0, y = 0, size = at.size }
	label.Visible = true
	setCrop(label, head.content, crop)
	Sprites.setResample(label, head)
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
