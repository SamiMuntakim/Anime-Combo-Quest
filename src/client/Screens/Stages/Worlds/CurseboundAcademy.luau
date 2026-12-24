--!strict
-- Cursebound Academy at dusk: the big city below, a path with plain wooden gates
-- up the wooded hill, and the school with its clock tower at the top.

local Paint = require("../../../UI/Paint")
local Pen = require("./Pen")

local rgb, pack = Color3.fromRGB, Paint.pack

local W, H = 294, 168

local LAMP = rgb(255, 214, 134)
local INK = pack(rgb(26, 18, 52))

local function dusk(canvas: Paint.Canvas)
	Pen.sky(canvas, 0, 100, { rgb(26, 20, 66), rgb(62, 42, 116), rgb(124, 72, 146), rgb(206, 128, 156) })
	for i = 0, 34 do
		Paint.set(canvas, (i * 71 + 17) % W, (i * i * 3 + i * 17) % 40, pack(rgb(214, 200, 250)))
	end
	Pen.disc(canvas, 236, 74, 21, pack(rgb(255, 222, 168)), pack(rgb(226, 150, 150)))
	Pen.cloud(canvas, 196, 48, 44, pack(rgb(146, 92, 164)))
	Pen.cloud(canvas, 250, 58, 36, pack(rgb(178, 110, 164)))
	Pen.cloud(canvas, 120, 34, 34, pack(rgb(92, 60, 140)))
end

-- Rows of towers, small and far, with their first lights on.
local function city(canvas: Paint.Canvas)
	local rows = {
		{ base = 96, tall = 26, wide = 9, color = pack(rgb(130, 82, 146)), light = pack(rgb(190, 130, 160)) },
		{ base = 104, tall = 22, wide = 11, color = pack(rgb(86, 58, 124)), light = pack(rgb(255, 206, 134)) },
		{ base = 114, tall = 18, wide = 13, color = pack(rgb(52, 40, 94)), light = pack(rgb(128, 214, 200)) },
	}
	for n, row in rows do
		local i = 0
		for x = 126 - n * 4, W, row.wide do
			i += 1
			local high = 6 + (i * 37 + n * 11) % row.tall
			Paint.rect(canvas, x, row.base - high, row.wide - 1, high + 30, row.color)
			for y = row.base - high + 2, row.base, 4 do
				for at = x + 2, x + row.wide - 4, 3 do
					if (at * 7 + y * 13 + i) % 5 < 2 then
						Paint.set(canvas, at, y, row.light)
					end
				end
			end
		end
	end
end

local function cedar(canvas: Paint.Canvas, x: number, foot: number, tall: number, near: boolean)
	local dark = pack(if near then rgb(18, 40, 62) else rgb(34, 58, 88))
	local leaf = pack(if near then rgb(30, 74, 88) else rgb(50, 84, 112))
	local lit = pack(if near then rgb(78, 148, 140) else rgb(92, 130, 146))
	Paint.rect(canvas, x, foot - 4, 2, 4, INK)
	for row = 0, tall - 4 do
		-- Tiers: each hangs over the one below it.
		local along = row / tall
		local half = math.floor(1 + along * tall * 0.2 + row % 6 * 0.5)
		local y = foot - tall + row
		Paint.rect(canvas, x - half, y, half + 1, 1, dark)
		Paint.rect(canvas, x + 1, y, half, 1, leaf)
		if row % 6 == 5 then
			Paint.rect(canvas, x + 1, y, half, 1, lit)
		end
	end
end

local function hill(canvas: Paint.Canvas)
	local soil, grass = pack(rgb(38, 46, 84)), pack(rgb(82, 122, 134))
	Pen.land(canvas, 124, soil, grass, function(x)
		if x > 236 then
			return nil
		end
		return (if x < 146 then 69 else 69 + (x - 146) * 0.55) + Pen.wave(x, 3) * 0.5
	end)
	for i = 0, 9 do
		cedar(canvas, 140 + i * 10, 72 + i * 5, 26 - i % 3 * 5, false)
	end
end

local function school(canvas: Paint.Canvas)
	local wall, shade, trim = rgb(92, 76, 134), pack(rgb(58, 46, 96)), pack(rgb(150, 134, 186))
	local roof, tile = pack(rgb(48, 96, 114)), pack(rgb(126, 186, 180))
	Paint.rect(canvas, 8, 46, 126, 26, pack(wall))
	Paint.rect(canvas, 130, 46, 4, 26, shade)
	for floor = 0, 1 do
		local y = 49 + floor * 11
		for i = 0, 14 do
			local on = (i * 5 + floor * 3) % 7 < 4
			Paint.rect(canvas, 11 + i * 8, y, 5, 6, pack(if on then LAMP else rgb(50, 50, 96)))
			Paint.rect(canvas, 13 + i * 8, y, 1, 6, shade)
		end
		Paint.rect(canvas, 8, y + 8, 126, 1, trim)
	end
	for row = 0, 7 do
		Paint.rect(canvas, 3 + row, 45 - row, 136 - row * 2, 1, if row == 7 then tile else roof)
	end
	-- The tower, a little too tall. Its clock looks out between two stones of the road.
	Paint.rect(canvas, 53, 24, 23, 48, pack(rgb(108, 90, 152)))
	Paint.rect(canvas, 73, 24, 3, 48, shade)
	for row = 0, 7 do
		Paint.rect(canvas, 47 + row * 2, 23 - row, 35 - row * 4, 1, if row == 0 then tile else roof)
	end
	for y = 26, 42 do
		for x = 55, 71 do
			local far = (x - 63) ^ 2 + (y - 34) ^ 2
			if far < 60 then
				Paint.set(canvas, x, y, if far < 44 then pack(rgb(255, 244, 210)) else INK)
			end
		end
	end
	Paint.rect(canvas, 63, 30, 1, 5, INK)
	Paint.rect(canvas, 63, 34, 5, 1, INK)
	Paint.rect(canvas, 57, 58, 13, 14, INK)
	Paint.rect(canvas, 58, 59, 5, 13, pack(rgb(150, 84, 96)))
	Paint.rect(canvas, 64, 59, 5, 13, pack(rgb(126, 68, 88)))
