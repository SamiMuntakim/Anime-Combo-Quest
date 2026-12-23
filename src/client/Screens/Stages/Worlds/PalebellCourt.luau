--!strict
-- Palebell Court in its endless evening: the plaza with the queue at the bottom, a
-- street of archives, and the bell tower at the top of the long stairs.

local Paint = require("../../../UI/Paint")
local Pen = require("./Pen")

local rgb, pack = Color3.fromRGB, Paint.pack

local W, H = 294, 168

local WALL, SHADE, LIT = pack(rgb(190, 186, 214)), pack(rgb(152, 148, 188)), pack(rgb(222, 218, 236))
local TILE, SEAM, RIDGE = pack(rgb(76, 84, 138)), pack(rgb(56, 62, 112)), pack(rgb(140, 148, 200))
local INK, LAMP, GLOW = pack(rgb(48, 48, 88)), pack(rgb(255, 214, 150)), pack(rgb(255, 244, 214))

local function sky(canvas: Paint.Canvas)
	Pen.sky(canvas, 0, 92, { rgb(66, 74, 128), rgb(118, 114, 172), rgb(190, 156, 190), rgb(244, 204, 184) })
	for i = 0, 26 do
		Paint.set(canvas, (i * 71 + 19) % W, (i * i * 3 + i * 7) % 34, pack(rgb(226, 220, 246)))
	end
	-- Clouds in rows, like files on a shelf.
	for i, spot in { { 104, 16, 52 }, { 214, 24, 60 }, { 132, 50, 46 }, { 236, 58, 50 }, { 2, 26, 34 } } do
		Pen.cloud(canvas, spot[1], spot[2], spot[3], pack(if i < 3 then rgb(150, 138, 188) else rgb(214, 176, 196)))
	end
	Pen.disc(canvas, 246, 42, 19, pack(rgb(255, 246, 226)), pack(rgb(226, 188, 196)))
	-- Bell towers of other offices, far off.
	local far, dark = pack(rgb(172, 146, 188)), pack(rgb(144, 124, 174))
	for _, spot in { { 126, 58, 9 }, { 158, 48, 11 }, { 190, 60, 8 }, { 216, 52, 10 }, { 276, 56, 11 } } do
		local x, y, wide = spot[1], spot[2], spot[3]
		Paint.rect(canvas, x, y, wide, 40, far)
		Paint.rect(canvas, x + wide - 2, y, 2, 40, dark)
		for row = 0, 3 do
			Paint.rect(canvas, x - 3 + row, y - 1 - row, wide + 6 - row * 2, 1, dark)
		end
		Paint.rect(canvas, x + wide // 2 - 1, y + 4, 3, 4, dark)
	end
end

-- Curved eaves on a tiled roof, `wide` at the bottom, standing on y.
local function roof(canvas: Paint.Canvas, x: number, y: number, wide: number, tall: number)
	for row = 0, tall - 1 do
		local inset = math.floor(row * row * 0.22 + row * 1.1)
		local across = wide - inset * 2
		Paint.rect(canvas, x + inset, y - row, across, 1, if row == tall - 1 then RIDGE else TILE)
		if row < tall - 1 then
			for at = x + inset + 2, x + inset + across - 2, 4 do
				Paint.set(canvas, at, y - row, SEAM)
			end
		end
	end
	Paint.rect(canvas, x, y + 1, wide, 1, INK)
	for _, tip in { x - 2, x + wide } do
		Paint.rect(canvas, tip, y - 2, 2, 2, TILE)
	end
end

local function lantern(canvas: Paint.Canvas, x: number, y: number)
	Paint.rect(canvas, x + 1, y - 1, 3, 1, INK)
	Paint.rect(canvas, x, y, 5, 7, LAMP)
	Paint.rect(canvas, x + 1, y + 1, 3, 5, GLOW)
	Paint.rect(canvas, x + 1, y + 7, 3, 1, INK)
end

-- An archive: a white house whose walls are drawers.
local function archive(canvas: Paint.Canvas, x: number, foot: number, wide: number, tall: number)
	Paint.rect(canvas, x, foot - tall, wide, tall, SHADE)
	local face, knob = pack(rgb(176, 171, 204)), pack(rgb(214, 172, 132))
	for y = foot - tall + 1, foot - 5, 5 do
		for at = x + 5, x + wide - 10, 7 do
			Paint.rect(canvas, at, y, 6, 4, face)
			Paint.rect(canvas, at + 2, y + 2, 2, 1, knob)
		end
	end
	for _, at in { x, x + wide - 4 } do
		Paint.rect(canvas, at, foot - tall, 4, tall, WALL)
		Paint.rect(canvas, at, foot - tall, 1, tall, LIT)
	end
	roof(canvas, x - 5, foot - tall, wide + 10, 7)
end

local function tower(canvas: Paint.Canvas)
	-- The hill of terraces it stands on.
	local soil, edge = pack(rgb(128, 122, 172)), pack(rgb(176, 170, 208))
	for step = 0, 3 do
		local top = 71 + step * 8
		Paint.rect(canvas, 0, top, 122 + step * 13, 110 - top, soil)
		Paint.rect(canvas, 0, top, 122 + step * 13, 2, edge)
		Paint.rect(canvas, 0, top + 2, 122 + step * 13, 1, pack(rgb(104, 98, 150)))
	end
	-- The hall below, and the open belfry with the great bell.
	Paint.rect(canvas, 44, 57, 42, 14, WALL)
	Paint.rect(canvas, 80, 57, 6, 14, SHADE)
	Paint.rect(canvas, 60, 60, 10, 11, INK)
	Paint.rect(canvas, 61, 61, 8, 10, LAMP)
	Paint.rect(canvas, 63, 62, 4, 9, GLOW)
	roof(canvas, 38, 56, 54, 8)
	Paint.rect(canvas, 51, 26, 28, 23, pack(rgb(250, 220, 190)))
	for _, x in { 50, 76 } do
		Paint.rect(canvas, x, 26, 4, 23, WALL)
		Paint.rect(canvas, x, 26, 1, 23, LIT)
	end
	Paint.rect(canvas, 48, 46, 34, 3, WALL)
	local bronze, shine, dark = pack(rgb(206, 156, 92)), pack(rgb(248, 214, 140)), pack(rgb(146, 100, 74))
	for row, half in { 2, 4, 5, 5, 6, 6, 6, 7, 7, 7, 8, 9, 9 } do
		Paint.rect(canvas, 65 - half, 27 + row, half * 2, 1, if row == 9 then dark else bronze)
		Paint.rect(canvas, 65 - half + 1, 27 + row, 2, 1, shine)
		Paint.rect(canvas, 65 + half - 2, 27 + row, 2, 1, dark)
	end
	Paint.rect(canvas, 64, 41, 2, 2, INK)
	roof(canvas, 44, 25, 42, 8)
	-- The long stairs down to the street.
	for y = 71, 109 do
		local half = 7 + (y - 71) // 5
		Paint.rect(canvas, 65 - half, y, half * 2, 1, if y % 3 == 0 then LIT elseif y % 3 == 1 then WALL else SHADE)
		Paint.rect(canvas, 64 - half, y, 2, 1, LIT)
		Paint.rect(canvas, 64 + half, y, 2, 1, soil)
	end
	-- Lanterns on a string, from the tower into the evening.
	for i = 0, 74 do
		Paint.set(canvas, 86 + i, 29 + math.floor(math.sin(i / 74 * math.pi) * 9 + i * 0.12), INK)
	end
	for i = 1, 4 do
		local at = i * 15
		lantern(canvas, 84 + at, 31 + math.floor(math.sin(at / 74 * math.pi) * 9 + at * 0.12))
	end
end

-- Someone in the queue, with a ticket.
local function spirit(canvas: Paint.Canvas, x: number, foot: number, ticket: boolean)
	local pale, dim = pack(rgb(240, 242, 252)), pack(rgb(200, 204, 230))
	Paint.rect(canvas, x + 1, foot - 9, 5, 1, pale)
	Paint.rect(canvas, x, foot - 8, 7, 7, pale)
	Paint.rect(canvas, x + 5, foot - 8, 2, 7, dim)
	for _, at in { 0, 3, 6 } do
		Paint.rect(canvas, x + at, foot - 1, 1, 1, pale)
	end
	Paint.rect(canvas, x + 1, foot - 6, 1, 2, INK)
	Paint.rect(canvas, x + 4, foot - 6, 1, 2, INK)
	Paint.rect(canvas, x + 1, foot + 1, 6, 1, pack(rgb(104, 98, 150)))
	if ticket then
		Paint.rect(canvas, x - 3, foot - 5, 3, 3, pack(rgb(248, 150, 110)))
	end
end

local function plaza(canvas: Paint.Canvas)
	local stone, light, dot = pack(rgb(126, 122, 172)), pack(rgb(190, 184, 216)), pack(rgb(108, 104, 156))
	Pen.land(canvas, H, stone, light, function()
		return 112
	end)
	for y = 118, H - 1 do
		for x = 0, W - 1 do
			if Paint.halftone(x, y, (y - 114) / 80, 6) then
				Paint.set(canvas, x, y, dot)
			end
		end
	end
	-- Paving that gets wider towards us.
	local seam = pack(rgb(146, 141, 188))
	for _, y in { 119, 129, 143, 160 } do
		Paint.rect(canvas, 0, y, W, 1, seam)
	end
	-- Rope for the queue, and who is in it.
	local post, rope = pack(rgb(214, 166, 100)), pack(rgb(160, 92, 128))
	for i = 0, 8 do
		local x = 107 + i * 17
		Paint.rect(canvas, x, 111, 2, 11, post)
		Paint.rect(canvas, x - 1, 110, 4, 2, pack(rgb(248, 214, 140)))
		for k = 0, if i < 8 then 14 else -1 do
			Paint.set(canvas, x + 2 + k, 114 + math.floor(math.sin(k / 14 * math.pi) * 3), rope)
		end
	end
	for i = 0, 11 do
		spirit(canvas, 111 + i * 11, 126 + i % 2, i % 3 == 0)
	end
	-- Two tall lanterns where the road begins.
	for _, x in { 6, 58 } do
		Paint.rect(canvas, x + 4, 118, 2, 32, INK)
		Paint.rect(canvas, x, 100, 10, 18, LAMP)
		Paint.rect(canvas, x + 2, 102, 6, 14, GLOW)
		for _, y in { 105, 111 } do
			Paint.rect(canvas, x, y, 10, 1, pack(rgb(222, 170, 126)))
		end
		Paint.rect(canvas, x - 1, 98, 12, 2, INK)
		Paint.rect(canvas, x - 1, 118, 12, 2, INK)
		Paint.rect(canvas, x + 1, 149, 8, 2, INK)
	end
end

return function(canvas: Paint.Canvas)
	sky(canvas)
	-- The street of archives.
	local street, lit = pack(rgb(142, 136, 184)), pack(rgb(198, 192, 222))
	Pen.land(canvas, 114, street, lit, function()
		return 82
	end)
	for i, x in { 178, 224, 268 } do
		archive(canvas, x, 83, 34, 17 + i % 2 * 5)
	end
	archive(canvas, 116, 83, 48, 20)
	for y = 88, 108, 7 do
		for i = 0, 20 do
			Paint.rect(canvas, (i * 31 + y * 5) % W, y, 9, 1, lit)
		end
	end
	tower(canvas)
	plaza(canvas)
	-- Forms that the evening wind has taken.
	for i = 0, 13 do
		local x, y = (i * 61 + 20) % W, 64 + i * 23 % 92
		Paint.rect(canvas, x, y, 3, 2, GLOW)
		Paint.set(canvas, x + 3, y - 1, GLOW)
	end
end
