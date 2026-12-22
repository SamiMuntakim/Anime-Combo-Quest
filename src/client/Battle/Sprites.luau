--!strict
-- Loads generated sprite sheets (SpriteData/<defId>) into EditableImages, so art
-- can be previewed in Studio without uploading anything. Once sheets are
-- uploaded, only this module changes: `content` becomes the asset id.
--
-- Two formats: a single module with one sheet of generic poses, or a folder
-- from tools/sprites/import_character.py with Body and Effects sheets plus a
-- clip for each of the unit's moves.

local AssetService = game:GetService("AssetService")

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

local Sprites = {}

local cache: { [string]: Sheet | false } = {}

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

local function toContent(data: any, pixels: buffer): any
	local size = Vector2.new(data.width, data.height)
	local image = AssetService:CreateEditableImage({ Size = size })
	image:WritePixelsBuffer(Vector2.zero, size, pixels)
	return Content.fromObject(image)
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

function Sprites.get(defId: string): Sheet?
	local cached = cache[defId]
	if cached ~= nil then
		return cached or nil
	end
	cache[defId] = false
	local folder = script.Parent:FindFirstChild("SpriteData")
	local module = folder and folder:FindFirstChild(defId)
	if not module then
		return nil
	end
	local ok, result = pcall(load, module)
	if not ok then
		warn(`sprite sheet {defId} failed to load, using placeholder: {result}`)
		return nil
	end
	cache[defId] = result
	return result
end

-- Shows one cell of a sheet. Art faces right; a negative width mirrors it.
function Sprites.show(label: ImageLabel, index: number, cell: number, columns: number, look: number)
	local x, y = index % columns * cell, index // columns * cell
	label.ImageRectOffset = Vector2.new(if look > 0 then x else x + cell, y)
	label.ImageRectSize = Vector2.new(cell * look, cell)
end

return Sprites
