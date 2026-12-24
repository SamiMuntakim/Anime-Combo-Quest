--!strict
-- The Blank Page from above: a drawing table with a manga page on it. The road
-- starts in panels full of colour, goes through grey screen tone, and ends at the
-- top left, where the Editor's desk lamp shines on paper with nothing on it yet.

local Paint = require("../../../UI/Paint")
local Pen = require("./Pen")

local rgb, pack = Color3.fromRGB, Paint.pack

local W, H = 294, 168

local INK, PAPER, PENCIL, FAINT =
	pack(rgb(46, 40, 66)), pack(rgb(222, 214, 200)), pack(rgb(140, 134, 148)), pack(rgb(198, 190, 180))

-- Screen tone over a box; `strength` is 0..1 at each place.
local function tone(
	canvas: Paint.Canvas,
	box: { number },
	color: number,
	cell: number,
	strength: (x: number, y: number) -> number
)
	for y = box[2], box[2] + box[4] - 1 do
		for x = box[1], box[1] + box[3] - 1 do
			if Paint.halftone(x, y, strength(x, y), cell) then
				Paint.set(canvas, x, y, color)
			end
		end
	end
end

local function line(canvas: Paint.Canvas, x0: number, y0: number, x1: number, y1: number, color: number, wide: number?)
	local steps = math.max(math.abs(x1 - x0), math.abs(y1 - y0), 1)
	for i = 0, steps do
		local x, y = math.round(x0 + (x1 - x0) * i / steps), math.round(y0 + (y1 - y0) * i / steps)
		Paint.rect(canvas, x, y, wide or 1, 1, color)
	end
end

local function border(canvas: Paint.Canvas, box: { number }, color: number, wide: number)
	local x, y, w, h = box[1], box[2], box[3], box[4]
	Paint.rect(canvas, x, y, w, wide, color)
	Paint.rect(canvas, x, y + h - wide, w, wide, color)
	Paint.rect(canvas, x, y, wide, h, color)
	Paint.rect(canvas, x + w - wide, y, wide, h, color)
end

