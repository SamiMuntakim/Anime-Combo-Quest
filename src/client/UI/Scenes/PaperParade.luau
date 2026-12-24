--!strict
-- The Paper Parade: a town folded out of paper. Every hill is a torn sheet, and
-- the biggest crane anybody ever folded flies over it.

local Brush = require("./Brush")
local Paint = require("../Paint")

local rgb, pack = Color3.fromRGB, Paint.pack
local WHITE, INK = Color3.new(1, 1, 1), rgb(88, 54, 70)

-- A sheet with a torn edge: a white rim along the top and a soft shadow above.
local function sheet(canvas: Paint.Canvas, color: Color3, bottom: number, height: (number) -> number)
	local shadow, rim, face = pack(color:Lerp(INK, 0.45)), pack(color:Lerp(WHITE, 0.75)), pack(color)
	for x = 0, Brush.W - 1 do
		local tear = (x * 7 % 5) // 2 + (x * 3 % 7) // 3
		local top = bottom - math.floor(height(x)) - tear
		for i = 1, 5 do
			if Paint.dither(x, top - i, 0.6 - i * 0.1) then
				Paint.set(canvas, x, top - i, shadow)
			end
		end
		Paint.rect(canvas, x, top, 1, 3, rim)
		Paint.rect(canvas, x, top + 3, 1, bottom - top - 3, face)
	end
end

