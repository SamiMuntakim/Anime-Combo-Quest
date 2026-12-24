--!strict
-- Insert Coin: a dark arcade at midnight. Every machine is on, and the biggest
-- screen is playing against itself.

local Brush = require("./Brush")
local Paint = require("../Paint")

local rgb, pack = Color3.fromRGB, Paint.pack
local FLOOR = 250

local INVADER = {
	-- A grumpy flying onion.
	".....#.....",
	"....##.....",
	"...#####...",
	".#########.",
	"##..###..##",
	"###.###.###",
	".####.####.",
	"...#...#...",
}

local function invader(canvas: Paint.Canvas, x: number, y: number, size: number, color: number)
	for row, line in INVADER do
		for column = 1, #line do
			if string.sub(line, column, column) == "#" then
				Paint.rect(canvas, x + (column - 1) * size, y + (row - 1) * size, size, size, color)
			end
		end
	end
end

local function machine(
	canvas: Paint.Canvas,
	x: number,
	base: number,
	scale: number,
	body: Color3,
	glow: Color3,
	game: number
)
	local w, h = math.floor(44 * scale), math.floor(104 * scale)
	local top = base - h
	local dark, main, light = pack(body:Lerp(rgb(8, 6, 24), 0.55)), pack(body), pack(body:Lerp(glow, 0.5))
	Paint.rect(canvas, x - 2, top - 2, w + 4, h + 2, pack(rgb(8, 6, 24)))
	Paint.rect(canvas, x, top, w, h, main)
	Paint.rect(canvas, x, top, 4, h, light)
	Paint.rect(canvas, x + w - 5, top, 5, h, dark)
	-- A lit sign, the screen, a slanted desk and a coin door.
	Paint.rect(canvas, x + 4, top + 4, w - 9, 13 * scale // 1, pack(glow))
	Paint.rect(canvas, x + 8, top + 8, w - 17, 4, pack(glow:Lerp(Color3.new(1, 1, 1), 0.7)))
	local sy, sh = top + 22 * scale // 1, 32 * scale // 1
	Paint.rect(canvas, x + 5, sy, w - 11, sh, pack(rgb(10, 14, 34)))
	for i = 0, 11 do
		local px, py = x + 7 + (i * 13 + game * 5) % (w - 16), sy + 3 + (i * 7 + game * 3) % (sh - 6)
		Paint.rect(
			canvas,
			px,
			py,
			if game % 2 == 0 then 4 else 2,
			2,
			pack(if i % 3 == 0 then rgb(255, 240, 160) else glow)
		)
	end
	Paint.rect(canvas, x + 5, sy + sh - 4, w - 11, 2, pack(glow))
	local desk = sy + sh + 5
	Paint.rect(canvas, x - 4, desk, w + 8, 8, light)
	Paint.rect(canvas, x + 7, desk - 6, 3, 8, dark)
	Brush.disc(canvas, x + 8, desk - 7, 4, pack(rgb(240, 70, 80)))
	Paint.rect(canvas, x + w - 20, desk + 2, 5, 3, pack(rgb(255, 230, 90)))
	Paint.rect(canvas, x + w - 12, desk + 2, 5, 3, pack(rgb(90, 220, 255)))
	Paint.rect(canvas, x + w // 2 - 9, base - 30 * scale // 1, 18, 18 * scale // 1, dark)
	Paint.rect(canvas, x + w // 2 - 5, base - 25 * scale // 1, 3, 6, pack(rgb(255, 120, 90)))
	Paint.rect(canvas, x + w // 2 + 3, base - 25 * scale // 1, 3, 6, pack(rgb(255, 120, 90)))
end

return function(canvas: Paint.Canvas)
	Brush.sky(canvas, 0, FLOOR, { rgb(12, 8, 34), rgb(24, 14, 60), rgb(46, 22, 92) })
	-- Carpet pattern on the wall: triangles, circles and squiggles, very faint.
	for i = 0, 46 do
		local x, y = i * 113 % 640, 20 + i * 47 % 210
		local color = pack(({ rgb(66, 36, 122), rgb(34, 60, 118), rgb(92, 32, 106) })[i % 3 + 1])
		if i % 3 == 0 then
			Brush.poly(canvas, { x, y, x + 12, y + 16, x - 8, y + 14 }, color)
		elseif i % 3 == 1 then
			Brush.disc(canvas, x, y, 5, color)
		else
			for k = 0, 18 do
				Paint.rect(canvas, x + k, y + math.floor(math.sin(k / 3) * 3), 2, 2, color)
			end
		end
	end

	-- The big screen: a game of invaders in rows.
	local green, dim = pack(rgb(96, 245, 132)), pack(rgb(38, 120, 84))
	for grow = 10, 1, -1 do
		for x = 246 - grow, 486 + grow do
			for _, y in { 62 - grow, 212 + grow } do
				if Paint.halftone(x, y, (1 - grow / 11) * 0.9, 4) then
					Paint.set(canvas, x, y, dim)
				end
			end
		end
	end
	Paint.rect(canvas, 246, 62, 240, 150, pack(rgb(84, 90, 128)))
	Paint.rect(canvas, 246, 62, 240, 3, pack(rgb(150, 156, 196)))
	Paint.rect(canvas, 254, 70, 224, 134, pack(rgb(6, 14, 26)))
	for y = 70, 203, 3 do
		Paint.rect(canvas, 254, y, 224, 1, pack(rgb(10, 26, 38)))
	end
	for i = 0, 26 do
		Paint.rect(canvas, 258 + i * 61 % 214, 74 + i * 43 % 124, 1, 1, pack(rgb(150, 190, 210)))
	end
	local rows = { rgb(255, 96, 160), rgb(255, 214, 90), rgb(96, 245, 132) }
	for row = 1, 3 do
		for i = 0, 4 do
			if not (row == 3 and i == 1) then
				invader(canvas, 276 + i * 38 + row % 2 * 5, 78 + (row - 1) * 24, 2, pack(rows[row]))
			end
		end
	end
	Brush.disc(canvas, 325, 136, 5, pack(rgb(255, 240, 160)), pack(rgb(255, 150, 70)))
	for i = 0, 3 do -- shelters and the player's ship
		Paint.rect(canvas, 274 + i * 52, 172, 26, 9, green)
		Paint.rect(canvas, 282 + i * 52, 177, 10, 5, pack(rgb(6, 14, 26)))
	end
	Paint.rect(canvas, 320, 190, 18, 6, green)
	Paint.rect(canvas, 327, 185, 4, 5, green)
	Paint.rect(canvas, 328, 150, 2, 12, pack(rgb(255, 255, 255)))

	-- The floor: a glowing grid that runs to a point.
	Brush.sky(canvas, FLOOR, Brush.H, { rgb(38, 16, 84), rgb(22, 10, 58), rgb(12, 6, 36) })
	local pink = pack(rgb(230, 70, 190))
	for i = -16, 16 do
		Brush.line(canvas, 366 + i * 22, FLOOR, 366 + i * 74, Brush.H, 1, pink)
	end
	for i = 0, 7 do
		Paint.rect(canvas, 0, FLOOR + i * i * 2 + i, Brush.W, if i > 3 then 2 else 1, pink)
	end
	Paint.rect(canvas, 0, FLOOR - 2, Brush.W, 3, pack(rgb(255, 140, 230)))

	machine(canvas, 178, FLOOR + 6, 1.05, rgb(196, 48, 88), rgb(255, 150, 90), 1)
	machine(canvas, 500, FLOOR + 6, 1.05, rgb(40, 96, 190), rgb(90, 230, 255), 2)
	machine(canvas, 112, FLOOR + 18, 1.25, rgb(70, 50, 170), rgb(255, 110, 200), 3)
	machine(canvas, 562, FLOOR + 18, 1.25, rgb(36, 132, 96), rgb(170, 255, 120), 4)
	-- Coins somebody dropped.
	for _, coin in { { 292, 292 }, { 440, 300 }, { 356, 320 }, { 204, 318 }, { 510, 326 } } do
		Brush.disc(canvas, coin[1], coin[2], 6, pack(rgb(196, 122, 40)))
		Brush.disc(canvas, coin[1], coin[2] - 2, 6, pack(rgb(255, 216, 90)))
		Paint.rect(canvas, coin[1] - 1, coin[2] - 5, 2, 6, pack(rgb(255, 246, 190)))
	end
end
