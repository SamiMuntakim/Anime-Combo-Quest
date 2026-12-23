--!strict
-- Capeline City at noon: a plaza with a donut truck at the bottom, a shopping
-- street with capes drying over it, and the hero school on its hill.

local Paint = require("../../../UI/Paint")
local Pen = require("./Pen")

local rgb, pack = Color3.fromRGB, Paint.pack

local W, H = 294, 168

local WHITE = pack(rgb(250, 246, 232))
local GLASS = rgb(96, 150, 190)

local function day(canvas: Paint.Canvas)
	Pen.sky(canvas, 0, 84, { rgb(52, 126, 204), rgb(92, 166, 226), rgb(150, 206, 236), rgb(206, 232, 232) })
	Pen.disc(canvas, 252, 40, 14, pack(rgb(255, 236, 150)), pack(rgb(214, 232, 214)))
	for _, spot in { { 118, 12, 42 }, { 160, 47, 34 }, { 226, 60, 46 }, { 8, 16, 34 } } do
		Pen.cloud(canvas, spot[1], spot[2] + 1, spot[3], pack(rgb(176, 214, 234)))
		Pen.cloud(canvas, spot[1], spot[2], spot[3], WHITE)
	end
	-- Towers in the haze.
	for i = 0, 15 do
		local x, wide = 122 + i * 11, 9 + i * 5 % 4
		local tall = 14 + i * i * 7 % 21
		local wall = if i % 2 == 0 then rgb(122, 174, 212) else rgb(138, 188, 218)
		Paint.rect(canvas, x, 82 - tall, wide, tall, pack(wall))
		Paint.rect(canvas, x, 82 - tall, 1, tall, pack(rgb(176, 214, 230)))
		for y = 82 - tall + 3, 78, 4 do
			for at = x + 2, x + wide - 3, 3 do
				if (at * 3 + y) % 5 > 1 then
					Paint.set(canvas, at, y, pack(rgb(192, 224, 234)))
				end
			end
		end
	end
end

local function school(canvas: Paint.Canvas)
	local soil, grass, lit = pack(rgb(92, 142, 104)), pack(rgb(104, 172, 104)), pack(rgb(168, 212, 124))
	for x = 0, 172 do
		local top = if x < 122 then 45 + Pen.wave(x, 2) * 0.5 else 45 + (x - 122) * 1.1 + Pen.wave(x, 2) * 0.5
		local from = math.floor(top)
		Paint.rect(canvas, x, from, 1, 110 - from, grass)
		Paint.rect(canvas, x, from, 1, 1, lit)
		if x % 9 < 3 then
			Paint.rect(canvas, x, from + 9 + x * 7 % 13, 1, 1, soil)
		end
	end
	-- White walls, a blue dome and a red cape for a flag.
	local wall, shade, stone = pack(rgb(240, 230, 208)), pack(rgb(196, 182, 174)), pack(rgb(214, 126, 104))
	Paint.rect(canvas, 42, 27, 48, 19, wall)
	Paint.rect(canvas, 86, 27, 4, 19, shade)
	Paint.rect(canvas, 41, 25, 50, 2, stone)
	for x = 46, 82, 6 do
		if x < 58 or x > 72 then
			Paint.rect(canvas, x, 30, 3, 4, pack(GLASS))
			Paint.rect(canvas, x, 37, 3, 5, pack(GLASS))
		end
	end
	local dome, shine = pack(rgb(78, 142, 206)), pack(rgb(154, 206, 236))
	for row = 0, 7 do
		local half = math.floor(math.sqrt(64 - (8 - row) ^ 2) + 0.5) + 1
		Paint.rect(canvas, 66 - half, 13 + row, half * 2, 1, dome)
		Paint.rect(canvas, 66 - half + 2, 13 + row, 2, 1, shine)
	end
	Paint.rect(canvas, 57, 21, 18, 25, wall)
	Paint.rect(canvas, 56, 20, 20, 2, stone)
	for _, x in { 59, 64, 71 } do
		Paint.rect(canvas, x, 24, 1, 22, shade)
	end
	Paint.rect(canvas, 65, 37, 5, 9, pack(rgb(140, 78, 84)))
	Paint.rect(canvas, 66, 4, 1, 9, pack(rgb(92, 84, 104)))
	Paint.rect(canvas, 67, 4, 9, 4, pack(rgb(222, 78, 74)))
	Paint.rect(canvas, 74, 6, 5, 3, pack(rgb(184, 54, 66)))
end

