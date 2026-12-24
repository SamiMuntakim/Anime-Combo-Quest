--!strict
-- The Great Kite Race: a windy green coast with windmills, and a sky so full of
-- kites that the clouds have to queue.

local Brush = require("./Brush")
local Paint = require("../Paint")

local rgb, pack = Color3.fromRGB, Paint.pack
local INK = pack(rgb(30, 44, 84))

-- A diamond kite with a cross, and a tail of bows that blows to the left.
local function kite(canvas: Paint.Canvas, x: number, y: number, size: number, a: Color3, b: Color3, sway: number)
	local tall = size * 3 // 2
	Brush.poly(canvas, { x, y - size - 2, x + size + 2, y, x, y + tall + 2, x - size - 2, y }, INK)
	Brush.poly(canvas, { x, y - size, x + size, y, x, y }, pack(a:Lerp(Color3.new(1, 1, 1), 0.25)))
	Brush.poly(canvas, { x, y - size, x, y, x - size, y }, pack(b))
	Brush.poly(canvas, { x, y, x + size, y, x, y + tall }, pack(b))
	Brush.poly(canvas, { x, y, x, y + tall, x - size, y }, pack(a))
	Brush.line(canvas, x, y - size, x, y + tall, 1, INK)
	Brush.line(canvas, x - size, y, x + size, y, 1, INK)
	for i = 0, size * 4 do
		local tx = x - i // 2
		local ty = y + tall + i + math.floor(math.sin(i / 9 + sway) * 5)
		Paint.rect(canvas, tx, ty, 2, 1, INK)
		if i % 13 == 8 then
			local color = pack(if i % 26 == 8 then a else b)
			Paint.rect(canvas, tx - 5, ty - 2, 4, 5, color)
			Paint.rect(canvas, tx + 3, ty - 2, 4, 5, color)
		end
	end
end

local function windmill(canvas: Paint.Canvas, x: number, base: number, tall: number, turn: number)
	local wall, shade, roof = pack(rgb(250, 240, 220)), pack(rgb(206, 196, 196)), pack(rgb(206, 78, 70))
	local half = tall // 5
	Brush.poly(
		canvas,
		{ x - half, base, x - half * 2 // 3, base - tall, x + half * 2 // 3, base - tall, x + half, base },
		wall
	)
	Brush.poly(canvas, { x + 2, base, x + 2, base - tall, x + half * 2 // 3, base - tall, x + half, base }, shade)
	Brush.poly(canvas, { x - half, base - tall, x, base - tall - half, x + half, base - tall }, roof)
	Paint.rect(canvas, x - 3, base - 12, 7, 12, INK)
	Paint.rect(canvas, x - 2, base - tall // 2 - 4, 5, 6, INK)
	local cy = base - tall + 2
	for i = 0, 3 do
		local angle = turn + i * math.pi / 2
		local dx, dy = math.cos(angle), math.sin(angle)
		local long = tall * 0.62
		Brush.poly(canvas, {
			x + dx * 6,
			cy + dy * 6,
			x + dx * long,
			cy + dy * long,
			x + dx * long - dy * 8,
			cy + dy * long + dx * 8,
			x + dx * 6 - dy * 8,
			cy + dy * 6 + dx * 8,
		}, pack(rgb(255, 252, 240)))
		Brush.line(canvas, x, cy, x + dx * long, cy + dy * long, 2, INK)
	end
	Brush.disc(canvas, x, cy, 4, INK)
end

return function(canvas: Paint.Canvas)
	local horizon = 246
	Brush.sky(canvas, 0, horizon, { rgb(48, 128, 224), rgb(88, 176, 242), rgb(150, 216, 248), rgb(232, 246, 232) })
	Brush.disc(canvas, 500, 92, 26, pack(rgb(255, 250, 206)), pack(rgb(176, 226, 244)))
	local white, shade = pack(rgb(252, 254, 255)), pack(rgb(198, 226, 246))
	Brush.cloud(canvas, 300, 196, 150, white, shade)
	Brush.cloud(canvas, 150, 120, 96, white, shade)
	Brush.cloud(canvas, 560, 176, 120, white, shade)
	Brush.cloud(canvas, 440, 60, 70, white, shade)
	-- Gusts: long strokes that curl at the end.
	for i, gust in { { 210, 84, 120 }, { 380, 166, 110 }, { 90, 176, 90 }, { 470, 124, 90 } } do
		local x, y, long = gust[1], gust[2], gust[3]
		Paint.rect(canvas, x, y, long, 2, white)
		Paint.rect(canvas, x + 18, y + 5, long * 2 // 3, 1, white)
		for a = 0, 22 do
			local angle = -math.pi / 2 + a / 22 * math.pi * 1.6
			local r = 8 + i % 2 * 3
			Paint.rect(
				canvas,
				math.round(x + long + math.cos(angle) * r),
				math.round(y - r - math.sin(angle) * r),
				2,
				2,
				white
			)
		end
	end

	-- Sea, then hills one before another.
	Paint.rect(canvas, 0, horizon - 14, Brush.W, 30, pack(rgb(58, 140, 206)))
	for i = 0, 24 do
		Paint.rect(canvas, i * 97 % 640, horizon - 12 + i * 5 % 14, 16, 1, pack(rgb(190, 230, 246)))
	end
	Brush.ridge(canvas, 300, pack(rgb(122, 196, 120)), function(x)
		return 66 + 24 * math.sin(x / 88 + 0.6) + 8 * math.sin(x / 31)
	end)
	windmill(canvas, 430, 232, 62, 0.5)
	windmill(canvas, 212, 214, 48, 1.1)
	Brush.ridge(canvas, 330, pack(rgb(84, 166, 98)), function(x)
		return 66 + 18 * math.sin(x / 70 + 3) + 5 * math.sin(x / 19)
	end)
	Brush.ridge(canvas, Brush.H, pack(rgb(50, 128, 84)), function(x)
		return 66 + 10 * math.sin(x / 52 + 1) + 4 * math.sin(x / 13)
	end)
	for i = 0, 90 do -- grass, all bent the same way
		local x, y = i * 71 % 640, 292 + i * 37 % 66
		Brush.line(canvas, x, y, x + 5, y - 5, 1, pack(if i % 3 == 0 then rgb(150, 214, 122) else rgb(34, 100, 76)))
	end

	local red, yellow, teal = rgb(236, 72, 80), rgb(255, 214, 84), rgb(46, 190, 178)
	local violet, paper, orange = rgb(142, 96, 222), rgb(252, 250, 240), rgb(255, 146, 62)
	for _, line in { { 366, 118, 330, 330 }, { 280, 74, 240, 330 }, { 508, 156, 420, 330 }, { 146, 70, 60, 330 } } do
		Brush.line(canvas, line[1], line[2], line[3], line[4], 1, pack(rgb(236, 246, 252)))
	end
	kite(canvas, 146, 66, 17, violet, yellow, 1)
	kite(canvas, 280, 72, 13, teal, paper, 2)
	kite(canvas, 508, 152, 18, orange, violet, 0)
	kite(canvas, 590, 70, 12, teal, yellow, 3)
	kite(canvas, 366, 112, 30, red, paper, 1.4)
end
