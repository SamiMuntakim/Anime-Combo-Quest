--!strict
-- Loads generated sprite sheets (SpriteData/<defId>) into EditableImages, so art
-- can be previewed in Studio without uploading anything. Once sheets are
-- uploaded, only this module changes: `content` becomes the asset id.

local AssetService = game:GetService("AssetService")

export type PoseAnim = { start: number, count: number, fps: number, loop: boolean }

export type Sheet = {
	content: any,
	whiteContent: any, -- same frames as a white silhouette, for hit flashes
	cell: number,
	columns: number,
	feetY: number, -- feet line inside a cell, in pixels
	displaySize: number, -- on-screen cell size in reference-canvas pixels
	poses: { [string]: PoseAnim },
}

local Sprites = {}

local cache: { [string]: Sheet | false } = {}

-- Pixels are run-length encoded as "<count><palette letter>" pairs.
local function decode(data: any): (buffer, buffer)
	local pixels = data.width * data.height
	local color, white = buffer.create(pixels * 4), buffer.create(pixels * 4)
	local at = 0
	for count, key in string.gmatch(data.pixels, "(%d+)(%a)") do
		local rgb = data.palette[key]
		for _ = 1, tonumber(count) :: number do
			if rgb then
				buffer.writeu8(color, at, rgb[1])
				buffer.writeu8(color, at + 1, rgb[2])
				buffer.writeu8(color, at + 2, rgb[3])
				buffer.writeu8(color, at + 3, 255)
				buffer.writeu32(white, at, 0xFFFFFFFF)
			end
			at += 4
		end
	end
	return color, white
end

local function toContent(data: any, pixels: buffer): any
	local size = Vector2.new(data.width, data.height)
	local image = AssetService:CreateEditableImage({ Size = size })
	image:WritePixelsBuffer(Vector2.zero, size, pixels)
	return Content.fromObject(image)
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
	local ok, result = pcall(function(): Sheet
		local data = (require :: any)(module)
		local color, white = decode(data)
		return {
			content = toContent(data, color),
			whiteContent = toContent(data, white),
			cell = data.cell,
			columns = data.width // data.cell,
			feetY = data.feetY,
			displaySize = data.displaySize,
			poses = data.poses,
		}
	end)
	if not ok then
		warn(`sprite sheet {defId} failed to load, using placeholder: {result}`)
		return nil
	end
	cache[defId] = result
	return result
end

return Sprites
