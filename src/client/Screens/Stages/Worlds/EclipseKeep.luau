--!strict
-- Eclipse Keep under a black sun: the long drawbridge at the bottom, Sir Rust's
-- gate on the right, and the king's black towers on the hill.

local Paint = require("../../../UI/Paint")
local Pen = require("./Pen")

local rgb, pack = Color3.fromRGB, Paint.pack

local W, H = 294, 168

local INK = pack(rgb(20, 12, 32))
local FLAME, GLOW = pack(rgb(255, 170, 74)), pack(rgb(255, 232, 168))

local function sky(canvas: Paint.Canvas)
	Pen.sky(canvas, 0, 100, { rgb(26, 16, 44), rgb(62, 32, 74), rgb(122, 54, 84), rgb(196, 102, 88) })
	for i = 0, 34 do
		Paint.set(canvas, (i * 71 + 9) % W, (i * i * 7 + i * 5) % 44, pack(rgb(214, 170, 190)))
	end
	for i, spot in { { 118, 58, 60 }, { 226, 34, 66 }, { 150, 76, 54 }, { 4, 24, 48 } } do
		Pen.cloud(canvas, spot[1], spot[2], spot[3], pack(if i % 2 == 0 then rgb(74, 36, 78) else rgb(140, 66, 88)))
	end
	-- A thin ring of fire around nothing, in the one gap between the map's buttons
	-- and the road (Stages/Map).
	local x, y, radius = 171, 61, 16
	Pen.disc(canvas, x, y, radius, pack(rgb(198, 66, 52)), pack(rgb(214, 104, 74)))
	for row = y - radius, y + radius do
		for column = x - radius, x + radius do
			local far = math.sqrt((column - x) ^ 2 + (row - y) ^ 2)
			if far < radius - 3 then
				Paint.set(canvas, column, row, INK)
			elseif far < radius - 1.7 and column - x + (row - y) < -5 then
				Paint.set(canvas, column, row, GLOW)
			elseif far < radius - 1.2 then
				Paint.set(canvas, column, row, FLAME)
			end
		end
	end
	Pen.land(canvas, H, pack(rgb(78, 38, 76)), pack(rgb(132, 66, 92)), function(at)
		return 84 - math.abs((at + 34) % 78 - 39) * 0.42 + Pen.wave(at, 3) * 0.6
	end)
end

type Stone = { body: number, dark: number, rim: number }