-- A speech bubble with nothing in it.
local function bubble(canvas: Paint.Canvas, cx: number, cy: number, w: number, h: number, tail: number)
	for y = cy - h - 1, cy + h + 1 do
		for x = cx - w - 1, cx + w + 1 do
			local far = ((x - cx) / (w + 1)) ^ 2 + ((y - cy) / (h + 1)) ^ 2
			local inner = ((x - cx) / w) ^ 2 + ((y - cy) / h) ^ 2
			if inner <= 1 then
				Paint.set(canvas, x, y, pack(rgb(246, 240, 228)))
			elseif far <= 1 then
				Paint.set(canvas, x, y, INK)
			end
		end
	end
	for row = 0, 5 do
		local at = cx + tail * row // 3
		Paint.rect(canvas, at - 3 + row // 2, cy + h - 1 + row, 7 - row, 1, INK)
		if row < 5 then
			Paint.rect(canvas, at - 2 + row // 2, cy + h - 1 + row, 5 - row, 1, pack(rgb(246, 240, 228)))
		end
	end
end

-- The top of the page: a town of pencil lines around the Editor's tower.
local BLANK = { 5, 5, 284, 54 }

local function drafts(canvas: Paint.Canvas)
	Paint.rect(canvas, BLANK[1], BLANK[2], BLANK[3], BLANK[4], pack(rgb(232, 225, 212)))
	for x = 14, W - 8, 14 do -- drawing paper
		Paint.rect(canvas, x, 7, 1, 50, pack(rgb(218, 214, 212)))
	end
	for y = 13, 57, 11 do
		Paint.rect(canvas, 7, y, 280, 1, pack(rgb(218, 214, 212)))
	end
	tone(canvas, { 150, 26, 137, 32 }, FAINT, 6, function(x, y)
		return math.clamp((x - 150) / 200, 0, 1) * math.clamp((y - 20) / 40, 0, 1)
	end)
	for _, house in { { 122, 20, 15 }, { 150, 26, 22 }, { 184, 22, 30 }, { 214, 30, 20 }, { 252, 26, 26 } } do
		local x, w, tall = house[1], house[2], house[3]
		line(canvas, x, 57 - tall, x, 57, PENCIL)
		line(canvas, x + w, 57 - tall, x + w, 57, PENCIL)
		line(canvas, x - 2, 57 - tall, x + w + 2, 57 - tall, PENCIL)
		line(canvas, x - 3, 57 - tall, x + w // 2, 48 - tall, PENCIL)
		line(canvas, x + w + 3, 57 - tall, x + w // 2, 48 - tall, PENCIL)
		border(canvas, { x + w // 2 - 2, 62 - tall, 5, 6 }, PENCIL, 1)
	end
	line(canvas, 116, 51, 236, 12, FAINT)
	line(canvas, 178, 9, 282, 54, FAINT)
	border(canvas, BLANK, INK, 2)
	-- Sharpened this morning. It has only drawn one line so far.
	line(canvas, 26, 47, 84, 47, PENCIL)
	for i = 0, 40 do
		local x, y = 86 + i // 2, 46 - i
		if i < 6 then
			Paint.rect(canvas, x - i // 3, y, 1 + i // 2, 1, if i < 2 then INK else pack(rgb(226, 188, 146)))
		else
			Paint.rect(canvas, x - 2, y, 2, 1, pack(rgb(236, 192, 92)))
			Paint.rect(canvas, x, y, 2, 1, pack(rgb(206, 156, 66)))
			Paint.rect(canvas, x + 2, y, 1, 1, pack(rgb(170, 122, 52)))
		end
	end
	Paint.rect(canvas, 103, 5, 6, 2, pack(rgb(218, 142, 152)))
end

-- The middle row: two panels in screen tone, with one colour each.
local function tones(canvas: Paint.Canvas)
	local left, right = { 5, 63, 138, 46 }, { 147, 63, 142, 46 }
	Paint.rect(canvas, left[1], left[2], left[3], left[4], pack(rgb(186, 180, 190)))
	tone(canvas, left, pack(rgb(160, 154, 170)), 5, function(_, y)
		return (109 - y) / 50
	end)
	-- The night train, in ink wash.
	local car, roof, lamp = pack(rgb(96, 90, 116)), pack(rgb(130, 124, 148)), pack(rgb(240, 200, 118))
	for _, x in { 12, 44, 76 } do
		Paint.rect(canvas, x, 77, 30, 13, car)
		Paint.rect(canvas, x, 75, 30, 2, roof)
		for i = 0, 3 do
			Paint.rect(canvas, x + 3 + i * 7, 80, 4, 5, lamp)
		end
		Paint.rect(canvas, x + 4, 90, 4, 3, INK)
		Paint.rect(canvas, x + 22, 90, 4, 3, INK)
	end
	Paint.rect(canvas, 108, 72, 10, 18, car)
	Paint.rect(canvas, 118, 79, 16, 11, pack(rgb(80, 74, 102)))
	Paint.rect(canvas, 128, 71, 4, 8, INK)
	for i, spot in { { 126, 67 }, { 117, 66 }, { 106, 68 } } do
		Paint.rect(canvas, spot[1], spot[2], 6 + i * 2, 3, pack(rgb(222, 216, 214)))
	end
	for _, x in { 110, 120, 129 } do
		Paint.rect(canvas, x, 90, 4, 3, INK)
	end
	Paint.rect(canvas, 7, 93, 134, 2, INK)
	for x = 9, 138, 9 do
		Paint.rect(canvas, x, 95, 4, 2, pack(rgb(116, 108, 130)))
	end

	-- A city street under half a sky.
	Pen.sky(canvas, 64, 108, { rgb(128, 160, 196), rgb(172, 188, 204), rgb(206, 202, 200) })
	Paint.rect(canvas, 0, 63, 147, 0, INK)
	for i, x in { 152, 172, 190, 214, 234, 258, 274 } do
		local tall, w = 16 + i * 13 % 17, 14 + i % 3 * 3
		local wall = if i % 2 == 0 then rgb(150, 150, 176) else rgb(132, 134, 164)
		Paint.rect(canvas, x, 100 - tall, w, tall, pack(wall))
		Paint.rect(canvas, x + w - 3, 100 - tall, 3, tall, pack(rgb(108, 106, 140)))
		for y = 103 - tall, 95, 5 do
			for at = x + 2, x + w - 6, 5 do
				Paint.rect(canvas, at, y, 2, 2, if (at + y) % 3 == 0 then lamp else pack(rgb(196, 198, 212)))
			end
		end
	end
	Paint.rect(canvas, 147, 99, 142, 10, pack(rgb(160, 156, 170)))
	Paint.rect(canvas, 147, 99, 142, 1, pack(rgb(214, 208, 206)))
	return left, right
end

-- The bottom row, finished: Redwake's sea and Duskveil's hills in full colour.
local function colours(canvas: Paint.Canvas)
	local box = { 5, 113, 284, 50 }
	Pen.sky(canvas, 113, 132, { rgb(232, 124, 124), rgb(250, 170, 120), rgb(255, 216, 142) })
	Pen.disc(canvas, 148, 131, 9, pack(rgb(255, 242, 196)), pack(rgb(255, 224, 160)))
	Pen.land(canvas, H, pack(rgb(92, 142, 116)), pack(rgb(160, 198, 128)), function(x)
		return if x > 196 then 134 - (x - 196) * 0.1 + Pen.wave(x, 2) * 0.6 else nil
	end)
	Pen.sky(canvas, 134, 163, { rgb(96, 158, 196), rgb(64, 122, 178), rgb(48, 96, 156) })
	local foam, glint = pack(rgb(176, 214, 230)), pack(rgb(255, 226, 160))
	for i = 0, 46 do
		Paint.rect(canvas, (i * 53 + 9) % 200, 136 + i * 7 % 25, 5 + i % 4, 1, if i % 6 == 0 then glint else foam)
	end
	Pen.land(canvas, H, pack(rgb(112, 164, 108)), pack(rgb(186, 214, 128)), function(x)
		return if x > 176 then 139 + math.max(0, 196 - x) * 1.2 + Pen.wave(x, 4) * 0.5 else nil
	end)
	for i, x in { 216, 242, 264 } do
		Pen.house(canvas, x, 141, 16 + i % 2 * 4, 9, {
			wall = rgb(214, 170, 140),
			roof = if i == 2 then rgb(86, 120, 178) else rgb(196, 86, 92),
			window = rgb(255, 232, 150),
		}, i ~= 2)
	end
	-- Rosa's ship, on its way into the next panel.
	local hull, sail = pack(rgb(110, 58, 66)), pack(rgb(206, 72, 80))
	for row = 0, 5 do
		Paint.rect(canvas, 100 + row, 133 + row, 32 - row * 2, 1, hull)
	end
	for _, part in { { 107, 13, 9 }, { 117, 17, 12 } } do
		Paint.rect(canvas, part[1] + part[3] // 2, 133 - part[2], 1, part[2], hull)
		Paint.rect(canvas, part[1], 134 - part[2], part[3], part[2] - 4, sail)
	end
	return box
end

return function(canvas: Paint.Canvas)
	Paint.rect(canvas, 0, 0, W, H, PAPER)
	local sea = colours(canvas)
	local train, city = tones(canvas)
	-- What was painted over the edges is trimmed off: the gutters stay clean.
	for _, gap in
		{
			{ 0, 59, W, 4 },
			{ 0, 109, W, 4 },
			{ 143, 59, 4, 54 },
			{ 0, 59, 5, 109 },
			{ 289, 59, 5, 109 },
			{ 0, 163, W, 5 },
		}
	do
		Paint.rect(canvas, gap[1], gap[2], gap[3], gap[4], PAPER)
	end
	border(canvas, sea, INK, 2)
	border(canvas, train, INK, 2)
	border(canvas, city, INK, 2)
	drafts(canvas)
	bubble(canvas, 236, 20, 17, 8, -4)
	bubble(canvas, 143, 70, 13, 6, 3)
	-- Paint that ran over the borders. Nobody minds.
	for i, spot in { { 40, 110 }, { 47, 111 }, { 182, 109 }, { 270, 111 }, { 276, 109 }, { 214, 60 } } do
		local colors = { rgb(214, 92, 92), rgb(84, 142, 190), rgb(240, 196, 96), rgb(120, 172, 112) }
		local size = 2 + i % 3
		Paint.rect(canvas, spot[1], spot[2], size + 2, size, pack(colors[i % 4 + 1]))
		Paint.rect(canvas, spot[1] + 1, spot[2] - 1, size, size + 2, pack(colors[i % 4 + 1]))
	end
end
