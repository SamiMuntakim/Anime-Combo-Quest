--!strict
-- Duskveil Village at night: a bamboo gate at the bottom, tiled roofs in the
-- mist, and the keep on the hill under a big moon.

local Paint = require("../../../UI/Paint")
local Pen = require("./Pen")

local rgb, pack = Color3.fromRGB, Paint.pack

local W, H = 294, 168

local LAMP = rgb(255, 208, 112)

local function night(canvas: Paint.Canvas)
	Pen.sky(canvas, 0, 96, { rgb(18, 16, 58), rgb(44, 34, 104), rgb(92, 56, 146), rgb(150, 92, 176) })
	for i = 0, 46 do
		Paint.set(canvas, (i * 67 + 11) % W, (i * i * 5 + i * 13) % 60, pack(rgb(206, 196, 255)))
	end
	Pen.disc(canvas, 196, 56, 27, pack(rgb(244, 236, 255)), pack(rgb(150, 116, 206)))
	local crater = pack(rgb(214, 200, 238))
	for _, spot in { { 186, 48, 8, 5 }, { 204, 62, 10, 6 }, { 192, 70, 5, 3 } } do
		Paint.rect(canvas, spot[1], spot[2], spot[3], spot[4], crater)
		Paint.rect(canvas, spot[1] + 1, spot[2] - 1, spot[3] - 2, spot[4] + 2, crater)
	end
	Pen.land(canvas, H, pack(rgb(58, 42, 116)), pack(rgb(84, 62, 150)), function(x)
		return 78 - math.abs((x + 20) % 92 - 46) * 0.45 + Pen.wave(x, 6) * 0.6
	end)
end

local function hill(canvas: Paint.Canvas)
	local soil, moss, lit = pack(rgb(38, 32, 84)), pack(rgb(42, 74, 98)), pack(rgb(96, 142, 140))
	for x = 0, 164 do
		local top = if x < 126 then 45 + Pen.wave(x, 2) * 0.6 else 45 + (x - 126) * 1.5 + Pen.wave(x, 2)
		local from = math.floor(top)
		Paint.rect(canvas, x, from, 1, 110 - from, soil)
		Paint.rect(canvas, x, from, 1, 7 + x % 4, moss)
		Paint.rect(canvas, x, from, 1, 1, lit)
	end
	-- Lord Umbra's keep: three roofs, each smaller than the last.
	local roof, edge = rgb(74, 48, 128), pack(rgb(178, 140, 236))
	local y = 46
	for floor = 0, 2 do
		local wide = 34 - floor * 9
		local x = 65 - wide // 2
		Pen.house(canvas, x, y, wide, 11, { wall = rgb(52, 40, 88), roof = roof, window = LAMP }, true)
		Paint.rect(canvas, x + 3, y - 15, wide - 6, 1, edge)
		y -= 15
	end
	Paint.rect(canvas, 64, y - 6, 2, 6, edge)
end

local function mist(canvas: Paint.Canvas, y: number, tall: number, color: number)
	for row = 0, tall - 1 do
		local strength = 1 - math.abs(row / tall * 2 - 1)
		for x = 0, W - 1 do
			if Paint.dither(x // 2, y + row, strength * 0.7 + Pen.wave(x + row * 7, 4) * 0.03) then
				Paint.set(canvas, x, y + row, color)
			end
		end
	end
end

local function bamboo(canvas: Paint.Canvas, x: number, foot: number, tall: number)
	local stem, ring, leaf = pack(rgb(56, 122, 112)), pack(rgb(28, 70, 82)), pack(rgb(98, 178, 134))
	Paint.rect(canvas, x, foot - tall, 3, tall, stem)
	for y = foot - tall, foot, 8 do
		Paint.rect(canvas, x, y, 3, 1, ring)
	end
	for i = 0, 3 do
		local side = if i % 2 == 0 then 1 else -1
		for step = 0, 5 do
			Paint.rect(canvas, x + 1 + side * (2 + step), foot - tall + i * 6 + step // 2, 1, 2, leaf)
		end
	end
end

local function gate(canvas: Paint.Canvas)
	local wood, dark, trim = pack(rgb(120, 62, 116)), pack(rgb(64, 32, 80)), pack(rgb(206, 128, 172))
	for _, x in { 3, 48 } do
		Paint.rect(canvas, x, 100, 6, 46, wood)
		Paint.rect(canvas, x + 4, 100, 2, 46, dark)
	end
	Paint.rect(canvas, 0, 106, 58, 4, wood)
	for row = 0, 6 do
		Paint.rect(canvas, -4 + row, 100 - row, 66 - row * 2, 1, if row == 6 then trim else dark)
	end
	-- Two paper lamps without any sign on them.
	for _, x in { 14, 38 } do
		Paint.rect(canvas, x, 110, 7, 9, pack(LAMP))
		Paint.rect(canvas, x + 2, 111, 3, 7, pack(rgb(255, 246, 206)))
		Paint.rect(canvas, x + 1, 109, 5, 1, dark)
		Paint.rect(canvas, x + 1, 119, 5, 1, dark)
	end
end

return function(canvas: Paint.Canvas)
	night(canvas)
	hill(canvas)
	mist(canvas, 60, 18, pack(rgb(132, 96, 176)))
	-- The village street.
	local street, lit = pack(rgb(62, 52, 108)), pack(rgb(120, 104, 168))
	for i, x in { 0, 36, 72, 118, 154, 200 } do
		local look = {
			wall = if i % 2 == 0 then rgb(98, 78, 132) else rgb(82, 66, 122),
			roof = if i % 3 == 0 then rgb(48, 104, 126) else rgb(72, 58, 142),
			window = LAMP,
		}
		Pen.house(canvas, x + 4, 82, 24 + i % 3 * 4, 13 + i % 2 * 3, look, true)
	end
	Pen.land(canvas, 112, street, lit, function(x)
		return 81 + Pen.wave(x, 1) * 0.3
	end)
	for i = 0, 34 do
		Paint.rect(canvas, i * 37 % W, 86 + i * 11 % 14, 6, 2, lit)
	end
	mist(canvas, 98, 16, pack(rgb(94, 74, 150)))
	-- The clearing in front of the gate.
	local ground, light, dot = pack(rgb(34, 66, 92)), pack(rgb(86, 146, 134)), pack(rgb(24, 46, 74))
	Pen.land(canvas, H, ground, light, function(x)
		return 116 + Pen.wave(x, 5) * 0.7
	end)
	for y = 124, H - 1 do
		for x = 0, W - 1 do
			if Paint.halftone(x, y, (y - 122) / 70, 6) then
				Paint.set(canvas, x, y, dot)
			end
		end
	end
	Pen.land(canvas, 122, street, lit, function(x)
		return if x > 244 and x < 280 then 94 else nil
	end)
	for i = 0, 11 do
		bamboo(canvas, 70 + i * 15 + i * 7 % 5, 124 + i % 3 * 2, 22 + i * 5 % 9)
	end
	for i = 0, 2 do
		bamboo(canvas, 281 + i * 5, 150, 46 - i * 6)
	end
	gate(canvas)
	-- Fireflies.
	for i = 0, 17 do
		local x, y = (i * 53 + 40) % W, 104 + i * 19 % 56
		Paint.rect(canvas, x, y, 2, 2, pack(rgb(226, 255, 150)))
	end
end
