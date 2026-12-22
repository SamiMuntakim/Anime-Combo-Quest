--!strict
-- The Great Noodle War: one street cut in half between two rival stalls, red
-- against teal, with a giant steaming bowl in the middle.

local Brush = require("./Brush")
local Paint = require("../Paint")

local rgb, pack = Color3.fromRGB, Paint.pack

local FLOOR = 268

-- Where the slash between the two sides runs.
local function middle(y: number): number
	return 366 - y // 2
end

local function stall(canvas: Paint.Canvas, x: number, width: number, main: Color3, sign: Color3)
	local top = 138
	local dark, wood, beam = pack(rgb(58, 22, 30)), pack(rgb(140, 78, 44)), pack(rgb(96, 48, 32))
	local glow, warm = pack(rgb(255, 220, 130)), pack(rgb(255, 172, 80))
	local cream = pack(rgb(255, 240, 214))
	-- The lit inside, shelves of bowls, posts and a counter.
	Paint.rect(canvas, x, top, width, FLOOR - top, dark)
	Paint.rect(canvas, x + 6, top + 20, width - 12, 62, warm)
	Paint.rect(canvas, x + 6, top + 20, width - 12, 26, glow)
	for shelf = 0, 1 do
		Paint.rect(canvas, x + 6, top + 46 + shelf * 20, width - 12, 3, beam)
		for i = 0, width // 18 - 2 do
			local bx = x + 14 + i * 18
			Paint.rect(canvas, bx, top + 40 + shelf * 20, 11, 3, pack(if i % 2 == 0 then main else sign))
			Paint.rect(canvas, bx + 2, top + 43 + shelf * 20, 7, 3, pack(if i % 2 == 0 then main else sign))
		end
	end
	Paint.rect(canvas, x - 4, FLOOR - 46, width + 8, 46, wood)
	Paint.rect(canvas, x - 4, FLOOR - 46, width + 8, 4, pack(rgb(214, 140, 80)))
	for i = 1, width // 16 do
		Paint.rect(canvas, x - 4 + i * 16, FLOOR - 40, 1, 40, beam)
	end
	Paint.rect(canvas, x, top, 5, FLOOR - top, beam)
	Paint.rect(canvas, x + width - 5, top, 5, FLOOR - top, beam)
	-- Striped awning with a scalloped edge.
	for column = 0, width + 27 do
		local ax = x - 14 + column
		local stripe = column // 14 % 2 == 0
		local drop = if column % 14 < 2 or column % 14 > 11 then 0 else 4
		Paint.rect(canvas, ax, top - 14, 1, 30 + drop, if stripe then pack(main) else cream)
		Paint.rect(canvas, ax, top - 14, 1, 3, pack(main:Lerp(Color3.new(1, 1, 1), 0.4)))
		Paint.rect(canvas, ax, top + 14 + drop, 1, 2, dark)
	end
	-- The sign: a bowl on a board.
	local sx = x + width // 2
	Paint.rect(canvas, sx - 34, top - 58, 68, 42, dark)
	Paint.rect(canvas, sx - 31, top - 55, 62, 36, pack(sign))
	Paint.rect(canvas, sx - 18, top - 40, 36, 4, cream)
	for i = 0, 11 do
		local half = 18 - i * i // 11
		Paint.rect(canvas, sx - half, top - 36 + i, half * 2, 1, cream)
	end
	Paint.rect(canvas, sx - 14, top - 43, 28, 3, glow)
	Paint.rect(canvas, sx + 4, top - 53, 2, 13, dark)
	Paint.rect(canvas, sx + 9, top - 53, 2, 13, dark)
end