-- A house: a box folded once, with a darker side and a roof in two tones.
local function house(canvas: Paint.Canvas, x: number, base: number, w: number, h: number, wall: Color3, roof: Color3)
	local side = w // 3
	Paint.rect(canvas, x, base - h, w, h, pack(wall))
	Brush.poly(
		canvas,
		{ x + w, base, x + w, base - h, x + w + side, base - h - 6, x + w + side, base - 6 },
		pack(wall:Lerp(INK, 0.28))
	)
	Brush.poly(canvas, { x - 5, base - h, x + w // 2, base - h - w // 2, x + w + 3, base - h }, pack(roof))
	Brush.poly(canvas, {
		x + w + 3,
		base - h,
		x + w // 2,
		base - h - w // 2,
		x + w // 2 + side,
		base - h - w // 2 - 6,
		x + w + side + 5,
		base - h - 6,
	}, pack(roof:Lerp(INK, 0.3)))
	Paint.rect(canvas, x + w // 2 - 4, base - 16, 9, 16, pack(wall:Lerp(INK, 0.6)))
	for i = 0, 1 do
		Paint.rect(canvas, x + 4 + i * (w - 15), base - h + 6, 8, 8, pack(rgb(255, 236, 160)))
		Paint.rect(canvas, x + 7 + i * (w - 15), base - h + 6, 1, 8, pack(wall:Lerp(INK, 0.6)))
	end
end

return function(canvas: Paint.Canvas)
	-- The sky is construction paper with a fold in it.
	local front, back = rgb(156, 218, 222), rgb(142, 206, 214)
	local plain = { pack(front), pack(back) }
	local bright = { pack(front:Lerp(WHITE, 0.3)), pack(back:Lerp(WHITE, 0.3)) }
	for y = 0, Brush.H - 1 do
		for x = 0, Brush.W - 1 do
			local grain = (x * 13 + y * 7 + x * y % 11) % 23 == 0
			local side = if x + y * 0.3 > 420 then 2 else 1
			Paint.set(canvas, x, y, if grain then bright[side] else plain[side])
		end
	end
	-- A pleated sun.
	for i = 0, 23 do
		local a, b = i / 24 * math.pi * 2, (i + 1) / 24 * math.pi * 2
		Brush.poly(canvas, {
			508,
			106,
			508 + math.cos(a) * 46,
			106 + math.sin(a) * 46,
			508 + math.cos(b) * 46,
			106 + math.sin(b) * 46,
		}, pack(if i % 2 == 0 then rgb(255, 206, 88) else rgb(246, 168, 66)))
	end
	Brush.disc(canvas, 508, 106, 11, pack(rgb(255, 238, 176)))
	-- Clouds cut with round scissors, on strings.
	for _, cloud in { { 170, 128, 96 }, { 300, 82, 70 }, { 590, 168, 84 } } do
		Paint.rect(canvas, cloud[1], 0, 1, cloud[2] - cloud[3] // 4, pack(rgb(230, 246, 246)))
		Brush.cloud(canvas, cloud[1] + 3, cloud[2] + 4, cloud[3], pack(rgb(112, 170, 184)), pack(rgb(112, 170, 184)))
		Brush.cloud(canvas, cloud[1], cloud[2], cloud[3], pack(rgb(254, 252, 246)), pack(rgb(236, 232, 226)))
	end

	sheet(canvas, rgb(238, 178, 168), 320, function(x)
		return 100 + 26 * math.sin(x / 74 + 1) + 6 * math.sin(x / 21)
	end)
	sheet(canvas, rgb(232, 122, 116), 330, function(x)
		return 80 + 20 * math.sin(x / 60 + 4) + 5 * math.sin(x / 17)
	end)
	local cream, mint, peach, sky = rgb(252, 240, 214), rgb(186, 224, 190), rgb(252, 206, 164), rgb(182, 208, 236)
	local red, navy, green = rgb(206, 66, 72), rgb(74, 92, 150), rgb(72, 148, 122)
	house(canvas, 254, 262, 40, 42, cream, red)
	house(canvas, 452, 260, 44, 50, mint, navy)
	house(canvas, 160, 266, 36, 34, sky, red)
	house(canvas, 536, 268, 40, 38, peach, green)
	house(canvas, 322, 266, 34, 30, peach, navy)

	-- The crane.
	local paper, shade, deep = pack(rgb(255, 253, 248)), pack(rgb(222, 214, 222)), pack(rgb(180, 168, 190))
	Brush.poly(canvas, { 336, 176, 296, 108, 384, 156 }, shade) -- far wing
	Brush.poly(canvas, { 330, 186, 266, 150, 318, 192 }, deep) -- tail
	Brush.poly(canvas, { 322, 184, 372, 158, 428, 184, 374, 214 }, paper) -- body
	Brush.poly(canvas, { 322, 184, 374, 214, 428, 184, 374, 192 }, shade)
	Brush.poly(canvas, { 406, 188, 462, 126, 472, 132, 424, 190 }, paper) -- neck
	Brush.poly(canvas, { 414, 190, 468, 130, 472, 132, 424, 190 }, deep)
	Brush.poly(canvas, { 460, 126, 474, 124, 498, 142, 470, 136 }, pack(rgb(236, 92, 88))) -- head
	Brush.poly(canvas, { 346, 178, 398, 76, 410, 182 }, paper) -- near wing
	Brush.poly(canvas, { 380, 180, 398, 76, 410, 182 }, shade)
	Brush.line(canvas, 372, 180, 398, 78, 1, deep)

	-- Bunting, and the sheets we stand on.
	Brush.cord(canvas, { 0, 50 }, { 640, 58 }, 30, pack(INK), 22, function(x, y, i)
		local color = ({ red, rgb(255, 206, 88), green, navy })[i % 4 + 1]
		Brush.poly(canvas, { x - 9, y, x + 9, y, x, y + 16 }, pack(color))
		Brush.poly(canvas, { x, y, x + 9, y, x, y + 16 }, pack(color:Lerp(INK, 0.25)))
	end)
	sheet(canvas, rgb(250, 224, 176), 350, function(x)
		return 88 + 4 * math.sin(x / 47)
	end)
	sheet(canvas, rgb(240, 188, 130), Brush.H, function(x)
		return 56 + 5 * math.sin(x / 33 + 2)
	end)
	sheet(canvas, rgb(214, 138, 104), Brush.H, function(x)
		return 24 + 5 * math.sin(x / 41 + 5)
	end)
end
