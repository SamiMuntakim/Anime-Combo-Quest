--!strict
-- The mountain behind the chapter 1 map: meadow and gate at the foot, forest
-- half way, snow at the top. Painted once.

local Paint = require("../../UI/Paint")

local Landscape = {}

Landscape.SIZE = Vector2.new(588, 336) -- canvas pixels

local W, H = 294, 168 -- art pixels
local rgb, pack = Color3.fromRGB, Paint.pack

local PEAK = Vector2.new(98, 5)

local function wave(x: number, seed: number): number
	return math.sin(x * 0.21 + seed) * 2.4 + math.sin(x * 0.53 + seed * 2.3) * 1.6 + math.sin(x * 0.087 + seed) * 3
end

local function mountainTop(x: number): number
	local away = x - PEAK.X
	local slope = if away < 0 then -away * 0.36 else away * 0.4
	return math.floor(PEAK.Y + slope + math.abs(wave(x, 1)) * math.min(1, math.abs(away) / 14))
end

local function sky(canvas: Paint.Canvas)
	local colors = { rgb(74, 58, 150), rgb(150, 76, 166), rgb(238, 118, 138), rgb(255, 190, 122) }
	for y = 0, 119 do
		local at = y / 120 * (#colors - 1) * 3
		local band = math.floor(at)
		local mix = math.max(0, (at - band - 0.5) / 0.5)
		local function tone(step: number): number
			local along = math.min(step / 3, #colors - 1.001)
			local i = math.floor(along)
			return pack(colors[i + 1]:Lerp(colors[i + 2], along - i))
		end
		local a, b = tone(band), tone(band + 1)
		for x = 0, W - 1 do
			Paint.set(canvas, x, y, if Paint.dither(x, y, mix) then b else a)
		end
	end
	local sun, glow = pack(rgb(255, 240, 176)), pack(rgb(255, 206, 140))
	for y = 26, 104 do
		for x = 196, 274 do
			local far = math.sqrt((x - 235) ^ 2 + (y - 65) ^ 2)
			if far < 27 then
				Paint.set(canvas, x, y, sun)
			elseif far < 39 and Paint.halftone(x, y, (39 - far) / 12 * 0.9, 6) then
				Paint.set(canvas, x, y, glow)
			end
		end
	end
end

local function cloud(canvas: Paint.Canvas, x: number, y: number, wide: number)
	local color = pack(rgb(255, 214, 196))
	Paint.rect(canvas, x, y, wide, 3, color)
	Paint.rect(canvas, x + 6, y - 3, wide - 18, 3, color)
	Paint.rect(canvas, x + 12, y + 3, wide - 14, 2, color)
end

local function mountain(canvas: Paint.Canvas)
	local far = pack(rgb(128, 74, 150))
	for x = 0, W - 1 do
		local top = math.floor(78 - (x - 150) * 0.12 + wave(x, 4) * 1.6)
		Paint.rect(canvas, x, top, 1, H - top, far)
	end
	local lit, dark = pack(rgb(104, 84, 168)), pack(rgb(66, 50, 124))
	local snow, shade = pack(rgb(236, 244, 255)), pack(rgb(160, 178, 232))
	local edge = pack(rgb(42, 32, 84))
	for x = 0, W - 1 do
		local top = mountainTop(x)
		for y = top, H - 1 do
			-- A zigzag spine splits the sunny side from the shaded one.
			local spine = PEAK.X + (y - PEAK.Y) * 0.3 + math.abs((y * 0.9) % 18 - 9) * 1.3
			local sunny = x > spine
			local frozen = y < 50 + wave(x, 7) * 2.4 - math.abs(x - PEAK.X) * 0.1
			local color = if frozen then (if sunny then snow else shade) elseif sunny then lit else dark
			if not frozen and Paint.dither(x, y, 0.16) and (x + y * 2) % 7 < 2 then
				color = if sunny then dark else edge
			end
			Paint.set(canvas, x, y, if y == top then edge else color)
		end
	end
end

local function pine(canvas: Paint.Canvas, x: number, foot: number, tall: number, color: number, light: number)
	for row = 0, tall - 1 do
		local half = math.floor(row % 5 * 0.6 + row / tall * 4)
		Paint.rect(canvas, x - half, foot - tall + row, half * 2 + 1, 1, color)
		Paint.set(canvas, x + half, foot - tall + row, light)
	end
	Paint.rect(canvas, x, foot, 1, 2, color)
end

local function forest(canvas: Paint.Canvas)
	local ground, tree, light = pack(rgb(40, 74, 108)), pack(rgb(26, 50, 88)), pack(rgb(76, 128, 142))
	for x = 0, W - 1 do
		local top = math.floor(98 + wave(x, 2) * 1.4 - x * 0.03)
		Paint.rect(canvas, x, top, 1, H - top, ground)
	end
	for i = 0, 27 do
		local x = 4 + i * 11 + (i * 7) % 5
		pine(canvas, x, math.floor(103 + wave(x, 2) * 1.4 - x * 0.03) + i % 3 * 3, 13 + (i * 5) % 7, tree, light)
	end
end

local function meadow(canvas: Paint.Canvas)
	local grass, dark, light = pack(rgb(48, 128, 104)), pack(rgb(34, 98, 96)), pack(rgb(108, 184, 116))
	for x = 0, W - 1 do
		local top = math.floor(118 + wave(x, 5))
		Paint.rect(canvas, x, top, 1, H - top, grass)
		Paint.rect(canvas, x, top, 1, 2, light)
		for y = top + 8, H - 1 do
			if Paint.halftone(x, y, (y - top - 8) / 60, 6) then
				Paint.set(canvas, x, y, dark)
			end
		end
	end
	-- A red gate where the road starts.
	local red, deep = pack(rgb(206, 58, 74)), pack(rgb(128, 26, 58))
	for _, x in { 2, 48 } do
		Paint.rect(canvas, x, 104, 5, 40, red)
		Paint.rect(canvas, x + 4, 104, 1, 40, deep)
	end
	Paint.rect(canvas, 0, 108, 56, 4, red)
	Paint.rect(canvas, 0, 112, 56, 1, deep)
	Paint.rect(canvas, 0, 97, 61, 5, red)
	Paint.rect(canvas, 0, 102, 61, 2, deep)
end

local function frame(canvas: Paint.Canvas)
	local ink, rim = pack(rgb(18, 14, 34)), pack(rgb(255, 214, 70))
	for layer, color in { ink, rim, ink } do
		local i = layer - 1
		Paint.rect(canvas, i, i, W - i * 2, 1, color)
		Paint.rect(canvas, i, H - 1 - i, W - i * 2, 1, color)
		Paint.rect(canvas, i, i, 1, H - i * 2, color)
		Paint.rect(canvas, W - 1 - i, i, 1, H - i * 2, color)
	end
end

function Landscape.draw(parent: Instance, position: UDim2)
	local label = Instance.new("ImageLabel")
	label.Name = "Landscape"
	label.BorderSizePixel = 0
	label.Position = position
	label.ResampleMode = Enum.ResamplerMode.Pixelated
	label.Size = UDim2.fromOffset(Landscape.SIZE.X, Landscape.SIZE.Y)
	label.ZIndex = 0
	Paint.apply(
		label,
		Paint.picture("map:1", W, H, function(canvas)
			sky(canvas)
			cloud(canvas, 176, 22, 46)
			cloud(canvas, 236, 92, 50)
			cloud(canvas, 8, 14, 38)
			mountain(canvas)
			forest(canvas)
			meadow(canvas)
			frame(canvas)
		end),
		rgb(66, 50, 124)
	)
	label.Parent = parent
end

return Landscape
