--!strict
-- Splash Summit: one enormous wave, frozen as it curls over the beach, and a
-- sandcastle that hasn't noticed yet.

local Brush = require("./Brush")
local Paint = require("../Paint")

local rgb, pack = Color3.fromRGB, Paint.pack
local SHORE = 268

local function umbrella(canvas: Paint.Canvas, x: number, base: number, size: number, a: Color3, b: Color3)
	Brush.line(canvas, x, base, x + size // 5, base - size, 3, pack(rgb(250, 240, 220)))
	local top = base - size - size // 3
	for row = 0, size // 2 do
		local half = math.floor(size * 0.72 * math.sqrt(1 - (1 - row / (size / 2)) ^ 2))
		for dx = -half, half do
			local band = math.floor((dx / math.max(half, 1) + 1) * 3.5)
			Paint.set(canvas, x + size // 5 + dx + row // 5, top + row, pack(if band % 2 == 0 then a else b))
		end
	end
end

return function(canvas: Paint.Canvas)
	Brush.sky(canvas, 0, 220, { rgb(36, 150, 224), rgb(92, 200, 240), rgb(180, 236, 240), rgb(255, 246, 208) })
	Brush.disc(canvas, 160, 104, 34, pack(rgb(255, 244, 170)), pack(rgb(168, 230, 236)))
	Brush.cloud(canvas, 96, 176, 110, pack(rgb(255, 255, 255)), pack(rgb(196, 232, 242)))
	Brush.cloud(canvas, 560, 90, 130, pack(rgb(255, 255, 255)), pack(rgb(196, 232, 242)))
	-- The sea behind.
	Brush.sky(canvas, 190, SHORE, { rgb(30, 132, 196), rgb(44, 168, 206), rgb(104, 212, 214) })
	for i = 0, 40 do
		Paint.rect(canvas, i * 83 % 640, 194 + i * 11 % 60, 12 + i % 4 * 5, 1, pack(rgb(184, 240, 240)))
	end

	-- The wave: a back that climbs from the left and a lip that curls right.
	local deep, blue, teal, pale, foam =
		pack(rgb(14, 78, 146)),
		pack(rgb(24, 118, 188)),
		pack(rgb(40, 164, 210)),
		pack(rgb(128, 222, 232)),
		pack(rgb(248, 255, 255))
	local function crest(x: number): number
		local a = math.clamp((x - 210) / 190, 0, 1)
		return a * a * (3 - 2 * a) * 166
	end
	for x = 200, 470 do
		local tall = if x <= 400 then crest(x) else crest(400) * math.sqrt(math.max(0, 1 - ((x - 400) / 72) ^ 2))
		local top = SHORE - 6 - math.floor(tall)
		for y = top, SHORE - 4 do
			local stripe = math.floor((y - top) * 0.9 - (x - 300) * 0.35 + math.sin(x / 15) * 3) % 26
			local color = if stripe < 5 then pale elseif stripe < 13 then teal elseif stripe < 21 then blue else deep
			Paint.set(canvas, x, y, color)
		end
		Paint.rect(canvas, x, top, 1, 5 + (x * 7 % 5), foam)
	end
	-- The hollow under the lip.
	for y = -58, 58 do
		local half = math.floor(70 * math.sqrt(1 - (y / 59) ^ 2))
		for dx = -half, half do
			local x, sy = 426 + dx, 206 + y
			if x > 372 - y // 4 then
				local d = math.sqrt((dx / 70) ^ 2 + (y / 59) ^ 2)
				local spin = (math.atan2(y, dx) * 5 + d * 9) % 2
				Paint.set(
					canvas,
					x,
					sy,
					if d > 0.9 then foam elseif spin < 0.7 then teal elseif spin < 1.3 then blue else deep
				)
			end
		end
	end
	-- Fingers of foam along the lip.
	for i = 0, 26 do
		local angle = -math.pi * 0.62 + i / 26 * math.pi * 1.02
		local x, y = 414 + math.cos(angle) * 84, 178 + math.sin(angle) * 74
		Brush.disc(canvas, math.round(x), math.round(y), 5 + i * 7 % 6, foam)
	end
	for i = 0, 44 do
		local x, y = 430 + i * 53 % 130, 88 + i * 31 % 120
		Paint.rect(canvas, x, y, 2 + i % 3, 2 + i % 3, if i % 3 == 0 then pale else foam)
	end

	-- The beach.
	Brush.sky(canvas, SHORE, Brush.H, { rgb(252, 226, 164), rgb(242, 202, 132), rgb(220, 168, 108) })
	for x = 0, Brush.W - 1 do
		local wash = math.floor(7 + 4 * math.sin(x / 23) + 3 * math.sin(x / 9))
		Paint.rect(canvas, x, SHORE - 6, 1, wash + 4, pack(rgb(150, 228, 226)))
		Paint.rect(canvas, x, SHORE - 2 + wash, 1, 3, foam)
	end
	for i = 0, 120 do
		Paint.rect(canvas, i * 67 % 640, SHORE + 16 + i * 41 % 74, 2, 1, pack(rgb(206, 150, 96)))
	end
	umbrella(canvas, 126, 300, 58, rgb(240, 84, 92), rgb(255, 250, 240))
	umbrella(canvas, 586, 312, 62, rgb(255, 196, 70), rgb(46, 178, 178))
	-- A sandcastle with a flag.
	local sand, lit, dark = pack(rgb(232, 184, 112)), pack(rgb(255, 224, 160)), pack(rgb(168, 112, 74))
	for _, tower in { { 262, 40, 26 }, { 290, 58, 30 }, { 322, 38, 26 } } do
		local x, tall, w = tower[1], tower[2], tower[3]
		Paint.rect(canvas, x, 306 - tall, w, tall, sand)
		Paint.rect(canvas, x, 306 - tall, 5, tall, lit)
		Paint.rect(canvas, x + w - 4, 306 - tall, 4, tall, dark)
		for i = 0, 2 do
			Paint.rect(canvas, x + i * (w - 7) // 2, 300 - tall, 7, 7, lit)
		end
		Paint.rect(canvas, x + w // 2 - 2, 318 - tall, 5, 8, dark)
	end
	Paint.rect(canvas, 304, 218, 2, 26, dark)
	Brush.poly(canvas, { 306, 218, 326, 225, 306, 232 }, pack(rgb(240, 84, 92)))
end
