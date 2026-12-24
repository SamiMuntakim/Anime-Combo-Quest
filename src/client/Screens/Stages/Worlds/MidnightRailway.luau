--!strict
-- Midnight Railway: a lit steam train leaves its tunnel on a viaduct, under a big moon.
-- A little station stands at the bottom, where the road through the snow begins.

local Paint = require("../../../UI/Paint")
local Pen = require("./Pen")

local rgb, pack = Color3.fromRGB, Paint.pack

local W, H = 294, 168
local DECK = 70 -- top of the viaduct

local LAMP, GLOW = pack(rgb(255, 196, 92)), pack(rgb(255, 240, 190))
local INK, BRASS = pack(rgb(20, 20, 52)), pack(rgb(226, 168, 92))
local SNOW, SHADE = pack(rgb(176, 194, 240)), pack(rgb(112, 134, 200))

-- A peak with snow on it, brighter on the side of the moon.
local function peak(canvas: Paint.Canvas, cx: number, top: number, foot: number, half: number, near: boolean)
	local rock = pack(if near then rgb(52, 62, 128) else rgb(66, 78, 150))
	local dark = pack(if near then rgb(40, 48, 106) else rgb(56, 66, 134))
	for x = math.max(0, cx - half), math.min(W - 1, cx + half) do
		local from = math.floor(top + math.abs(x - cx) / half * (foot - top) + math.abs(Pen.wave(x * 3, cx)) * 0.5)
		local bright = (x < cx) == (cx > 268)
		Paint.rect(canvas, x, from, 1, foot - from, if bright then rock else dark)
		local deep = math.floor((foot - top) * 0.34 + Pen.wave(x * 4, cx) * 1.4 - math.abs(x - cx) * 0.3)
		Paint.rect(canvas, x, from, 1, math.max(2, deep), if bright then SNOW else SHADE)
	end
end

local function night(canvas: Paint.Canvas)
	Pen.sky(canvas, 0, 76, { rgb(14, 16, 52), rgb(28, 32, 92), rgb(56, 64, 142), rgb(112, 122, 196) })
	for i = 0, 52 do
		Paint.set(canvas, (i * 71 + 9) % W, (i * i * 7 + i * 11) % 62, pack(rgb(198, 210, 255)))
	end
	Pen.disc(canvas, 268, 42, 20, pack(rgb(250, 244, 220)), pack(rgb(128, 138, 204)))
	local crater = pack(rgb(228, 220, 204))
	for _, spot in { { 259, 34, 8, 5 }, { 272, 46, 9, 5 }, { 263, 51, 5, 3 }, { 276, 32, 4, 3 } } do
		Paint.rect(canvas, spot[1], spot[2], spot[3], spot[4], crater)
		Paint.rect(canvas, spot[1] + 1, spot[2] - 1, spot[3] - 2, spot[4] + 2, crater)
	end
	peak(canvas, 176, 24, 80, 54, false)
	peak(canvas, 234, 36, 80, 44, false)
	peak(canvas, 146, 38, 80, 34, true)
	peak(canvas, 288, 52, 80, 30, true)
end

local function arches(canvas: Paint.Canvas)
	local stone, joint, gap = pack(rgb(74, 80, 140)), pack(rgb(58, 62, 118)), pack(rgb(38, 42, 96))
	Paint.rect(canvas, 118, DECK, W - 118, 24, stone)
	for i = 0, 40 do
		Paint.rect(canvas, 118 + i * 29 % (W - 122), DECK + 4 + i * 7 % 18, 4, 1, joint)
	end
	for x = 132, W, 24 do
		for row = 0, 16 do
			local inset = if row < 5 then 5 - row else 0
			Paint.rect(canvas, x + inset, DECK + 7 + row, 15 - inset * 2, 1, gap)
		end
	end
	Paint.rect(canvas, 118, DECK, W - 118, 1, SNOW)
	Paint.rect(canvas, 118, DECK + 3, W - 118, 1, joint)
end

