--!strict
-- Thunder Peak: a dojo on a needle of rock, above the clouds and under another
-- lot of clouds, with a storm for a neighbour.

local Brush = require("./Brush")
local Paint = require("../Paint")

local rgb, pack = Color3.fromRGB, Paint.pack

local function bolt(canvas: Paint.Canvas, x: number, top: number, bottom: number, seed: number, wide: number)
	local at, y = x, top
	local step = 0
	while y < bottom do
		local nextY = math.min(bottom, y + 13 + (step * 7 + seed) % 9)
		local nextX = at + (if (step + seed) % 2 == 0 then -1 else 1) * (8 + (step * 11 + seed * 3) % 13)
		Brush.line(canvas, at, y, nextX, nextY, wide + 4, pack(rgb(110, 130, 240)))
		Brush.line(canvas, at, y, nextX, nextY, wide, pack(rgb(255, 255, 224)))
		if step % 3 == 1 then
			Brush.line(canvas, nextX, nextY, nextX + 26, nextY + 20, 1, pack(rgb(200, 210, 255)))
		end
		at, y = nextX, nextY
		step += 1
	end
end

local function peak(canvas: Paint.Canvas, x: number, top: number, base: number, half: number, face: Color3)
	local light, dark = pack(face:Lerp(rgb(190, 200, 250), 0.35)), pack(face:Lerp(rgb(12, 10, 36), 0.4))
	for y = top, base do
		local a = (y - top) / (base - top)
		local w = math.floor(half * a ^ 0.75) + 14 + (y // 9 * 5) % 7
		local ridge = math.floor(math.sin(y / 11) * 5)
		Paint.rect(canvas, x - w, y, w * 2, 1, pack(face))
		Paint.rect(canvas, x + ridge, y, w - ridge, 1, dark)
		Paint.rect(canvas, x - w, y, 5 + y % 7, 1, light)
	end
end

return function(canvas: Paint.Canvas)
	Brush.sky(canvas, 0, 300, { rgb(16, 16, 46), rgb(34, 38, 92), rgb(66, 76, 146), rgb(132, 140, 196) })
	-- The sky lights up behind the peak.
	for y = 30, 260 do
		for x = 180, 560 do
			local d = math.sqrt(((x - 372) / 190) ^ 2 + ((y - 150) / 118) ^ 2)
			if d < 1 and Paint.halftone(x, y, (1 - d) * 0.95, 6) then
				Paint.set(canvas, x, y, pack(rgb(112, 122, 200)))
			end
		end
	end
	bolt(canvas, 262, 40, 232, 1, 3)
	bolt(canvas, 498, 50, 214, 4, 2)
	bolt(canvas, 134, 46, 190, 2, 1)
	peak(canvas, 170, 172, 320, 60, rgb(46, 48, 96))
	peak(canvas, 566, 150, 320, 72, rgb(46, 48, 96))
	peak(canvas, 372, 178, 320, 62, rgb(66, 62, 112))

	-- The dojo: a tower with a wide hall in front.
	local wall, roof, lamp, edge =
		pack(rgb(88, 40, 62)), pack(rgb(34, 30, 72)), pack(rgb(255, 206, 104)), pack(rgb(150, 160, 230))
	Brush.tower(canvas, 372, 182, 92, 4, pack(rgb(40, 32, 78)), lamp, edge)
	Paint.rect(canvas, 326, 162, 92, 22, wall)
	for i = 0, 5 do
		Paint.rect(canvas, 331 + i * 15, 166, 9, 14, lamp)
		Paint.rect(canvas, 335 + i * 15, 166, 1, 14, wall)
	end
	for i = 0, 9 do
		local half = 62 - i * 3
		Paint.rect(canvas, 372 - half, 162 - i, half * 2, 1, if i > 7 then edge else roof)
	end
	Paint.rect(canvas, 306, 159, 6, 3, edge)
	Paint.rect(canvas, 432, 159, 6, 3, edge)
	-- A stair cut in the rock, with a lamp at every turn.
	for i = 0, 15 do
		local x = 372 + (if i // 4 % 2 == 0 then i % 4 * 9 - 14 else 13 - i % 4 * 9)
		Paint.rect(canvas, x, 188 + i * 6, 12, 3, pack(rgb(178, 172, 214)))
		if i % 4 == 3 then
			Brush.disc(canvas, x + 5, 182 + i * 6, 3, lamp)
		end
	end

	-- Heavy clouds above, thin ones around the foot.
	for i, color in { rgb(58, 60, 116), rgb(40, 42, 92), rgb(24, 24, 62) } do
		for x = 0, Brush.W - 1, 2 do
			local bumps = math.abs(math.sin(x / (30 + i * 7) + i * 2)) * 24 + math.abs(math.sin(x / 13 + i)) * 7
			local h = math.floor((66 - i * 17 + bumps) / 2) * 2
			Paint.rect(canvas, x, 0, 2, h, pack(color))
			Paint.rect(canvas, x, h - 2, 2, 2, pack(color:Lerp(rgb(170, 180, 250), 0.35)))
		end
	end
	for i, color in { rgb(110, 118, 180), rgb(150, 158, 212), rgb(196, 202, 238) } do
		Brush.ridge(canvas, Brush.H, pack(color), function(x)
			local bumps = math.abs(math.sin(x / (28 + i * 5) + i * 1.4)) * 18 + math.abs(math.sin(x / 12 + i)) * 7
			return 86 - i * 21 + bumps
		end)
	end
	for i = 0, 150 do -- rain, slanted
		local x, y = i * 97 % 660, i * 61 % 330
		Brush.line(canvas, x, y, x - 4, y + 11, 1, pack(rgb(150, 164, 226)))
	end
	-- Two thunder drums in front.
	for _, x in { 236, 512 } do
		local rim, skin, red = pack(rgb(48, 26, 52)), pack(rgb(250, 238, 210)), pack(rgb(206, 58, 70))
		Paint.rect(canvas, x - 4, 296, 8, 34, rim)
		Paint.rect(canvas, x - 22, 326, 44, 5, rim)
		Brush.disc(canvas, x, 276, 29, rim)
		Brush.disc(canvas, x, 276, 26, red)
		Brush.disc(canvas, x, 276, 21, skin)
		Brush.poly(canvas, { x + 5, 261, x - 10, 279, x - 1, 279, x - 5, 292, x + 10, 273, x + 1, 273 }, rim)
		for k = 0, 11 do
			local angle = k / 12 * math.pi * 2
			Paint.rect(
				canvas,
				math.round(x + math.cos(angle) * 24) - 1,
				math.round(276 + math.sin(angle) * 24) - 1,
				3,
				3,
				lamp
			)
		end
	end
end