local function tree(canvas: Paint.Canvas, x: number, foot: number, size: number)
	local leaf, light, dark = pack(rgb(70, 142, 94)), pack(rgb(134, 196, 108)), pack(rgb(44, 102, 84))
	Paint.rect(canvas, x - 1, foot - size, 2, size, pack(rgb(126, 88, 72)))
	for y = -size, size do
		for at = -size, size do
			if at * at + y * y <= size * size then
				local lit = (at + size // 3) ^ 2 + (y + size // 3) ^ 2 < (size * 0.55) ^ 2
				local low = at + y > size * 0.75
				Paint.set(canvas, x + at, foot - size - size // 2 + y, if lit then light elseif low then dark else leaf)
			end
		end
	end
end

local CAPES = {
	{ rgb(222, 78, 74), rgb(172, 48, 64) },
	{ rgb(248, 200, 82), rgb(214, 154, 62) },
	{ rgb(70, 124, 214), rgb(46, 86, 168) },
	{ rgb(154, 106, 200), rgb(112, 72, 160) },
	{ rgb(240, 136, 160), rgb(204, 96, 130) },
	{ rgb(76, 172, 140), rgb(48, 128, 112) },
}

-- Capes on a line that sags in the middle.
local function washing(canvas: Paint.Canvas, x0: number, x1: number, y: number, sag: number, seed: number)
	local function at(x: number): number
		return math.floor(y + sag * math.sin((x - x0) / (x1 - x0) * math.pi))
	end
	for x = x0, x1 do
		Paint.set(canvas, x, at(x), pack(rgb(84, 78, 104)))
	end
	local n = seed
	for x = x0 + 5, x1 - 11, 13 do
		n += 1
		local look = CAPES[n % #CAPES + 1]
		local base, fold = pack(look[1]), pack(look[2])
		local top, tall = at(x + 3) + 1, 9 + n % 3
		for row = 0, tall - 1 do
			local out = row * 2 // tall
			local swing = if row > tall // 2 then 1 else 0
			Paint.rect(canvas, x + 1 - out + swing, top + row, 5 + out * 2, 1, base)
			Paint.set(canvas, x + 2 + swing, top + row, fold)
			Paint.set(canvas, x + 5 + swing, top + row, fold)
		end
		Paint.rect(canvas, x + 1, top, 5, 1, fold)
	end
end

local function street(canvas: Paint.Canvas)
	local walls = {
		rgb(244, 208, 142),
		rgb(236, 158, 138),
		rgb(172, 206, 204),
		rgb(240, 226, 196),
		rgb(214, 160, 178),
		rgb(160, 190, 222),
	}
	local roofs = { rgb(204, 92, 80), rgb(84, 122, 172), rgb(96, 154, 124) }
	for i, x in { 176, 204, 232, 262 } do
		local look = { wall = walls[i % #walls + 1], roof = roofs[i % 3 + 1], window = GLASS }
		Pen.house(canvas, x, 82, 24, 15 + i * 5 % 7, look, false)
	end
	-- The road of stages 5 to 8, with a kerb and a shadow under the houses.
	local road, light, dark = pack(rgb(150, 156, 180)), pack(rgb(214, 212, 216)), pack(rgb(128, 132, 160))
	Pen.land(canvas, 114, road, light, function(x)
		return 81 + Pen.wave(x, 1) * 0.25
	end)
	for x = 6, W, 22 do
		Paint.rect(canvas, x, 98, 11, 2, pack(rgb(184, 188, 202)))
	end
	for i = 0, 30 do
		Paint.rect(canvas, i * 41 % W, 88 + i * 13 % 20, 3, 1, dark)
	end
end

local function plaza(canvas: Paint.Canvas)
	local stone, line, light = pack(rgb(222, 200, 172)), pack(rgb(200, 174, 152)), pack(rgb(248, 234, 204))
	Pen.land(canvas, H, stone, light, function(x)
		return 113 + math.sin(x * 0.03) * 1.5
	end)
	for row = 0, 5 do
		local y = 119 + row * 7 + row * row // 2
		Paint.rect(canvas, 0, y, W, 1, line)
		for x = (row % 2) * 12, W, 24 + row * 2 do
			Paint.rect(canvas, x, y, 1, 7 + row, line)
		end
	end
	for y = 146, H - 1 do
		for x = 0, W - 1 do
			if Paint.halftone(x, y, (y - 144) / 60, 6) then
				Paint.set(canvas, x, y, line)
			end
		end
	end
end

local function truck(canvas: Paint.Canvas, x: number, foot: number)
	local pink, deep, cream = pack(rgb(244, 148, 172)), pack(rgb(204, 98, 134)), WHITE
	local ink = pack(rgb(70, 62, 92))
	Paint.rect(canvas, x + 1, foot - 1, 42, 3, pack(rgb(176, 150, 140)))
	Paint.rect(canvas, x, foot - 21, 31, 18, pink)
	Paint.rect(canvas, x + 31, foot - 16, 8, 13, pink)
	Paint.rect(canvas, x + 39, foot - 10, 3, 7, pink)
	Paint.rect(canvas, x, foot - 7, 42, 3, cream)
	Paint.rect(canvas, x, foot - 4, 42, 1, deep)
	Paint.rect(canvas, x + 33, foot - 14, 5, 5, pack(rgb(168, 216, 236)))
	Paint.rect(canvas, x + 4, foot - 17, 22, 9, ink)
	for i = 0, 10 do
		Paint.rect(
			canvas,
			x + 3 + i * 2 + i // 5,
			foot - 18,
			2,
			3,
			if i % 2 == 0 then pack(rgb(222, 78, 74)) else cream
		)
	end
	for i, color in { rgb(240, 136, 160), rgb(248, 200, 82), rgb(168, 104, 78), rgb(250, 246, 232) } do
		Paint.rect(canvas, x + 1 + i * 5, foot - 11, 3, 2, pack(color))
	end
	for _, wheel in { x + 6, x + 30 } do
		Paint.rect(canvas, wheel, foot - 6, 7, 6, ink)
		Paint.rect(canvas, wheel + 2, foot - 4, 3, 2, pack(rgb(198, 200, 212)))
	end
	-- One enormous donut on the roof.
	for y = -8, 8 do
		for at = -8, 8 do
			local far = math.sqrt(at * at + y * y)
			if far >= 2.6 and far <= 8.2 then
				local rim = far > 7 or far < 3.4
				Paint.set(canvas, x + 15 + at, foot - 30 + y, if rim then pack(rgb(214, 152, 92)) else pink)
			end
		end
	end
	for i, color in { rgb(250, 246, 232), rgb(70, 124, 214), rgb(248, 200, 82), rgb(76, 172, 140), rgb(250, 246, 232) } do
		local turn = i * 1.26
		Paint.rect(
			canvas,
			x + 15 + math.floor(math.cos(turn) * 5.2),
			foot - 30 + math.floor(math.sin(turn) * 5.2),
			2,
			1,
			pack(color)
		)
	end
end

-- Number One, on a poster as everywhere in town.
local function poster(canvas: Paint.Canvas, x: number, y: number)
	local ink = pack(rgb(70, 62, 92))
	Paint.rect(canvas, x + 5, y + 20, 2, 12, ink)
	Paint.rect(canvas, x + 23, y + 20, 2, 12, ink)
	Paint.rect(canvas, x - 1, y - 1, 32, 23, ink)
	Paint.rect(canvas, x, y, 30, 21, pack(rgb(98, 180, 230)))
	Paint.rect(canvas, x + 3, y + 16, 14, 5, pack(rgb(58, 100, 186)))
	Paint.rect(canvas, x + 1, y + 17, 3, 4, pack(rgb(222, 78, 74)))
	Paint.rect(canvas, x + 16, y + 17, 3, 4, pack(rgb(222, 78, 74)))
	Paint.rect(canvas, x + 6, y + 5, 8, 11, pack(rgb(240, 188, 148)))
	Paint.rect(canvas, x + 5, y + 2, 10, 4, WHITE)
	Paint.rect(canvas, x + 8, y + 1, 4, 1, WHITE)
	Paint.rect(canvas, x + 6, y + 8, 8, 2, pack(rgb(58, 100, 186)))
	Paint.rect(canvas, x + 7, y + 12, 6, 2, WHITE)
	local gold = pack(rgb(255, 214, 84))
	Paint.rect(canvas, x + 23, y + 4, 3, 13, gold)
	Paint.rect(canvas, x + 21, y + 6, 2, 2, gold)
	Paint.rect(canvas, x + 21, y + 15, 7, 2, gold)
end

return function(canvas: Paint.Canvas)
	day(canvas)
	school(canvas)
	for _, spot in { { 8, 47, 5 }, { 132, 60, 6 }, { 146, 74, 6 }, { 16, 80, 6 }, { 58, 79, 5 }, { 118, 78, 5 } } do
		tree(canvas, spot[1], spot[2], spot[3])
	end
	street(canvas)
	washing(canvas, 176, 292, 58, 5, 0)
	plaza(canvas)
	washing(canvas, 112, 190, 100, 3, 3)
	tree(canvas, 60, 122, 6)
	tree(canvas, 176, 121, 6)
	truck(canvas, 243, 165)
	poster(canvas, 3, 86)
end
