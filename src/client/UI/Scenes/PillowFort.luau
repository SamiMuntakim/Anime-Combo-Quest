--!strict
-- The Pillow Fort Siege: a bedroom at night as big as a battlefield, with a
-- fortress of pillows and a patchwork roof.

local Brush = require("./Brush")
local Paint = require("../Paint")

local rgb, pack = Color3.fromRGB, Paint.pack
local WHITE = Color3.new(1, 1, 1)
local FLOOR = 262

-- One plump pillow: fat in the middle, pointy ears.
local function pillow(
	canvas: Paint.Canvas,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3,
	stripes: boolean?
)
	local ink, light, base, dark =
		pack(color:Lerp(rgb(40, 20, 70), 0.6)),
		pack(color:Lerp(WHITE, 0.4)),
		pack(color),
		pack(color:Lerp(rgb(60, 30, 100), 0.28))
	for row = 0, h - 1 do
		local a = (row + 0.5) / h * 2 - 1
		local pinch = math.floor((a * a) * 4)
		local ear = if row < 3 or row > h - 4 then -3 else pinch
		local from, to = x + ear, x + w - ear
		Paint.rect(canvas, from - 1, y + row, to - from + 2, 1, ink)
		Paint.rect(
			canvas,
			from,
			y + row,
			to - from,
			1,
			if row < h // 4 then light elseif row > h * 3 // 4 then dark else base
		)
		if stripes then
			for sx = from + 6, to - 5, 9 do
				Paint.rect(canvas, sx, y + row, 3, 1, light)
			end
		end
	end
	Paint.rect(canvas, x + 2, y - 1, w - 4, 1, ink)
	Paint.rect(canvas, x + 2, y + h, w - 4, 1, ink)
end