local function wheels(canvas: Paint.Canvas, spots: { number }, size: number)
	for _, x in spots do
		Paint.rect(canvas, x + 1, DECK - size, size - 2, size, INK)
		Paint.rect(canvas, x, DECK - size + 1, size, size - 2, INK)
		Paint.rect(canvas, x + size // 2 - 1, DECK - size // 2 - 1, 2, 2, BRASS)
	end
end

local function carriage(canvas: Paint.Canvas, x: number, wide: number, color: Color3)
	local body, dark = pack(color), pack(color:Lerp(Color3.new(0, 0, 0), 0.35))
	Paint.rect(canvas, x, DECK - 16, wide, 13, body)
	Paint.rect(canvas, x, DECK - 6, wide, 3, dark)
	Paint.rect(canvas, x, DECK - 7, wide, 1, BRASS)
	Paint.rect(canvas, x - 1, DECK - 18, wide + 2, 2, INK)
	Paint.rect(canvas, x, DECK - 19, wide, 1, SNOW)
	for at = x + 3, x + wide - 6, 6 do
		Paint.rect(canvas, at, DECK - 14, 4, 5, LAMP)
		Paint.rect(canvas, at + 1, DECK - 13, 2, 3, GLOW)
	end
	Paint.rect(canvas, x + wide, DECK - 5, 3, 1, INK)
	wheels(canvas, { x + 3, x + 8, x + wide - 12, x + wide - 7 }, 4)
end

local function engine(canvas: Paint.Canvas, x: number)
	local iron, light = pack(rgb(48, 52, 100)), pack(rgb(104, 114, 176))
	local red = pack(rgb(168, 58, 82))
	-- Cab, boiler, dome, chimney and head lamp.
	Paint.rect(canvas, x, DECK - 20, 12, 16, red)
	Paint.rect(canvas, x + 3, DECK - 17, 6, 6, LAMP)
	Paint.rect(canvas, x + 4, DECK - 16, 4, 4, GLOW)
	Paint.rect(canvas, x - 2, DECK - 22, 16, 2, INK)
	Paint.rect(canvas, x - 1, DECK - 23, 14, 1, SNOW)
	Paint.rect(canvas, x + 12, DECK - 15, 27, 10, iron)
	Paint.rect(canvas, x + 12, DECK - 14, 27, 2, light)
	Paint.rect(canvas, x + 18, DECK - 15, 1, 10, BRASS)
	Paint.rect(canvas, x + 27, DECK - 15, 1, 10, BRASS)
	Paint.rect(canvas, x + 21, DECK - 18, 5, 3, BRASS)
	Paint.rect(canvas, x + 34, DECK - 16, 7, 12, INK)
	Paint.rect(canvas, x + 36, DECK - 22, 3, 6, INK)
	Paint.rect(canvas, x + 34, DECK - 25, 7, 3, iron)
	Paint.rect(canvas, x + 34, DECK - 25, 7, 1, BRASS)
	Paint.rect(canvas, x + 41, DECK - 14, 2, 4, GLOW)
	for row = 0, 3 do
		Paint.rect(canvas, x + 40, DECK - 4 + row, 3 + row * 2, 1, red)
	end
	wheels(canvas, { x + 13, x + 22, x + 31 }, 8)
	wheels(canvas, { x + 2 }, 5)
	-- Its light on the way ahead.
	for step = 0, 22 do
		for y = DECK - 13 - step // 6, DECK - 11 + step // 6 do
			if Paint.halftone(x + 43 + step, y, 0.75 - step / 34, 2) then
				Paint.set(canvas, x + 43 + step, y, LAMP)
			end
		end
	end
end

-- Steam, blown back over the carriages.
local function steam(canvas: Paint.Canvas, x: number)
	for layer, color in { pack(rgb(96, 108, 170)), pack(rgb(164, 178, 226)) } do
		for i = 0, 13 do
			local cx, cy = x - i * 7, DECK - 28 - math.sqrt(i) * 5 + i % 3 * 2
			local r = 2.4 + i * 0.42 - layer * (0.6 + i * 0.08)
			for dy = -math.ceil(r), math.ceil(r) do
				local half = math.floor(math.sqrt(math.max(0, r * r - dy * dy)))
				if half > 0 then
					Paint.rect(canvas, cx - half + layer, math.floor(cy) + dy - layer, half * 2, 1, color)
				end
			end
		end
	end
end

local function fir(canvas: Paint.Canvas, x: number, foot: number, tall: number)
	local green, light = pack(rgb(30, 50, 98)), pack(rgb(132, 156, 218))
	Paint.rect(canvas, x, foot - 3, 2, 3, INK)
	for row = 0, tall - 4 do
		local half = 1 + row % 6 + row * 5 // tall
		Paint.rect(canvas, x + 1 - half, foot - tall + row, half * 2, 1, green)
		if row % 6 > 2 then
			Paint.rect(canvas, x + 1 - half, foot - tall + row, math.max(1, half // 2), 1, light)
		end
	end
end

local function station(canvas: Paint.Canvas)
	local wood, dark = rgb(116, 70, 96), pack(rgb(58, 38, 74))
	Pen.house(canvas, 5, 108, 40, 15, { wall = wood, roof = rgb(58, 66, 132), window = rgb(255, 208, 112) }, false)
	Paint.rect(canvas, 3, 85, 44, 2, SNOW)
	Paint.rect(canvas, 21, 97, 7, 11, dark)
	Paint.rect(canvas, 22, 98, 5, 10, LAMP)
	-- The clock over the door stands at midnight.
	for _, part in { { 22, 87, 5, 7 }, { 21, 88, 7, 5 } } do
		Paint.rect(canvas, part[1], part[2], part[3], part[4], GLOW)
	end
	Paint.rect(canvas, 24, 88, 1, 3, INK)
	Paint.rect(canvas, 0, 108, 58, 3, dark)
	Paint.rect(canvas, 0, 108, 58, 1, SHADE)
	Paint.rect(canvas, 53, 90, 2, 18, dark)
	Paint.rect(canvas, 51, 84, 6, 7, LAMP)
	Paint.rect(canvas, 53, 85, 2, 5, GLOW)
	Paint.rect(canvas, 50, 83, 8, 1, dark)
end

return function(canvas: Paint.Canvas)
	night(canvas)
	arches(canvas)
	carriage(canvas, 142, 28, rgb(66, 78, 156))
	engine(canvas, 174)
	steam(canvas, 208)

	-- The mountain the train comes out of; the last stages stand on it.
	local rock, edge = pack(rgb(66, 78, 146)), pack(rgb(190, 206, 246))
	Pen.land(canvas, 92, rock, edge, function(x)
		return if x < 62
			then 66 - x * 0.3 + Pen.wave(x, 2) * 0.5
			elseif x < 128 then 47 + math.max(0, x - 108) * 0.9 + Pen.wave(x, 2) * 0.5
			else nil
	end)
	for i = 0, 26 do
		Paint.rect(canvas, i * 43 % 116, 58 + i * 13 % 28, 5 + i % 4, 1, pack(rgb(90, 104, 176)))
	end
	-- The tunnel's mouth.
	for row = 0, 24 do
		local half = if row < 8 then 6 + row else 14
		Paint.rect(canvas, 130 - half, DECK - 24 + row, half, 1, edge)
		if row > 2 then
			Paint.rect(canvas, 133 - half, DECK - 24 + row, half - 3, 1, INK)
		end
	end
	carriage(canvas, 118, 21, rgb(150, 54, 84))

	-- Snowfields, darker towards the front so the road stays easy to read.
	Pen.land(canvas, 112, pack(rgb(98, 116, 186)), edge, function(x)
		return 85 + Pen.wave(x, 4) * 0.4
	end)
	Pen.land(canvas, H, pack(rgb(78, 94, 164)), SNOW, function(x)
		return 108 + Pen.wave(x, 7) * 0.6
	end)
	local dot = pack(rgb(62, 76, 144))
	for y = 114, H - 1 do
		for x = 0, W - 1 do
			if Paint.halftone(x, y, (y - 110) / 90, 6) then
				Paint.set(canvas, x, y, dot)
			end
		end
	end
	for i = 0, 9 do
		Paint.rect(canvas, i * 61 % 280, 96 + i * 7 % 10, 9, 1, SHADE)
	end
	for i, x in { 64, 112, 122, 173, 181, 226, 236, 284 } do
		fir(canvas, x, 113 + i % 3 * 2, 16 + i * 5 % 8)
	end
	fir(canvas, 288, 162, 30)
	fir(canvas, 279, 166, 22)
	station(canvas)
	for i = 0, 44 do -- snow in the air
		Paint.rect(
			canvas,
			(i * 59 + 13) % W,
			(i * 31 + i * i) % 160,
			1 + i % 5 // 4,
			1 + i % 5 // 4,
			pack(rgb(226, 234, 255))
		)
	end
end
