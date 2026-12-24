--!strict
-- Ghost Library: shelves up to the ceiling, a round window full of moon, books
-- that put themselves back, and staff who float.

local Brush = require("./Brush")
local Paint = require("../Paint")

local rgb, pack = Color3.fromRGB, Paint.pack
local FLOOR = 264

local SPINES = {
	rgb(178, 66, 72),
	rgb(66, 124, 134),
	rgb(196, 146, 74),
	rgb(104, 82, 156),
	rgb(84, 134, 92),
	rgb(206, 190, 160),
	rgb(150, 82, 116),
}

local function shelf(canvas: Paint.Canvas, x: number, top: number, w: number, bottom: number, dim: number, seed: number)
	local night = rgb(18, 26, 48)
	local wood = pack(rgb(122, 74, 58):Lerp(night, dim))
	local edge = pack(rgb(182, 120, 82):Lerp(night, dim))
	Paint.rect(canvas, x, top, w, bottom - top, pack(rgb(44, 26, 42):Lerp(night, dim)))
	Paint.rect(canvas, x - 5, top - 7, w + 10, 8, wood)
	Paint.rect(canvas, x - 5, top - 7, w + 10, 2, edge)
	local y, row = top + 27, 0
	while y < bottom do
		local at, i = x + 5, seed + row * 5
		while at < x + w - 8 do
			local thick, tall = 4 + i * 7 % 4, 15 + i * 5 % 9
			local gap = (i * 11 + row) % 13 == 0
			if not gap then
				local color = SPINES[i * 3 % #SPINES + 1]:Lerp(night, dim)
				Paint.rect(canvas, at, y - tall, thick, tall, pack(color))
				Paint.rect(canvas, at, y - tall, 1, tall, pack(color:Lerp(Color3.new(1, 1, 1), 0.3)))
				Paint.rect(canvas, at + 1, y - tall + 4, thick - 2, 2, edge)
			end
			at += thick + 1
			i += 1
		end
		Paint.rect(canvas, x, y, w, 4, wood)
		Paint.rect(canvas, x, y, w, 1, edge)
		y += 31
		row += 1
	end
	Paint.rect(canvas, x, top, 4, bottom - top, wood)
	Paint.rect(canvas, x + w - 4, top, 4, bottom - top, wood)
	Paint.rect(canvas, x, top, 1, bottom - top, edge)
end

local function ghost(canvas: Paint.Canvas, x: number, y: number, size: number, look: number, hat: boolean?)
	local body, shade, ink = pack(rgb(236, 255, 248)), pack(rgb(166, 226, 214)), pack(rgb(34, 60, 78))
	for dy = -size, size do
		local half = if dy < 0
			then math.floor(size * 0.8 * math.sqrt(1 - (dy / size) ^ 2))
			else math.floor(size * 0.8 + dy * 0.12)
		for dx = -half, half do
			local hem = size - math.floor(math.abs(math.sin((dx + size) / size * 4)) * size * 0.34)
			if dy <= hem then
				Paint.set(
					canvas,
					x + dx - (if dy > 0 then look * dy // 3 else 0),
					y + dy,
					if dx * look < -half * 0.45 then shade else body
				)
			end
		end
	end
	local face = x + look * size // 5
	Paint.rect(canvas, face - size // 4, y - size // 3, math.max(2, size // 6), size // 3, ink)
	Paint.rect(canvas, face + size // 5, y - size // 3, math.max(2, size // 6), size // 3, ink)
	Paint.rect(
		canvas,
		face - 2,
		y + size // 7,
		math.max(3, size // 5),
		math.max(2, size // 8),
		pack(rgb(240, 140, 160))
	)
	if hat then -- reading glasses
		for side = 0, 1 do
			local gx = face - size // 4 - 3 + side * (size // 2)
			Paint.rect(canvas, gx, y - size // 3 - 2, size // 3 + 1, 1, pack(rgb(214, 150, 70)))
			Paint.rect(canvas, gx, y + 2, size // 3 + 1, 1, pack(rgb(214, 150, 70)))
			Paint.rect(canvas, gx, y - size // 3 - 2, 1, size // 3 + 4, pack(rgb(214, 150, 70)))
			Paint.rect(canvas, gx + size // 3, y - size // 3 - 2, 1, size // 3 + 4, pack(rgb(214, 150, 70)))
		end
	end
end

-- An open book flying like a bird.
local function flyer(canvas: Paint.Canvas, x: number, y: number, size: number, cover: Color3)
	for side = -1, 1, 2 do
		Brush.poly(
			canvas,
			{ x, y + 3, x + side * size, y - size // 2 + 3, x + side * size, y + size // 5 + 4, x, y + size // 2 + 5 },
			pack(cover)
		)
		Brush.poly(
			canvas,
			{ x, y, x + side * (size - 3), y - size // 2, x + side * (size - 3), y + size // 6, x, y + size // 2 },
			pack(rgb(255, 250, 230))
		)
		for i = 1, 3 do
			Brush.line(
				canvas,
				x + side * 4,
				y + i * size // 9,
				x + side * (size - 7),
				y - size // 2 + 5 + i * size // 9,
				1,
				pack(rgb(180, 168, 160))
			)
		end
	end
end

return function(canvas: Paint.Canvas)
	Brush.sky(canvas, 0, FLOOR, { rgb(18, 26, 48), rgb(26, 44, 66), rgb(38, 66, 84) })
	-- The window: moonlight in a wheel of panes.
	local cx, cy, r = 368, 120, 66
	Brush.disc(canvas, cx, cy, r + 8, pack(rgb(96, 60, 58)))
	Brush.disc(canvas, cx, cy, r + 5, pack(rgb(160, 104, 76)))
	Brush.disc(canvas, cx, cy, r, pack(rgb(34, 82, 110)))
	Brush.disc(canvas, cx + 10, cy - 8, 40, pack(rgb(226, 250, 232)))
	Brush.disc(canvas, cx + 20, cy - 16, 7, pack(rgb(190, 226, 212)))
	Brush.disc(canvas, cx, cy + 6, 9, pack(rgb(190, 226, 212)))
	for i = 0, 7 do
		local angle = i / 8 * math.pi * 2
		Brush.line(
			canvas,
			cx,
			cy,
			math.round(cx + math.cos(angle) * r),
			math.round(cy + math.sin(angle) * r),
			3,
			pack(rgb(96, 60, 58))
		)
	end
	for a = 0, 360 do
		local angle = a / 180 * math.pi
		Paint.rect(
			canvas,
			math.round(cx + math.cos(angle) * 26),
			math.round(cy + math.sin(angle) * 26),
			3,
			3,
			pack(rgb(96, 60, 58))
		)
	end
	-- Its light falls into the room.
	for y = cy + 40, Brush.H - 1 do
		local half = 34 + (y - cy) // 2
		for x = cx - half - 20, cx + half - 20 do
			if Paint.halftone(x, y, 0.55 - (y - cy) / 700, 5) then
				Paint.set(canvas, x, y, pack(rgb(76, 128, 132)))
			end
		end
	end
	shelf(canvas, 244, 100, 48, FLOOR, 0.45, 3)
	shelf(canvas, 446, 100, 48, FLOOR, 0.45, 8)
	shelf(canvas, 158, 58, 78, FLOOR + 6, 0.2, 1)
	shelf(canvas, 502, 58, 78, FLOOR + 6, 0.2, 6)
	shelf(canvas, 52, 18, 96, FLOOR + 16, 0, 4)
	shelf(canvas, 590, 18, 96, FLOOR + 16, 0, 9)

	-- The floor: checkered, with a long carpet.
	local pale, dim = pack(rgb(48, 58, 82)), pack(rgb(34, 42, 66))
	local trim, carpet = pack(rgb(226, 176, 90)), pack(rgb(132, 44, 66))
	for y = FLOOR, Brush.H - 1 do
		local depth = 1 + (y - FLOOR) / 26
		for x = 0, Brush.W - 1 do
			local column = math.floor((x - cx) / (17 * depth))
			local row = math.floor(math.log(depth) * 8)
			local color = if (column + row) % 2 == 0 then pale else dim
			if math.abs(x - cx) < 44 * depth then
				color = if math.abs(x - cx) > 38 * depth then trim else carpet
			end
			Paint.set(canvas, x, y, color)
		end
	end
	Paint.rect(canvas, 0, FLOOR, Brush.W, 2, pack(rgb(98, 120, 134)))

	-- A ladder somebody left, a desk lamp's worth of candles, and the staff.
	for _, x in { 196, 214 } do
		Brush.line(canvas, x, 88, x + 18, FLOOR + 10, 3, pack(rgb(214, 156, 98)))
	end
	for i = 0, 9 do
		Paint.rect(canvas, 198 + i * 2, 98 + i * 18, 18, 3, pack(rgb(180, 120, 78)))
	end
	for _, candle in { { 300, 250 }, { 436, 250 }, { 284, 96 }, { 466, 92 } } do
		Brush.disc(canvas, candle[1], candle[2] - 6, 5, pack(rgb(255, 220, 120)), pack(rgb(150, 120, 96)))
		Paint.rect(canvas, candle[1] - 2, candle[2], 5, 13, pack(rgb(250, 240, 220)))
		Paint.rect(canvas, candle[1], candle[2] - 9, 2, 8, pack(rgb(255, 252, 220)))
	end
	flyer(canvas, 298, 148, 20, SPINES[1])
	flyer(canvas, 442, 172, 24, SPINES[3])
	flyer(canvas, 352, 66, 15, SPINES[4])
	flyer(canvas, 522, 46, 18, SPINES[2])
	flyer(canvas, 172, 40, 16, SPINES[5])
	ghost(canvas, 344, 206, 24, 1, true)
	ghost(canvas, 408, 226, 17, -1)
	ghost(canvas, 122, 250, 20, 1)
	ghost(canvas, 548, 232, 19, -1)
end
