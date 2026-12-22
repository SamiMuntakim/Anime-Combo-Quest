--!strict
-- Snow Lantern Festival: a sleeping town under a big moon, snow on every roof,
-- and strings of paper lanterns, the only warm thing in the picture.

local Brush = require("./Brush")
local Paint = require("../Paint")

local rgb, pack = Color3.fromRGB, Paint.pack

return function(canvas: Paint.Canvas)
	local ground = 262
	Brush.sky(canvas, 0, ground, {
		rgb(12, 16, 50),
		rgb(22, 32, 86),
		rgb(40, 62, 132),
		rgb(76, 110, 180),
		rgb(140, 172, 222),
	})
	Brush.stars(canvas, 70, 150, pack(rgb(200, 216, 255)))
	Brush.disc(canvas, 330, 128, 54, pack(rgb(236, 243, 255)), pack(rgb(112, 146, 210)))
	for _, crater in { { 312, 116, 9 }, { 344, 142, 12 }, { 346, 106, 5 }, { 318, 150, 5 } } do
		Brush.disc(canvas, crater[1], crater[2], crater[3], pack(rgb(208, 220, 246)))
	end

	local snow, shade = pack(rgb(226, 238, 255)), pack(rgb(168, 194, 236))
	Brush.ridge(canvas, ground, pack(rgb(92, 126, 192)), function(x)
		return 48 + 26 * math.sin(x / 57) + 14 * math.sin(x / 23 + 1)
	end)
	Brush.ridge(canvas, ground, pack(rgb(58, 84, 152)), function(x)
		return 24 + 14 * math.sin(x / 41 + 3) + 8 * math.sin(x / 15)
	end)
	local wall, near, lamp = pack(rgb(36, 50, 108)), pack(rgb(24, 34, 80)), pack(rgb(255, 206, 110))
	Brush.tower(canvas, 206, ground, 74, 3, wall, lamp, snow)
	Brush.tower(canvas, 452, ground, 86, 3, wall, lamp, snow)
	Brush.tower(canvas, 104, ground + 4, 110, 2, near, lamp, snow)
	Brush.tower(canvas, 556, ground + 4, 104, 4, near, lamp, snow)
	Brush.tower(canvas, 14, ground + 4, 90, 3, near, lamp, snow)
	Brush.tower(canvas, 634, ground + 4, 80, 2, near, lamp, snow)

	-- Snow lies in soft banks, darker towards the viewer.
	Paint.rect(canvas, 0, ground, Brush.W, Brush.H - ground, shade)
	Brush.ridge(canvas, ground + 26, snow, function(x)
		return 28 + 5 * math.sin(x / 31) + 3 * math.sin(x / 11 + 2)
	end)
	for i, color in { rgb(176, 202, 242), rgb(132, 164, 220), rgb(88, 120, 188), rgb(54, 78, 146) } do
		Brush.ridge(canvas, Brush.H, pack(color), function(x)
			return 84 - i * 18 + 5 * math.sin(x / (37 + i * 9) + i * 2)
		end)
	end

	local cord = pack(rgb(20, 24, 60))
	local red, gold = rgb(226, 74, 58), rgb(250, 160, 60)
	local hot = rgb(255, 240, 170)
	local function hang(size: number)
		return function(x: number, y: number, i: number)
			Brush.lantern(canvas, x, y, size, if i % 2 == 0 then gold else red, hot)
		end
	end
	Brush.cord(canvas, { 0, 62 }, { 330, 40 }, 34, cord, 6, hang(17))
	Brush.cord(canvas, { 330, 40 }, { 640, 66 }, 36, cord, 6, hang(17))
	Brush.cord(canvas, { 40, 0 }, { 640, 6 }, 30, cord, 9, hang(11))
end
