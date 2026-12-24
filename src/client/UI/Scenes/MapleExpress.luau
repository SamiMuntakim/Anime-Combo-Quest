--!strict
-- Maple Express: a small steam train on a tall stone bridge, over a valley where
-- every tree has turned red at once.

local Brush = require("./Brush")
local Paint = require("../Paint")

local rgb, pack = Color3.fromRGB, Paint.pack
local RAIL = 176

local function maple(canvas: Paint.Canvas, x: number, base: number, size: number, leaf: Color3)
	Paint.rect(canvas, x - size // 12, base - size // 2, math.max(2, size // 6), size // 2, pack(rgb(84, 44, 52)))
	local dark, light = pack(leaf:Lerp(rgb(90, 20, 50), 0.4)), pack(leaf:Lerp(rgb(255, 232, 150), 0.45))
	for pass, color in { dark, pack(leaf), light } do
		for i, puff in { { -0.32, 0.52 }, { 0.3, 0.5 }, { -0.05, 0.78 }, { 0.1, 0.45 } } do
			local r = math.floor(size * (0.3 - pass * 0.045))
			local cx, cy = math.floor(x + size * puff[1]) - pass * 2, math.floor(base - size * puff[2]) - pass * 2
			if pass < 3 then
				Brush.disc(canvas, cx, cy, math.max(2, r), color)
			else
				for k = 0, 5 do -- a few bright leaves
					Paint.rect(canvas, cx - r + (k * 7 + i * 3) % (r * 2 + 1), cy - r + k * 5 % (r + 1), 3, 2, color)
				end
			end
		end
	end
end

return function(canvas: Paint.Canvas)
	Brush.sky(canvas, 0, 260, { rgb(92, 128, 196), rgb(176, 178, 210), rgb(250, 206, 168), rgb(255, 232, 176) })
	Brush.disc(canvas, 452, 116, 38, pack(rgb(255, 246, 206)), pack(rgb(250, 214, 178)))
	Brush.cloud(canvas, 180, 96, 100, pack(rgb(255, 244, 232)), pack(rgb(222, 196, 208)))
	Brush.cloud(canvas, 584, 84, 80, pack(rgb(255, 244, 232)), pack(rgb(222, 196, 208)))
	Brush.ridge(canvas, 290, pack(rgb(170, 130, 168)), function(x)
		return 116 + 44 * math.sin(x / 96 + 4) + 12 * math.sin(x / 33)
	end)
	Brush.ridge(canvas, 300, pack(rgb(188, 92, 92)), function(x)
		return 92 + 24 * math.sin(x / 62 + 1) + 8 * math.sin(x / 17)
	end)
	for i = 0, 60 do
		local x = i * 47 % 640
		local y = 226 + i * 31 % 40
		local leaf = ({ rgb(214, 84, 62), rgb(238, 138, 62), rgb(198, 58, 66) })[i % 3 + 1]
		Brush.disc(canvas, x, y, 8 + i % 4 * 2, pack(leaf:Lerp(rgb(188, 110, 120), 0.4)))
	end
	Paint.rect(canvas, 0, 288, Brush.W, 40, pack(rgb(168, 74, 80)))
	-- The river far below.
	for y = 272, 326 do
		local mid = 372 + math.floor(math.sin(y / 11) * 14)
		local half = 8 + (y - 272)
		Paint.rect(
			canvas,
			mid - half,
			y,
			half * 2,
			1,
			pack(if y % 5 == 0 then rgb(226, 240, 246) else rgb(110, 166, 206))
		)
	end

	-- The bridge: round arches in pale stone.
	local stone, lit, dark = pack(rgb(196, 164, 156)), pack(rgb(236, 208, 186)), pack(rgb(134, 100, 118))
	for x = 0, Brush.W - 1 do
		local local_ = (x + 28) % 76 - 38
		local arch = if math.abs(local_) < 28 then math.sqrt(28 * 28 - local_ * local_) else -1
		local under = RAIL + 48 - math.floor(math.max(arch, 0))
		local pier = math.abs(local_) >= 28
		local bottom = if pier then 298 else under
		Paint.rect(canvas, x, RAIL + 6, 1, bottom - RAIL - 6, stone)
		if pier then
			Paint.rect(
				canvas,
				x,
				RAIL + 20,
				1,
				278 - RAIL,
				if local_ > 34 or local_ < 0 and local_ > -31 then dark else stone
			)
			if local_ > 27 and local_ < 31 then
				Paint.rect(canvas, x, RAIL + 20, 1, 278 - RAIL, lit)
			end
		else
			Paint.rect(canvas, x, under - 3, 1, 3, dark)
		end
		for y = RAIL + 14, bottom - 4, 10 do
			Paint.set(canvas, x, y, dark)
		end
	end
	Paint.rect(canvas, 0, RAIL + 2, Brush.W, 5, lit)
	Paint.rect(canvas, 0, RAIL + 7, Brush.W, 1, dark)
	Paint.rect(canvas, 0, RAIL, Brush.W, 2, pack(rgb(84, 56, 72)))

	-- The train: an engine that looks right, and three carriages.
	local red, wine, gold, ink, lamp =
		pack(rgb(196, 48, 56)),
		pack(rgb(132, 28, 52)),
		pack(rgb(250, 196, 92)),
		pack(rgb(46, 26, 48)),
		pack(rgb(255, 238, 168))
	for car = 0, 2 do
		local x = 176 + car * 74
		Paint.rect(canvas, x, RAIL - 36, 70, 30, ink)
		Paint.rect(canvas, x + 1, RAIL - 35, 68, 28, red)
		Paint.rect(canvas, x + 1, RAIL - 14, 68, 7, wine)
		Paint.rect(canvas, x + 1, RAIL - 16, 68, 2, gold)
		Paint.rect(canvas, x - 1, RAIL - 40, 72, 5, ink)
		Paint.rect(canvas, x + 2, RAIL - 41, 66, 2, wine)
		for i = 0, 3 do
			Paint.rect(canvas, x + 6 + i * 16, RAIL - 31, 11, 11, ink)
			Paint.rect(canvas, x + 7 + i * 16, RAIL - 30, 9, 9, lamp)
			if (car + i) % 3 == 0 then
				Brush.disc(canvas, x + 11 + i * 16, RAIL - 24, 3, ink)
			end
		end
		Paint.rect(canvas, x + 70, RAIL - 12, 4, 3, ink)
		for _, wheel in { 10, 22, 48, 60 } do
			Brush.disc(canvas, x + wheel, RAIL - 4, 5, ink)
			Brush.disc(canvas, x + wheel, RAIL - 4, 2, gold)
		end
	end
	local x = 398
	Paint.rect(canvas, x, RAIL - 46, 30, 40, ink) -- cab
	Paint.rect(canvas, x + 1, RAIL - 41, 28, 34, red)
	Paint.rect(canvas, x + 7, RAIL - 36, 15, 13, lamp)
	Paint.rect(canvas, x - 3, RAIL - 49, 36, 5, ink)
	Paint.rect(canvas, x + 30, RAIL - 32, 52, 24, ink) -- boiler
	Paint.rect(canvas, x + 30, RAIL - 31, 51, 8, pack(rgb(96, 62, 84)))
	for i = 0, 2 do
		Paint.rect(canvas, x + 38 + i * 15, RAIL - 32, 3, 24, gold)
	end
	Paint.rect(canvas, x + 64, RAIL - 50, 10, 19, ink) -- chimney
	Paint.rect(canvas, x + 61, RAIL - 53, 16, 5, gold)
	Brush.disc(canvas, x + 48, RAIL - 33, 6, gold)
	Brush.disc(canvas, x + 84, RAIL - 21, 6, gold)
	Brush.disc(canvas, x + 84, RAIL - 21, 4, lamp)
	Brush.poly(canvas, { x + 80, RAIL - 1, x + 80, RAIL - 11, x + 98, RAIL - 1 }, red)
	for _, wheel in { { 12, 9 }, { 34, 9 }, { 56, 7 }, { 72, 6 } } do
		Brush.disc(canvas, x + wheel[1], RAIL - wheel[2], wheel[2], ink)
		Brush.disc(canvas, x + wheel[1], RAIL - wheel[2], wheel[2] - 3, wine)
		Brush.disc(canvas, x + wheel[1], RAIL - wheel[2], 2, gold)
	end
	-- Steam that grows as it falls behind.
	for i = 0, 9 do
		local px, py = 466 - i * 24, 116 - i * 5 + math.floor(math.sin(i * 1.7) * 4)
		Brush.disc(canvas, px + 2, py + 3, 9 + i * 2, pack(rgb(214, 190, 202)))
		Brush.disc(canvas, px, py, 8 + i * 2, pack(rgb(255, 248, 240)))
	end

	Brush.ridge(canvas, Brush.H, pack(rgb(150, 58, 62)), function(at)
		return 56 + 8 * math.sin(at / 41) + 4 * math.sin(at / 13)
	end)
	for i, at in { { 110, 78 }, { 178, 58 }, { 254, 44 }, { 480, 46 }, { 552, 66 }, { 614, 88 }, { 40, 92 } } do
		local leaf = ({ rgb(232, 82, 52), rgb(246, 150, 58), rgb(206, 50, 58), rgb(250, 190, 80) })[i % 4 + 1]
		maple(canvas, at[1], 316 + i % 2 * 8, at[2] + 14, leaf)
	end
	Brush.ridge(canvas, Brush.H, pack(rgb(108, 38, 54)), function(at)
		return 30 + 6 * math.sin(at / 29 + 2)
	end)
end
