--!strict
-- Redwake Harbor at sunset: piers at the bottom, the market street half way, and
-- the captain's fort on the cliff.

local Paint = require("../../../UI/Paint")
local Pen = require("./Pen")

local rgb, pack = Color3.fromRGB, Paint.pack

local W, H = 294, 168

local function sea(canvas: Paint.Canvas)
	Pen.sky(canvas, 0, 58, { rgb(88, 52, 140), rgb(196, 80, 140), rgb(255, 146, 106), rgb(255, 212, 130) })
	Pen.disc(canvas, 206, 50, 19, pack(rgb(255, 244, 186)), pack(rgb(255, 214, 140)))
	local cloud = pack(rgb(255, 198, 176))
	Pen.cloud(canvas, 118, 14, 44, cloud)
	Pen.cloud(canvas, 238, 40, 50, cloud)
	Pen.sky(canvas, 58, 118, { rgb(232, 118, 122), rgb(120, 78, 158), rgb(44, 66, 140), rgb(30, 60, 124) })
	local glint, dark = pack(rgb(255, 224, 150)), pack(rgb(76, 60, 140))
	for y = 60, 92, 2 do
		local reach = 6 + (y - 58) * 0.7
		local shift = y * 13 % 9 - 4
		Paint.rect(canvas, math.floor(206 - reach + shift), y, math.floor(reach * 2 - y % 5), 1, glint)
		Paint.rect(canvas, y * 41 % W, y, 14, 1, dark)
		Paint.rect(canvas, y * 67 % W, y + 1, 9, 1, dark)
	end
end