return function(canvas: Paint.Canvas)
	-- Wallpaper with faint moons, and a window onto the night.
	Brush.sky(canvas, 0, FLOOR, { rgb(48, 36, 92), rgb(66, 50, 118), rgb(92, 72, 146) })
	for row = 0, 7 do
		for column = 0, 16 do
			local x, y = column * 40 + row % 2 * 20, 12 + row * 32
			Paint.rect(canvas, x, y, 3, 3, pack(rgb(104, 84, 160)))
			Paint.rect(canvas, x + 1, y - 1, 1, 5, pack(rgb(104, 84, 160)))
		end
	end
	Paint.rect(canvas, 462, 60, 108, 118, pack(rgb(236, 224, 246)))
	Paint.rect(canvas, 468, 66, 96, 106, pack(rgb(18, 26, 74)))
	for i = 0, 14 do
		Paint.rect(canvas, 470 + i * 37 % 92, 70 + i * 29 % 98, 2, 2, pack(rgb(222, 230, 255)))
	end
	Brush.disc(canvas, 532, 104, 20, pack(rgb(255, 246, 208)))
	Brush.disc(canvas, 541, 98, 17, pack(rgb(18, 26, 74)))
	Paint.rect(canvas, 513, 66, 5, 106, pack(rgb(236, 224, 246)))
	Paint.rect(canvas, 468, 116, 96, 5, pack(rgb(236, 224, 246)))
	for side = -1, 1, 2 do -- curtains
		for i = 0, 26 do
			local x = 516 + side * (68 - i)
			Paint.rect(canvas, x, 50, 1, 142 - i, pack(if i % 8 < 4 then rgb(214, 96, 138) else rgb(182, 70, 122)))
		end
	end
	Paint.rect(canvas, 440, 46, 152, 6, pack(rgb(250, 214, 128)))

	-- The floor and a round rug.
	Brush.sky(canvas, FLOOR, Brush.H, { rgb(124, 82, 92), rgb(84, 52, 84), rgb(50, 32, 70) })
	for i = 0, 7 do
		Paint.rect(canvas, 0, FLOOR + 4 + i * i * 2, Brush.W, 1, pack(rgb(70, 42, 76)))
	end
	for y = -26, 26 do
		local half = math.floor(230 * math.sqrt(1 - (y / 27) ^ 2))
		local band = math.max(math.abs(y) / 27, 0)
		Paint.rect(
			canvas,
			330 - half,
			300 + y,
			half * 2,
			1,
			pack(if band > 0.72 then rgb(240, 190, 214) else rgb(214, 128, 176))
		)
		if half > 34 and band < 0.72 then
			Paint.rect(canvas, 330 - half + 26, 300 + y, 8, 1, pack(rgb(240, 190, 214)))
			Paint.rect(canvas, 330 + half - 34, 300 + y, 8, 1, pack(rgb(240, 190, 214)))
		end
	end

	-- The fort: two towers, a wall and a dark door.
	local colors =
		{ rgb(244, 236, 250), rgb(164, 190, 246), rgb(250, 190, 210), rgb(190, 166, 240), rgb(252, 224, 160) }
	local function stack(x: number, top: number, w: number, across: number, h: number, seed: number)
		local rows = (FLOOR + 6 - top) // h
		for row = 0, rows - 1 do
			for column = 0, across - 1 do
				local px = x + column * w + (if row % 2 == 1 then w // 4 else 0)
				local pick = (row * 3 + column * 2 + seed) % 5 + 1
				pillow(canvas, px, FLOOR + 6 - (row + 1) * h, w - 1, h - 1, colors[pick], pick == 2 or pick == 5)
			end
		end
	end
	stack(262, 146, 46, 5, 21, 1)
	stack(214, 112, 50, 1, 21, 0)
	stack(462, 124, 48, 1, 21, 3)
	stack(110, 206, 44, 2, 19, 2)
	-- The door is a blanket pulled aside.
	Brush.poly(canvas, { 336, 268, 336, 200, 368, 178, 400, 200, 400, 268 }, pack(rgb(34, 18, 62)))
	Brush.poly(canvas, { 336, 268, 336, 200, 368, 178, 352, 218, 340, 268 }, pack(rgb(236, 98, 112)))
	Brush.poly(canvas, { 400, 268, 400, 200, 368, 178, 386, 218, 397, 268 }, pack(rgb(236, 98, 112)))
	for _, eye in { { 360, 226 }, { 374, 226 }, { 361, 244 }, { 378, 246 } } do
		Paint.rect(canvas, eye[1], eye[2], 4, 5, pack(rgb(255, 240, 150)))
		Paint.rect(canvas, eye[1] + 1, eye[2] + 2, 2, 3, pack(rgb(34, 18, 62)))
	end
	-- The patchwork roof hangs between the towers.
	for x = 206, 522 do
		local a = (x - 206) / 316
		local y = math.floor(118 + a * 10 + math.sin(a * math.pi) * 24)
		local hem = 24 + math.floor(math.abs(math.sin(x / 11)) * 7)
		for dy = 0, hem do
			local patch = ((x - 206) // 27 + dy // 15) % 4
			local color = ({ rgb(92, 130, 220), rgb(250, 208, 110), rgb(236, 98, 112), rgb(96, 196, 170) })[patch + 1]
			local seam = (x - 206) % 27 == 0 or dy % 15 == 0
			Paint.set(canvas, x, y + dy, pack(if seam then color:Lerp(WHITE, 0.55) else color))
		end
		Paint.rect(canvas, x, y - 1, 1, 2, pack(rgb(40, 24, 78)))
		Paint.rect(canvas, x, y + hem, 1, 2, pack(rgb(40, 24, 78)))
	end
	-- A flag that is really a sock.
	Paint.rect(canvas, 238, 70, 3, 48, pack(rgb(150, 100, 70)))
	for i = 0, 26 do
		local color = pack(if i // 4 % 2 == 0 then rgb(236, 98, 112) else rgb(250, 244, 250))
		Paint.rect(canvas, 241 + i, 72 + (if i > 18 then 2 else 0), 1, if i > 14 then 17 else 11, color)
	end
	-- Fairy lights on a cord.
	Brush.cord(canvas, { 0, 46 }, { 330, 60 }, 34, pack(rgb(38, 24, 74)), 11, function(x, y, i)
		Brush.disc(
			canvas,
			x,
			y + 3,
			4,
			pack(if i % 2 == 0 then rgb(255, 232, 140) else rgb(255, 170, 200)),
			pack(rgb(132, 100, 168))
		)
	end)
	Brush.cord(canvas, { 330, 60 }, { 640, 40 }, 30, pack(rgb(38, 24, 74)), 10, function(x, y, i)
		Brush.disc(
			canvas,
			x,
			y + 3,
			4,
			pack(if i % 2 == 0 then rgb(170, 220, 255) else rgb(255, 232, 140)),
			pack(rgb(132, 100, 168))
		)
	end)
	-- Two that already flew.
	pillow(canvas, 120, 292, 62, 24, colors[3])
	pillow(canvas, 478, 296, 58, 22, colors[2], true)
end
