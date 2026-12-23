--!strict
-- Midnight Masquerade: a crooked mansion with every light on, a moon that wears
-- a mask too, and pumpkins that are very pleased to see you.

local Brush = require("./Brush")
local Paint = require("../Paint")

local rgb, pack = Color3.fromRGB, Paint.pack
local GROUND = 266

local function pumpkin(canvas: Paint.Canvas, x: number, base: number, size: number)
	local rim, body, rib = pack(rgb(84, 28, 40)), pack(rgb(244, 124, 40)), pack(rgb(206, 84, 34))
	local glow = pack(rgb(255, 236, 120))
	local tall = size * 3 // 4
	for dy = 0, tall * 2 do
		local a = dy / tall - 1
		local half = math.floor(size * math.sqrt(math.max(0, 1 - a * a * 0.95)))
		Paint.rect(canvas, x - half - 1, base - tall * 2 + dy, half * 2 + 3, 1, rim)
		for dx = -half, half do
			local lobe = math.abs(math.sin((dx / math.max(half, 1)) * 5.2))
			Paint.set(canvas, x + dx, base - tall * 2 + dy, if lobe < 0.22 then rib else body)
		end
	end
	Paint.rect(canvas, x - 2, base - tall * 2 - size // 3, 5, size // 3 + 2, pack(rgb(86, 118, 62)))
	local eye = size // 3
	for side = -1, 1, 2 do
		local ex, ey = x + side * size // 2, base - tall - eye // 2
		Brush.poly(canvas, { ex - eye // 2, ey + eye // 2, ex, ey - eye // 2, ex + eye // 2, ey + eye // 2 }, glow)
	end
	for i = -4, 4 do
		local w = math.max(2, size // 7)
		local drop = 4 - math.abs(i)
		Paint.rect(canvas, x + i * w - w // 2, base - tall * 2 // 3 + drop * size // 26 + i % 2 * 2, w, size // 5, glow)
	end
end

local function wing(
	canvas: Paint.Canvas,
	x: number,
	base: number,
	w: number,
	h: number,
	wall: number,
	roof: number,
	lamp: number
)
	Paint.rect(canvas, x, base - h, w, h, wall)
	Brush.poly(
		canvas,
		{ x - 9, base - h, x + w // 2 - 4, base - h - w, x + w // 2 + 4, base - h - w, x + w + 9, base - h },
		roof
	)
	Paint.rect(canvas, x + w // 2 - 1, base - h - w - 14, 2, 14, roof)
	Brush.poly( -- a little flag
		canvas,
		{ x + w // 2, base - h - w - 15, x + w // 2 + 13, base - h - w - 11, x + w // 2, base - h - w - 7 },
		roof
	)
	for row = 0, h // 32 - 1 do
		for i = 0, w // 20 - 1 do
			local wx, wy = x + 7 + i * 20, base - h + 10 + row * 32
			Paint.rect(canvas, wx, wy + 4, 9, 13, lamp)
			Paint.rect(canvas, wx + 1, wy + 2, 7, 2, lamp)
			Paint.rect(canvas, wx + 4, wy + 2, 1, 15, wall)
			Paint.rect(canvas, wx, wy + 9, 9, 1, wall)
			if (row * 3 + i * 5 + x) % 4 == 0 then -- a guest looks out
				Paint.rect(canvas, wx + 2, wy + 11, 5, 6, wall)
				Paint.rect(canvas, wx + 3, wy + 8, 3, 4, wall)
			end
		end
	end
end

local function bat(canvas: Paint.Canvas, x: number, y: number, size: number, color: number)
	for side = -1, 1, 2 do
		Brush.poly(canvas, {
			x,
			y + size // 3,
			x + side * size // 2,
			y - size // 2,
			x + side * size * 3 // 2,
			y,
			x + side * size,
			y + size // 6,
			x + side * size * 3 // 4,
			y + size // 2,
			x + side * size // 3,
			y + size // 3,
		}, color)
		Paint.rect(canvas, x + side * 3 - 1, y - size // 3 - 2, 2, 4, color)
	end
	Brush.disc(canvas, x, y, math.max(3, size // 3), color)
end

return function(canvas: Paint.Canvas)
	Brush.sky(canvas, 0, GROUND, { rgb(18, 10, 44), rgb(48, 22, 92), rgb(104, 42, 130), rgb(216, 96, 110) })
	Brush.stars(canvas, 60, 150, pack(rgb(230, 210, 255)))
	-- The moon and its mask.
	Brush.disc(canvas, 366, 134, 70, pack(rgb(255, 236, 178)), pack(rgb(146, 74, 146)))
	Brush.disc(canvas, 346, 176, 9, pack(rgb(240, 212, 148)))
	Brush.disc(canvas, 400, 170, 7, pack(rgb(240, 212, 148)))
	local mask, gem = pack(rgb(120, 34, 104)), pack(rgb(255, 190, 80))
	Brush.poly(canvas, { 302, 100, 366, 116, 430, 100, 426, 132, 396, 146, 366, 132, 336, 146, 306, 132 }, mask)
	for side = -1, 1, 2 do
		Brush.poly(
			canvas,
			{ 366 + side * 14, 126, 366 + side * 34, 114, 366 + side * 50, 120, 366 + side * 32, 134 },
			pack(rgb(255, 246, 214))
		)
		Brush.disc(canvas, 366 + side * 32, 124, 4, mask)
		Brush.poly(canvas, { 366 + side * 60, 104, 366 + side * 92, 66, 366 + side * 78, 112 }, mask)
	end
	Brush.disc(canvas, 366, 110, 5, gem)

	Brush.ridge(canvas, GROUND, pack(rgb(58, 26, 90)), function(x)
		return 40 + 20 * math.sin(x / 63 + 2) + 6 * math.sin(x / 19)
	end)
	local wall, roof, lamp = pack(rgb(34, 16, 60)), pack(rgb(20, 8, 42)), pack(rgb(255, 196, 88))
	wing(canvas, 196, GROUND, 48, 76, wall, roof, lamp)
	wing(canvas, 470, GROUND, 62, 90, wall, roof, lamp)
	wing(canvas, 100, GROUND, 62, 118, wall, roof, lamp)
	wing(canvas, 560, GROUND, 50, 140, wall, roof, lamp)
	Paint.rect(canvas, 236, GROUND - 40, 240, 40, wall)
	for i = 0, 10 do
		Paint.rect(canvas, 240 + i * 22, GROUND - 48, 12, 8, wall)
	end
	-- An open door with light falling out.
	Paint.rect(canvas, 340, GROUND - 34, 52, 34, lamp)
	Paint.rect(canvas, 346, GROUND - 40, 40, 6, lamp)
	Paint.rect(canvas, 365, GROUND - 38, 2, 38, wall)

	Paint.rect(canvas, 0, GROUND, Brush.W, Brush.H - GROUND, pack(rgb(40, 20, 62)))
	for y = GROUND, Brush.H - 1 do
		local half = 26 + (y - GROUND) * 2
		for x = 366 - half, 366 + half do
			if Paint.halftone(x, y, 1.15 - (y - GROUND) / 100, 5) then
				Paint.set(canvas, x, y, pack(rgb(204, 126, 82)))
			end
		end
	end
	for i = 0, 20 do -- a crooked fence
		local x = i * 33
		if math.abs(x - 366) > 60 then
			Paint.rect(canvas, x, GROUND - 14 - i % 3 * 3, 4, 28 + i % 3 * 3, roof)
			Paint.rect(canvas, x - 14, GROUND - 6, 33, 3, roof)
			Paint.rect(canvas, x + 1, GROUND - 18 - i % 3 * 3, 2, 4, roof)
		end
	end
	bat(canvas, 262, 92, 15, roof)
	bat(canvas, 470, 74, 19, roof)
	bat(canvas, 512, 134, 11, roof)
	bat(canvas, 220, 142, 10, roof)
	pumpkin(canvas, 288, 296, 24)
	pumpkin(canvas, 452, 300, 30)
	pumpkin(canvas, 148, 312, 26)
	pumpkin(canvas, 548, 320, 22)
end
