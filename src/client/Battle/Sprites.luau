--!strict
-- Loads generated sprite sheets (SpriteData/<defId>) into EditableImages, so art
-- can be previewed in Studio without uploading anything. Once sheets are
-- uploaded, only this module changes: `content` becomes the asset id.
--
-- Two formats: a single module with one sheet of generic poses, or a folder
-- from tools/sprites/import_character.py with Body and Effects sheets plus a
-- clip for each of the unit's moves.

local AssetService = game:GetService("AssetService")

local Manifests = require("./Manifests")
local MoveClip = require("./MoveClip")

export type EffectAnim = { start: number, count: number, ms: number, loop: boolean }

export type Sheet = {
	content: any,
	whiteContent: any, -- same frames as a white silhouette, for hit flashes
	cell: number,
	columns: number,
	feetY: number, -- feet line inside a cell, in pixels
	displaySize: number, -- on-screen cell size in reference-canvas pixels
	bodyHeight: number?, -- standing height on the canvas
	poses: { [string]: MoveClip.Clip },
	moves: { [string]: MoveClip.Clip }, -- by kit slot; empty for generic sheets
	effects: { [string]: EffectAnim },
	effectContent: any,
	effectColumns: number,
}

-- A skin that shifts the palette (Data/Cosmetics Recolor). `key` names it in the cache.
export type Skin = {
	key: string,
	recolor: { hue: number, saturation: number, value: number, keepSkin: boolean },
}

local Sprites = {}

local cache: { [string]: Sheet | false } = {} -- by sheet, or "sheet#skin"

-- Peach to brown, plus the rosy shade some units have on the dark side of a face
-- or arm. Hair and clothes in these hues are more saturated.
local function isSkinTone(hue: number, saturation: number, value: number): boolean
	return (hue <= 40 or hue >= 340) and saturation >= 0.25 and saturation <= 0.76 and value >= 0.45
end

-- The same palette with its hue, saturation and brightness shifted.
local function shifted(palette: { [string]: { number } }, recolor: any): { [string]: { number } }
	local out = {}
	for key, rgb in palette do
		local h, s, v = Color3.fromRGB(rgb[1], rgb[2], rgb[3]):ToHSV()
		if recolor.keepSkin and isSkinTone(h * 360, s, v) then
			out[key] = rgb
			continue
		end
		local color = Color3.fromHSV(
			(h + recolor.hue / 360) % 1,
			math.clamp(s * recolor.saturation, 0, 1),
			math.clamp(v * recolor.value, 0, 1)
		)
		out[key] = { math.round(color.R * 255), math.round(color.G * 255), math.round(color.B * 255) }
	end
	return out
end

-- Pixels are run-length encoded as "<count><palette letter>" pairs.
-- Letters missing from the palette (Z) are transparent.
local function decode(data: any, withWhite: boolean): (buffer, buffer?)
	local size = data.width * data.height * 4
	local color = buffer.create(size)
	local white = if withWhite then buffer.create(size) else nil
	local packed = {}
	for key, rgb in data.palette do
		packed[key] = rgb[1] + rgb[2] * 0x100 + rgb[3] * 0x10000 + 0xFF000000
	end
	local at = 0
	for run, key in string.gmatch(data.pixels, "(%d+)(%a)") do
		local count = tonumber(run) :: number
		local value = packed[key]
		if value then
			for i = at, at + (count - 1) * 4, 4 do
				buffer.writeu32(color, i, value)
			end
			if white then
				buffer.fill(white, at, 255, count * 4)
			end
		end
		at += count * 4
	end
	return color, white
end

-- Roblox gives nothing, or an error, once a device's image memory is used up.
local function newImage(data: any): any
	local ok, image = pcall(function()
		return AssetService:CreateEditableImage({ Size = Vector2.new(data.width, data.height) })
	end)
	return if ok then image else nil
end

local function fill(image: any, data: any, pixels: buffer): any
	image:WritePixelsBuffer(Vector2.zero, Vector2.new(data.width, data.height), pixels)
	return Content.fromObject(image)
end

local function toContent(data: any, pixels: buffer): any
	return fill(assert(newImage(data), "no image memory left"), data, pixels)
end

-- One generated sheet as image content (the icon sheet uses this too).
function Sprites.image(data: any): any
	return toContent(data, (decode(data, false)))
end

-- Generic sheets give one speed per pose; clips give every frame a length.
local function toClip(pose: any): MoveClip.Clip
	if pose.frames then
		return pose
	end
	local frames: { MoveClip.ClipFrame } = {}
	for i = 1, pose.count do
		frames[i] = { ms = 1000 / pose.fps }
	end
	return { start = pose.start, loop = pose.loop, frames = frames, events = {} }