end

-- Two posts and two beams. Nothing hangs on it.
local function gate(canvas: Paint.Canvas, x: number, foot: number, wide: number, tall: number, thick: number)
	local wood, dark, lit = pack(rgb(172, 92, 92)), pack(rgb(104, 52, 76)), pack(rgb(236, 158, 126))
	for _, post in { x, x + wide - thick } do
		Paint.rect(canvas, post, foot - tall, thick, tall, wood)
		Paint.rect(canvas, post, foot - tall, 1, tall, dark)
		Paint.rect(canvas, post - 1, foot - 2, thick + 2, 2, INK)
	end
	Paint.rect(canvas, x - thick, foot - tall + thick * 2, wide + thick * 2, math.max(1, thick - 1), wood)
	Paint.rect(canvas, x - thick * 2, foot - tall - thick, wide + thick * 4, thick, wood)
	Paint.rect(canvas, x - thick * 2, foot - tall - thick, wide + thick * 4, 1, lit)
	Paint.rect(canvas, x - thick * 2 + 1, foot - tall, wide + thick * 4 - 2, 1, dark)
end

local function machine(canvas: Paint.Canvas, x: number, foot: number)
	Paint.rect(canvas, x - 1, foot - 24, 17, 25, INK)
	Paint.rect(canvas, x, foot - 23, 15, 22, pack(rgb(196, 74, 104)))
	Paint.rect(canvas, x + 2, foot - 21, 9, 12, pack(rgb(176, 240, 224)))
	for i = 0, 5 do
		if i ~= 3 then -- E4
			local can = if i % 2 == 0 then rgb(240, 160, 90) else rgb(112, 80, 170)
			Paint.rect(canvas, x + 3 + i % 3 * 3, foot - 19 + i // 3 * 5, 2, 3, pack(can))
		end
	end
	Paint.rect(canvas, x + 3, foot - 6, 7, 3, INK)
	Paint.rect(canvas, x + 12, foot - 14, 2, 3, pack(LAMP))
end

local function curse(canvas: Paint.Canvas, x: number, y: number, radius: number)
	for row = -radius, radius do
		local half = math.floor(math.sqrt(radius * radius - math.max(0, -row) ^ 2) + 0.5)
		Paint.rect(canvas, x - half, y + row, half * 2 + 1, 1, INK)
	end
	Paint.rect(canvas, x - radius + 1, y - radius // 2, 2, 2, pack(rgb(96, 70, 150)))
	local eye = pack(rgb(176, 240, 224))
	Paint.rect(canvas, x - 3, y, 2, 2, eye)
	Paint.rect(canvas, x + 2, y, 2, 2, eye)
	Paint.set(canvas, x - 2, y, INK)
	Paint.set(canvas, x + 2, y, INK)
end

return function(canvas: Paint.Canvas)
	dusk(canvas)
	city(canvas)
	hill(canvas)
	school(canvas)
	-- The way up: a pale path in steps, from the yard to the school's doors.
	local path, step = pack(rgb(150, 124, 164)), pack(rgb(104, 82, 134))
	for y = 72, 122 do
		local along = (y - 72) / 50
		local x = math.floor(60 + math.sin(along * 3.1) * 22)
		local wide = math.floor(7 + along * 12)
		Paint.rect(canvas, x, y, wide, 1, if y % 4 == 0 then step else path)
	end
	for i, spot in { { 10, 98 }, { 46, 94 }, { 54, 108 }, { 112, 96 }, { 134, 108 }, { 16, 114 }, { 154, 114 } } do
		cedar(canvas, spot[1], spot[2], 22 + i % 3 * 4, false)
	end
	-- The yard, where the road begins. Kept calm.
	local ground, light, dot = pack(rgb(58, 62, 106)), pack(rgb(124, 150, 168)), pack(rgb(44, 46, 88))
	Pen.land(canvas, H, ground, light, function(x)
		return 116 + Pen.wave(x, 5) * 0.6
	end)
	for y = 122, H - 1 do
		for x = 0, W - 1 do
			if Paint.halftone(x, y, (y - 120) / 80, 6) then
				Paint.set(canvas, x, y, dot)
			end
		end
	end
	for i, spot in { { 100, 120 }, { 196, 119 }, { 224, 122 }, { 238, 118 }, { 287, 124 } } do
		cedar(canvas, spot[1], spot[2], 28 + i % 2 * 8, true)
	end
	-- The road to the city goes through here.
	gate(canvas, 161, 112, 26, 43, 4)
	machine(canvas, 266, 162)
	curse(canvas, 116, 129, 5)
	curse(canvas, 128, 131, 3)
	curse(canvas, 236, 162, 4)
	-- Specks of ink, going up.
	for i = 0, 15 do
		Paint.rect(canvas, (i * 59 + 30) % W, 66 + i * 23 % 88, 2, 2, pack(rgb(140, 214, 204)))
	end
end