return function(canvas: Paint.Canvas)
	Brush.sky(canvas, 0, FLOOR, { rgb(92, 18, 40), rgb(180, 40, 40), rgb(244, 112, 48), rgb(255, 184, 92) })
	-- The rival's half, in teal.
	local cool = Paint.new(Brush.W, Brush.H)
	Brush.sky(cool, 0, FLOOR, { rgb(10, 34, 66), rgb(14, 76, 104), rgb(30, 142, 142), rgb(140, 214, 170) })
	local ink, spark = pack(rgb(40, 12, 30)), pack(rgb(255, 246, 200))
	for y = 0, FLOOR - 1 do
		local edge = middle(y)
		for x = edge, Brush.W - 1 do
			Paint.set(canvas, x, y, Paint.get(cool, x, y))
		end
		Paint.rect(canvas, edge - 5, y, 3, 1, ink)
		Paint.rect(canvas, edge - 2, y, 5, 1, spark)
		Paint.rect(canvas, edge + 3, y, 3, 1, ink)
	end
	-- Speed lines rush at each other.
	for i = 0, 15 do
		local y = 20 + i * 15 % 118
		local long = 30 + i * 37 % 70
		local left = i % 2 == 0
		local x = if left then middle(y) - 24 - long - i * 13 % 90 else middle(y) + 24 + i * 17 % 90
		Paint.rect(canvas, x, y, long, 2, pack(if left then rgb(255, 160, 84) else rgb(110, 214, 196)))
	end

	stall(canvas, 64, 156, rgb(214, 48, 44), rgb(130, 26, 40))
	stall(canvas, 428, 156, rgb(28, 132, 142), rgb(16, 66, 96))

	-- The street.
	Brush.sky(canvas, FLOOR, Brush.H, { rgb(126, 62, 52), rgb(84, 36, 46), rgb(52, 22, 38) })
	Paint.rect(canvas, 0, FLOOR, Brush.W, 2, pack(rgb(255, 196, 120)))
	for row = 0, 5 do
		local y = FLOOR + 6 + row * (row + 7) * 2
		Paint.rect(canvas, 0, y, Brush.W, 1, pack(rgb(70, 28, 40)))
		for i = 0, 16 do
			Paint.rect(canvas, i * 42 + row % 2 * 21, y, 1, 14 + row * 4, pack(rgb(70, 28, 40)))
		end
	end

	-- The big pot of the last battle, behind everyone.
	local cx, rim = 324, 196
	local bowl, light, soup = pack(rgb(176, 32, 44)), pack(rgb(236, 82, 70)), pack(rgb(255, 196, 96))
	local cream = pack(rgb(255, 238, 206))
	for i = 0, 63 do
		local half = math.floor(76 * math.sqrt(1 - (i / 70) ^ 2))
		Paint.rect(canvas, cx - half - 2, rim + i, half * 2 + 4, 1, ink)
		Paint.rect(canvas, cx - half, rim + i, half * 2, 1, bowl)
		Paint.rect(canvas, cx - half, rim + i, 10, 1, light)
	end
	Paint.rect(canvas, cx - 74, rim + 14, 148, 4, cream)
	for i = 0, 9 do
		Paint.rect(canvas, cx - 70 + i * 15, rim + 24, 8, 8, cream)
		Paint.rect(canvas, cx - 68 + i * 15, rim + 26, 4, 4, bowl)
	end
	Paint.rect(canvas, cx - 84, rim - 6, 168, 8, ink)
	Paint.rect(canvas, cx - 82, rim - 4, 164, 5, cream)
	for x = -70, 69 do
		local wave = math.floor(math.sin(x / 6) * 3 + math.sin(x / 17) * 4)
		Paint.rect(canvas, cx + x, rim - 14 - wave, 1, 9 + wave, soup)
		Paint.rect(canvas, cx + x, rim - 14 - wave, 1, 2, cream)
	end
	for _, egg in { { -30, 13 }, { 26, 11 } } do
		Brush.disc(canvas, cx + egg[1], rim - 14, egg[2], cream)
		Brush.disc(canvas, cx + egg[1], rim - 14, egg[2] // 2, pack(rgb(255, 150, 40)))
	end
	for side = -1, 1, 2 do
		for i = 0, 70 do
			Paint.rect(canvas, cx + side * (18 + i // 3) - 2, rim - 16 - i, 5, 1, pack(rgb(110, 48, 34)))
			Paint.rect(canvas, cx + side * (18 + i // 3) - 1, rim - 16 - i, 2, 1, pack(rgb(214, 132, 78)))
		end
	end
end