-- `roof` 0 is a flat top with battlements; `bite` breaks one corner off.
local function tower(
	canvas: Paint.Canvas,
	x: number,
	foot: number,
	wide: number,
	tall: number,
	roof: number,
	stone: Stone,
	bite: boolean?
)
	local top = foot - tall
	Paint.rect(canvas, x, top, wide, tall, stone.body)
	Paint.rect(canvas, x, top, wide // 3, tall, stone.dark)
	Paint.rect(canvas, x + wide - 1, top, 1, tall, stone.rim) -- the side towards the sun
	for y = top + 7, foot - 4, 8 do
		Paint.rect(canvas, x + 3 + y * 5 % math.max(1, wide - 8), y, 3, 1, stone.dark)
	end
	if roof > 0 then
		for row = 0, roof do
			local half = (wide / 2 + 2) * (1 - row / roof)
			local from, to = math.floor(x + wide / 2 - half), math.ceil(x + wide / 2 + half)
			Paint.rect(canvas, from, top - row, to - from, 1, stone.dark)
			Paint.rect(canvas, to - 1, top - row, 1, 1, stone.rim)
		end
	elseif bite then
		for column = 0, wide - 1 do
			local high = math.max(0, 9 - math.abs(column - wide // 2) * 2) + column * 7 % 4
			Paint.rect(canvas, x + column, top - high, 1, high, if column < wide // 3 then stone.dark else stone.body)
		end
	else
		Paint.rect(canvas, x - 2, top, wide + 4, 3, stone.body)
		for at = x - 2, x + wide, 5 do
			Paint.rect(canvas, at, top - 3, 3, 3, stone.body)
			Paint.rect(canvas, at, top - 3, 3, 1, stone.rim)
		end
	end
end

local function window(canvas: Paint.Canvas, x: number, y: number)
	Paint.rect(canvas, x - 1, y - 1, 4, 7, INK)
	Paint.rect(canvas, x, y, 2, 5, FLAME)
	Paint.rect(canvas, x, y + 1, 1, 3, GLOW)
end

local function keep(canvas: Paint.Canvas)
	-- The hill, steep on the side of the sun.
	local soil, edge = pack(rgb(46, 26, 58)), pack(rgb(146, 78, 92))
	Pen.land(canvas, 100, soil, edge, function(x)
		if x < 128 then
			return 60 + Pen.wave(x, 2) * 0.5
		elseif x < 160 then
			return 60 + (x - 128) * 1.1 + Pen.wave(x, 2)
		end
		return nil
	end)
	local back = { body = pack(rgb(58, 32, 70)), dark = pack(rgb(42, 24, 54)), rim = pack(rgb(154, 82, 96)) }
	local front = { body = pack(rgb(42, 26, 56)), dark = pack(rgb(28, 17, 42)), rim = pack(rgb(190, 100, 92)) }
	tower(canvas, 58, 62, 13, 40, 13, back)
	tower(canvas, 127, 64, 12, 34, 14, back)
	tower(canvas, 6, 62, 12, 30, 0, back, true)
	tower(canvas, 74, 62, 48, 38, 0, front)
	tower(canvas, 86, 24, 13, 9, 10, front)
	Paint.rect(canvas, 20, 50, 54, 12, front.body)
	for x = 20, 70, 6 do
		Paint.rect(canvas, x, 47, 4, 3, front.body)
		Paint.rect(canvas, x, 47, 4, 1, front.rim)
	end
	for _, spot in { { 63, 30 }, { 63, 44 }, { 79, 31 }, { 115, 31 }, { 115, 46 }, { 132, 38 }, { 91, 17 } } do
		window(canvas, spot[1], spot[2])
	end
end

local function banner(canvas: Paint.Canvas, x: number, y: number, long: number)
	local cloth, fold, pole = pack(rgb(156, 44, 62)), pack(rgb(108, 28, 54)), pack(rgb(214, 146, 88))
	Paint.rect(canvas, x - 1, y - 1, 12, 1, pole)
	for column = 0, 9 do
		local high = long - column * 5 % 7
		Paint.rect(canvas, x + column, y, 1, high, if column % 4 == 0 then fold else cloth)
	end
	Paint.rect(canvas, x + 3, y + 5, 4, 4, pole)
	Paint.rect(canvas, x + 4, y + 6, 2, 2, INK)
end

local function candles(canvas: Paint.Canvas, x: number, y: number)
	for i, tall in { 5, 9, 4 } do
		local at = x + (i - 1) * 5
		Paint.rect(canvas, at, y - tall, 3, tall, pack(rgb(214, 196, 178)))
		Paint.rect(canvas, at + 2, y - tall, 1, tall, pack(rgb(146, 118, 128)))
		Paint.rect(canvas, at + 1, y - tall - 3, 1, 3, FLAME)
		Paint.set(canvas, at + 1, y - tall - 1, GLOW)
	end
end

local function crow(canvas: Paint.Canvas, x: number, y: number)
	Paint.rect(canvas, x, y, 2, 2, INK)
	for side = -1, 1, 2 do
		Paint.rect(canvas, if side < 0 then x - 3 else x + 2, y - 1, 3, 1, INK)
		Paint.rect(canvas, if side < 0 then x - 5 else x + 5, y, 2, 1, INK)
	end
end

-- The yard in front of the keep, held up by a wall that drops into the moat.
local function yard(canvas: Paint.Canvas)
	local ground, light, seam = pack(rgb(82, 56, 88)), pack(rgb(150, 104, 120)), pack(rgb(66, 44, 76))
	Pen.land(canvas, 104, ground, light, function(x)
		return 80 + Pen.wave(x, 1) * 0.25
	end)
	for i = 0, 40 do
		Paint.rect(canvas, i * 43 % W, 85 + i * 13 % 17, 7, 1, seam)
	end
	local wall, brick, dark = pack(rgb(48, 30, 62)), pack(rgb(62, 40, 74)), pack(rgb(34, 20, 48))
	Paint.rect(canvas, 0, 104, W, 22, wall)
	Paint.rect(canvas, 0, 104, W, 2, light)
	Paint.rect(canvas, 0, 106, W, 1, dark)
	for row = 0, 2 do
		for x = row * 9 % 22 - 10, W, 22 do
			Paint.rect(canvas, x, 109 + row * 5, 14, 3, brick)
		end
	end
end

local function gate(canvas: Paint.Canvas)
	local stone = { body = pack(rgb(66, 42, 78)), dark = pack(rgb(44, 27, 58)), rim = pack(rgb(178, 104, 110)) }
	tower(canvas, 232, 126, 14, 66, 0, stone)
	tower(canvas, 276, 126, 16, 72, 0, stone)
	Paint.rect(canvas, 246, 74, 30, 52, stone.body)
	Paint.rect(canvas, 246, 74, 30, 2, stone.rim)
	-- The door itself: shut for three hundred years.
	local wood, iron = pack(rgb(112, 60, 58)), pack(rgb(190, 132, 96))
	for row = 0, 9 do
		local inset = math.max(0, 5 - row)
		Paint.rect(canvas, 249 + inset, 82 + row, 24 - inset * 2, 1, wood)
	end
	Paint.rect(canvas, 249, 92, 24, 34, wood)
	for x = 253, 269, 5 do
		Paint.rect(canvas, x, 84, 1, 42, INK)
	end
	Paint.rect(canvas, 249, 95, 24, 2, iron)
	Paint.rect(canvas, 249, 119, 24, 2, iron)
	banner(canvas, 234, 68, 32)
	banner(canvas, 279, 62, 34)
end

local function bridge(canvas: Paint.Canvas)
	-- The moat: nobody has ever seen the bottom.
	Pen.sky(canvas, 126, H, { rgb(38, 22, 56), rgb(24, 14, 40), rgb(16, 10, 28) })
	local plank, lit, seam = pack(rgb(110, 76, 88)), pack(rgb(164, 120, 122)), pack(rgb(70, 44, 64))
	Paint.rect(canvas, 0, 124, W, 26, plank)
	Paint.rect(canvas, 0, 124, W, 1, lit)
	for x = 6, W, 12 do
		Paint.rect(canvas, x, 125, 1, 25, seam)
		Paint.rect(canvas, x + 1, 125, 1, 25, pack(rgb(122, 86, 96)))
		Paint.set(canvas, x + 4, 128, seam)
		Paint.set(canvas, x + 4, 147, seam)
	end
	Paint.rect(canvas, 0, 150, W, 4, pack(rgb(62, 40, 60)))
	Paint.rect(canvas, 0, 150, W, 1, lit)
	Paint.rect(canvas, 0, 154, W, 1, INK)
	-- Mist hangs under it.
	local mist = pack(rgb(92, 52, 88))
	for y = 155, H - 1 do
		for x = 0, W - 1 do
			if Paint.halftone(x, y, (y - 152) / 30 + Pen.wave(x, 4) * 0.02, 6) then
				Paint.set(canvas, x, y, mist)
			end
		end
	end
	-- Posts along the near edge, with a slack chain from one to the next.
	local post, rim, link = pack(rgb(52, 34, 62)), pack(rgb(150, 108, 122)), pack(rgb(132, 108, 128))
	for x = 14, W, 58 do
		for along = 0, 57, 2 do
			local slack = math.sin(along / 58 * math.pi) * 5
			Paint.rect(canvas, x + along, math.floor(150 + slack), 1, 2, if along % 4 == 0 then link else post)
		end
	end
	for x = 14, W, 58 do
		Paint.rect(canvas, x - 2, 143, 5, 17, post)
		Paint.rect(canvas, x - 2, 143, 5, 1, rim)
		Paint.rect(canvas, x + 2, 144, 1, 16, rim)
	end
end

return function(canvas: Paint.Canvas)
	sky(canvas)
	keep(canvas)
	yard(canvas)
	gate(canvas)
	bridge(canvas)
	for _, spot in { { 114, 104 }, { 168, 104 }, { 40, 104 } } do
		candles(canvas, spot[1], spot[2])
	end
	for _, spot in { { 198, 56 }, { 208, 62 }, { 238, 40 }, { 246, 47 }, { 194, 68 }, { 44, 26 }, { 34, 34 } } do
		crow(canvas, spot[1], spot[2])
	end
end
