--!strict
-- Pixel art made in code: panels, slanted plates, card frames and backdrops.
-- Each picture is painted once and shared by everything that shows it. If the
-- device can't make images, `content` is nil and callers show a flat colour.

local AssetService = game:GetService("AssetService")

local Paint = {}

export type Canvas = { width: number, height: number, data: buffer }
export type Picture = { content: any?, width: number, height: number }

local cache: { [string]: Picture } = {}

function Paint.new(width: number, height: number): Canvas
	return { width = width, height = height, data = buffer.create(width * height * 4) }
end

local function pack(color: Color3): number
	return math.round(color.R * 255)
		+ math.round(color.G * 255) * 0x100
		+ math.round(color.B * 255) * 0x10000
		+ 0xFF000000
end
Paint.pack = pack

function Paint.set(canvas: Canvas, x: number, y: number, color: number)
	if x >= 0 and y >= 0 and x < canvas.width and y < canvas.height then
		buffer.writeu32(canvas.data, (y * canvas.width + x) * 4, color)
	end
end

function Paint.get(canvas: Canvas, x: number, y: number): number
	if x >= 0 and y >= 0 and x < canvas.width and y < canvas.height then
		return buffer.readu32(canvas.data, (y * canvas.width + x) * 4)
	end
	return 0
end

-- Repeats the first `done` pixels at `at` until `count` are filled. Much faster than
-- writing each one: a backdrop has 230,000 and is painted while the player waits.
local function spread(data: buffer, at: number, done: number, count: number)
	while done < count do
		local more = math.min(done, count - done)
		buffer.copy(data, at + done * 4, data, at, more * 4)
		done += more
	end
end

function Paint.rect(canvas: Canvas, x: number, y: number, w: number, h: number, color: number)
	local x0, x1 = math.max(x, 0), math.min(x + w, canvas.width)
	local data = canvas.data
	for row = math.max(y, 0), math.min(y + h, canvas.height) - 1 do
		local at = row * canvas.width
		local close = math.min(x0 + 8, x1)
		for column = x0, close - 1 do
			buffer.writeu32(data, (at + column) * 4, color)
		end
		if close < x1 then
			spread(data, (at + x0) * 4, close - x0, x1 - x0)
		end
	end
end

-- Dots that shrink from `from` (solid) to `to` (nothing), like a manga screen.
-- `strength(x, y)` is 0..1; returns whether this pixel is part of a dot.
function Paint.halftone(x: number, y: number, strength: number, cell: number): boolean
	local row = y // cell
	local dx = (x + (row % 2) * cell / 2) % cell - cell / 2 + 0.5
	local dy = y % cell - cell / 2 + 0.5
	return dx * dx + dy * dy < (strength * cell * 0.74) ^ 2
end

-- Ordered 4x4 dither: turns a smooth 0..1 value into clean pixel texture.
local BAYER = { 0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5 }
function Paint.dither(x: number, y: number, value: number): boolean
	return value * 16 > BAYER[y % 4 * 4 + x % 4 + 1] + 0.5
end

-- A whole row of one colour, with as much of a second one dithered in as `mix` says.
function Paint.blend(canvas: Canvas, y: number, color: number, second: number, mix: number)
	local at = y * canvas.width * 4
	for x = 0, math.min(4, canvas.width) - 1 do -- the pattern repeats every four pixels
		buffer.writeu32(canvas.data, at + x * 4, if Paint.dither(x, y, mix) then second else color)
	end
	spread(canvas.data, at, 4, canvas.width)
end

-- Runs `draw` the first time `key` is asked for.
function Paint.picture(key: string, width: number, height: number, draw: (Canvas) -> ()): Picture
	local found = cache[key]
	if found then
		return found
	end
	local canvas = Paint.new(width, height)
	draw(canvas)
	local size = Vector2.new(width, height)
	local ok, content = pcall(function(): any
		local image = AssetService:CreateEditableImage({ Size = size })
		image:WritePixelsBuffer(Vector2.zero, size, canvas.data)
		return Content.fromObject(image)
	end)
	local picture = { content = if ok then content else nil, width = width, height = height }
	cache[key] = picture
	return picture
end

-- Shows a picture on a label, with `fallback` behind it if there is none.
function Paint.apply(label: ImageLabel | ImageButton, picture: Picture, fallback: Color3)
	if picture.content then
		label.ImageContent = picture.content
		label.BackgroundTransparency = 1
	else
		label.BackgroundColor3 = fallback
		label.BackgroundTransparency = 0
	end
end

return Paint