-- The Redwake flagship, red sails up.
local function ship(canvas: Paint.Canvas, x: number, y: number)
	local hull, trim = pack(rgb(66, 30, 52)), pack(rgb(214, 150, 74))
	local sail, fold, mast = pack(rgb(206, 48, 62)), pack(rgb(146, 26, 58)), pack(rgb(46, 24, 40))
	for row = 0, 10 do
		Paint.rect(canvas, x + row, y + row, 66 - row * 2 + (10 - row) // 3, 1, hull)
	end
	Paint.rect(canvas, x, y - 3, 12, 4, hull)
	Paint.rect(canvas, x + 1, y + 2, 64, 1, trim)
	for i = 0, 5 do
		Paint.rect(canvas, x + 10 + i * 9, y + 5, 3, 2, trim)
	end
	for _, part in { { 16, 30, 20 }, { 34, 36, 24 }, { 52, 26, 16 } } do
		local cx, tall, wide = x + part[1], part[2], part[3]
		Paint.rect(canvas, cx, y - tall, 2, tall, mast)
		for row = 0, tall - 10 do
			local belly = math.floor(math.sin(row / (tall - 10) * math.pi) * 3)
			Paint.rect(canvas, cx - wide // 2, y - tall + 4 + row, wide + belly, 1, if row % 9 > 6 then fold else sail)
		end
		Paint.rect(canvas, cx + 2, y - tall - 3, 7, 3, sail)
	end
end

local function cliff(canvas: Paint.Canvas)
	local rock, dark, light = pack(rgb(112, 66, 104)), pack(rgb(78, 44, 86)), pack(rgb(158, 96, 116))
	local grass, blade = pack(rgb(74, 132, 96)), pack(rgb(140, 190, 104))
	for x = 0, 152 do
		local top = if x < 128 then 44 + Pen.wave(x, 3) * 0.7 else 44 + (x - 128) * 1.9 + Pen.wave(x, 3)
		for y = math.floor(top), 104 do
			local crack = (x + math.floor(Pen.wave(y, 1) * 2)) % 19
			Paint.set(canvas, x, y, if crack < 2 then dark elseif crack < 4 then light else rock)
		end
		if x < 130 then
			Paint.rect(canvas, x, math.floor(top), 1, 6 + x % 5 // 2, grass)
			Paint.rect(canvas, x, math.floor(top), 1, 2, blade)
		end
	end
	-- The fort, and its flag.
	local wall, brick, lamp = pack(rgb(140, 96, 116)), pack(rgb(98, 60, 94)), pack(rgb(255, 220, 120))
	Paint.rect(canvas, 46, 20, 34, 26, wall)
	Paint.rect(canvas, 74, 20, 6, 26, brick)
	for i = 0, 3 do
		Paint.rect(canvas, 45 + i * 10, 15, 6, 6, wall)
	end
	Paint.rect(canvas, 58, 32, 10, 14, brick)
	Paint.rect(canvas, 60, 35, 6, 11, lamp)
	for _, x in { 50, 71 } do
		Paint.rect(canvas, x, 26, 3, 5, lamp)
	end
	Paint.rect(canvas, 62, 1, 2, 15, brick)
	for row = 0, 8 do
		Paint.rect(canvas, 64, 2 + row, 14 - math.abs(row - 4), 1, pack(rgb(206, 48, 62)))
	end
end

-- Planks from side to side on posts in the water.
local function pier(canvas: Paint.Canvas, y: number, deep: number)
	local plank, gap, edge = pack(rgb(176, 112, 74)), pack(rgb(118, 68, 58)), pack(rgb(232, 170, 104))
	local post = pack(rgb(74, 40, 52))
	Paint.rect(canvas, 0, y, W, deep, plank)
	for row = y + 4, y + deep - 1, 5 do
		Paint.rect(canvas, 0, row, W, 1, gap)
	end
	for i = 0, W // 7 do
		Paint.rect(canvas, i * 23 % W, y + 1 + i % (deep // 5) * 5, 1, 4, gap)
	end
	Paint.rect(canvas, 0, y, W, 2, edge)
	Paint.rect(canvas, 0, y + deep, W, 3, post)
	for x = 8, W, 26 do
		Paint.rect(canvas, x, y + deep, 5, 9, post)
	end
end

local function stall(canvas: Paint.Canvas, x: number, foot: number, color: Color3)
	local cloth, white, pole = pack(color), pack(rgb(255, 238, 214)), pack(rgb(84, 46, 54))
	Paint.rect(canvas, x + 1, foot - 14, 2, 14, pole)
	Paint.rect(canvas, x + 23, foot - 14, 2, 14, pole)
	Paint.rect(canvas, x + 2, foot - 6, 22, 6, pack(rgb(146, 84, 60)))
	for i = 0, 4 do
		Paint.rect(canvas, x + 4 + i * 4, foot - 8, 3, 2, if i % 2 == 0 then pack(rgb(255, 176, 74)) else cloth)
	end
	for i = 0, 25 do
		Paint.rect(
			canvas,
			x + i,
			foot - 20 + (if i % 4 == 0 then 1 else 0),
			1,
			7,
			if i // 4 % 2 == 0 then cloth else white
		)
	end
end

local function barrel(canvas: Paint.Canvas, x: number, y: number)
	Paint.rect(canvas, x, y - 9, 8, 9, pack(rgb(134, 74, 52)))
	Paint.rect(canvas, x + 1, y - 10, 6, 1, pack(rgb(186, 118, 74)))
	Paint.rect(canvas, x, y - 7, 8, 1, pack(rgb(70, 40, 52)))
	Paint.rect(canvas, x, y - 3, 8, 1, pack(rgb(70, 40, 52)))
end

return function(canvas: Paint.Canvas)
	sea(canvas)
	ship(canvas, 176, 66)
	cliff(canvas)
	pier(canvas, 80, 18)
	for i, x in { 2, 34, 124, 156, 188 } do
		if i < 3 then
			local look = {
				wall = rgb(206, 156, 128),
				roof = if i == 1 then rgb(70, 92, 160) else rgb(168, 56, 74),
				window = rgb(255, 226, 130),
			}
			Pen.house(canvas, x, 80, 26, 15, look, false)
		else
			stall(canvas, x, 80, if i == 4 then rgb(64, 150, 170) else rgb(214, 66, 74))
		end
	end
	local foam, water = pack(rgb(150, 200, 232)), pack(rgb(24, 48, 108))
	Paint.rect(canvas, 0, 110, W, 10, water)
	for x = 0, W - 1, 11 do
		Paint.rect(canvas, x + x % 7, 112 + x % 3 * 2, 6, 1, foam)
	end
	-- Steps down from the street to the pier, under the mid-boss.
	Paint.rect(canvas, 246, 96, 32, 26, pack(rgb(146, 88, 66)))
	for y = 98, 120, 4 do
		Paint.rect(canvas, 246, y, 32, 2, pack(rgb(214, 146, 92)))
	end
	pier(canvas, 119, 34)
	Paint.rect(canvas, 0, 156, W, H - 156, water)
	for x = 3, W - 1, 13 do
		Paint.rect(canvas, x, 160 + x % 4, 7, 1, foam)
	end
	barrel(canvas, 6, 118)
	barrel(canvas, 13, 121)
	barrel(canvas, 120, 119)
	barrel(canvas, 280, 153)
end
