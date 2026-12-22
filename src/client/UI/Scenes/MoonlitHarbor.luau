--!strict
-- Moonlit Harbor: a full moon over still water, boats asleep at their ropes.

local Brush = require("./Brush")
local Paint = require("../Paint")

local rgb, pack = Color3.fromRGB, Paint.pack

local SEA = 206

local function boat(canvas: Paint.Canvas, x: number, y: number, size: number, hull: number, sail: number, lamp: Color3)
	for i = 0, size // 4 do
		Paint.rect(canvas, x - size // 2 + i, y + i, size - i * 2, 1, hull)
	end
	Paint.rect(canvas, x, y - size, 2, size, hull)
	Paint.rect(canvas, x - size // 3, y - size * 3 // 4, size * 2 // 3, 1, hull)
	for i = 0, size * 2 // 3 do
		Paint.rect(canvas, x + 4, y - size + i + 4, i // 2, 1, sail)
	end
	Brush.lantern(canvas, x - size // 3, y - size * 3 // 4, 8, lamp, rgb(255, 244, 200))
end

return function(canvas: Paint.Canvas)
	Brush.sky(canvas, 0, SEA, { rgb(6, 14, 40), rgb(12, 34, 74), rgb(20, 72, 116), rgb(64, 138, 166) })
	Brush.stars(canvas, 90, 170, pack(rgb(196, 226, 244)))
	Brush.disc(canvas, 340, 120, 62, pack(rgb(238, 244, 250)), pack(rgb(70, 130, 170)))
	for _, crater in { { 320, 104, 10 }, { 358, 136, 13 }, { 352, 92, 6 } } do
		Brush.disc(canvas, crater[1], crater[2], crater[3], pack(rgb(208, 222, 236)))
	end
	Brush.ridge(canvas, SEA, pack(rgb(16, 48, 88)), function(x)
		return math.max(0, 34 + 26 * math.cos(x / 100) + 7 * math.sin(x / 17))
	end)
	Brush.sky(canvas, SEA, Brush.H, { rgb(24, 86, 122), rgb(14, 54, 92), rgb(8, 26, 56) })
	Paint.rect(canvas, 0, SEA, Brush.W, 1, pack(rgb(150, 210, 224)))
	-- The moon's path on the water, in broken strokes.
	local silver, soft = pack(rgb(226, 240, 248)), pack(rgb(104, 168, 194))
	for row = 0, 36 do
		local y = SEA + 3 + row * 4
		local reach = 58 + row * 3 - (row * 31 % 23)
		local shift = row * 17 % 21 - 10
		Paint.rect(canvas, 340 - reach // 2 + shift, y, reach, 2, if row % 3 == 0 then soft else silver)
		local x = row * 97 % 560
		Paint.rect(canvas, x, y, 14 + row * 7 % 22, 1, soft)
	end
	local far, near = pack(rgb(14, 42, 76)), pack(rgb(6, 18, 42))
	boat(canvas, 214, SEA + 10, 46, far, pack(rgb(120, 170, 190)), rgb(250, 190, 90))
	boat(canvas, 486, SEA + 16, 58, far, pack(rgb(120, 170, 190)), rgb(250, 190, 90))
	boat(canvas, 96, SEA + 44, 92, near, pack(rgb(168, 204, 214)), rgb(90, 220, 190))
	-- The pier we stand on.
	Paint.rect(canvas, 0, 312, Brush.W, 48, pack(rgb(44, 34, 52)))
	Paint.rect(canvas, 0, 312, Brush.W, 3, pack(rgb(150, 160, 176)))
	for i = 0, 26 do
		Paint.rect(canvas, i * 25, 316, 1, 44, pack(rgb(24, 20, 38)))
	end
	for i = 0, 4 do
		Paint.rect(canvas, 30 + i * 146, 292, 12, 24, near)
		Paint.rect(canvas, 28 + i * 146, 290, 16, 4, pack(rgb(130, 146, 170)))
	end
end