end

local function load(module: Instance): Sheet
	local data = (require :: any)(module)
	local bodyModule, effectsModule = module:FindFirstChild("Body"), module:FindFirstChild("Effects")
	local body = if bodyModule then (require :: any)(bodyModule) else data
	local color, white = decode(body, true)
	local poses = {}
	for name, pose in data.poses do
		poses[name] = toClip(pose)
	end
	local effectContent, effectColumns = nil, 1
	if effectsModule then
		local effects = (require :: any)(effectsModule)
		effectContent = toContent(effects, (decode(effects, false)))
		effectColumns = effects.width // data.cell
	end
	return {
		content = toContent(body, color),
		whiteContent = toContent(body, white :: buffer),
		cell = data.cell,
		columns = body.width // data.cell,
		feetY = data.feetY,
		displaySize = data.displaySize,
		bodyHeight = data.bodyHeight,
		poses = poses,
		moves = data.moves or {},
		effects = data.effects or {},
		effectContent = effectContent,
		effectColumns = effectColumns,
	}
end

local function moduleOf(sheetId: string): Instance?
	local folder = script.Parent:FindFirstChild("SpriteData")
	return if folder then folder:FindFirstChild(sheetId) else nil
end

local function getSheet(sheetId: string): Sheet?
	local cached = cache[sheetId]
	if cached ~= nil then
		return cached or nil
	end
	cache[sheetId] = false
	local module = moduleOf(sheetId)
	if not module then
		return nil
	end
	local ok, result = pcall(load, module)
	if not ok then
		warn(`sprite sheet {sheetId} failed to load, using placeholder: {result}`)
		return nil
	end
	cache[sheetId] = result
	return result
end

-- Each recolour is a whole sheet (3.5 MB), so only the latest few are kept.
-- One that is still on screen stays alive until its last label is gone.
local MAX_SKINS = 16
local recent: { string } = {} -- skin keys, oldest first

local function keep(key: string)
	local at = table.find(recent, key)
	if at then
		table.remove(recent, at)
	end
	table.insert(recent, key)
	if #recent > MAX_SKINS then
		cache[table.remove(recent, 1) :: string] = nil
	end
end

-- A recoloured body on the unit's own sheet; hit flash and effects are shared.
-- Without image memory the unit shows its own colours.
local function getSkin(sheetId: string, skin: Skin): Sheet?
	local base = getSheet(sheetId)
	if not base then
		return nil
	end
	local key = `{sheetId}#{skin.key}`
	if cache[key] == nil then
		local module = moduleOf(sheetId) :: Instance
		local body = module:FindFirstChild("Body")
		local source = (require :: any)(if body then body else module)
		local image = newImage(source)
		if not image then
			return base
		end
		local data: any = table.clone(source)
		data.palette = shifted(data.palette, skin.recolor)
		local sheet = table.clone(base)
		sheet.content = fill(image, data, (decode(data, false)))
		cache[key] = sheet
	end
	keep(key)
	return cache[key] or nil
end

-- A borrowed sheet: the mob's art in other colours. Mobs know one or two moves,
-- so their attack stands in for the rest.
local borrowed: { [string]: Sheet } = {}

local function getBorrowed(defId: string, manifest: Manifests.Manifest): Sheet?
	local sheet = getSkin(manifest.sheet, { key = "as_" .. defId, recolor = manifest.recolor })
	if not sheet then
		return nil
	end
	local known = borrowed[defId]
	if known and known.content == sheet.content then
		return known
	end
	local copy = table.clone(sheet)
	copy.moves = {}
	for _, slot in { "ATTACK", "SKILL", "ULT", "CHASE" } do
		copy.moves[slot] = sheet.moves[slot] or sheet.moves.ATTACK
	end
	borrowed[defId] = copy
	return copy
end

-- `skin` is optional and only changes the body's colours. A unit without its own
-- art comes back in borrowed art (Manifests).
function Sprites.get(defId: string, skin: Skin?): Sheet?
	local manifest = Manifests.borrowed(defId)
	if manifest then
		return getBorrowed(defId, manifest)
	end
	local sheetId = Manifests.sheetOf(defId)
	return if skin then getSkin(sheetId, skin) else getSheet(sheetId)
end

-- Shows one cell of a sheet. Art faces right; a negative width mirrors it.
function Sprites.show(label: ImageLabel, index: number, cell: number, columns: number, look: number)
	local x, y = index % columns * cell, index // columns * cell
	label.ImageRectOffset = Vector2.new(if look > 0 then x else x + cell, y)
	label.ImageRectSize = Vector2.new(cell * look, cell)
end

return Sprites
