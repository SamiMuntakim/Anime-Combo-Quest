--!strict
-- Cloudpeak in the evening: a ring with a great gong on the mountain top, food
-- stalls on a terrace below, and islands that hang in the golden sky.

local Paint = require("../../../UI/Paint")
local Pen = require("./Pen")

local rgb, pack = Color3.fromRGB, Paint.pack

local W, H = 294, 168

local WOOD, WOOD_DARK, WOOD_LIT = pack(rgb(150, 62, 62)), pack(rgb(92, 36, 60)), pack(rgb(208, 104, 82))
local GRASS, GRASS_LIT = pack(rgb(112, 140, 92)), pack(rgb(186, 192, 110))
local LAMP = rgb(255, 224, 140)

local function sky(canvas: Paint.Canvas)
	Pen.sky(canvas, 0, 100, { rgb(104, 58, 112), rgb(196, 92, 104), rgb(244, 156, 92), rgb(255, 214, 130) })
	Pen.disc(canvas, 214, 52, 21, pack(rgb(255, 244, 200)), pack(rgb(255, 222, 150)))
	local streak = pack(rgb(255, 206, 142))
	for i = 0, 7 do
		local x, y = i * 83 % 260 - 10, 12 + i * 23 % 40
		Paint.rect(canvas, x, y, 34 + i * 7 % 20, 1, streak)
		Paint.rect(canvas, x + 8, y + 1, 22, 1, streak)
	end
end

-- Round tops in a row, lit from above, flat colour below.
local function bank(canvas: Paint.Canvas, y: number, size: number, seed: number, body: Color3, light: Color3)
	local dark, lit = pack(body), pack(light)
	local x, i = -size, seed
	while x < W + size do
		local r = size * (0.7 + i * 7 % 5 / 8)
		for row = -math.floor(r * 0.7), 2 do
			local half = math.floor(r * math.sqrt(math.max(0, 1 - (row / (r * 0.72)) ^ 2)))
			Paint.rect(canvas, math.floor(x) - half, y + row, half * 2, 1, dark)
			if row < -r * 0.2 then
				Paint.rect(canvas, math.floor(x) - half, y + row, math.floor(half * 1.3), 1, lit)
			end
		end
		x += r * 1.35
		i += 1
	end
	Paint.rect(canvas, 0, y + 2, W, H - y - 2, dark)
end

-- Rock that hangs in the air: grass on top, a point below.
local function island(canvas: Paint.Canvas, cx: number, y: number, half: number, deep: number)
	local rock, shade, lit = pack(rgb(140, 92, 100)), pack(rgb(98, 62, 88)), pack(rgb(196, 142, 122))
	for x = -half, half do
		local long = math.floor(deep * (1 - (math.abs(x) / half) ^ 1.5) + Pen.wave(x * 2, cx) * 0.6)
		if long > 0 then
			Paint.rect(canvas, cx + x, y, 1, long, if x > half * 0.3 then shade elseif x % 7 == 0 then lit else rock)
		end
	end
	Paint.rect(canvas, cx - half, y - 2, half * 2 + 1, 4, GRASS)
	Paint.rect(canvas, cx - half + 1, y - 3, half * 2 - 1, 1, GRASS_LIT)
end

local function pine(canvas: Paint.Canvas, x: number, foot: number, tall: number)
	local leaf, lit = pack(rgb(62, 102, 92)), pack(rgb(112, 152, 110))
	for row = 0, tall - 1 do
		local half = (row % 5 + row // 3) // 2 + 1
		Paint.rect(canvas, x - half, foot - tall + row, half * 2 + 1, 1, leaf)
		Paint.rect(canvas, x - half, foot - tall + row, 1, 1, lit)
	end
	Paint.rect(canvas, x, foot - 1, 1, 3, WOOD_DARK)
end

-- Small enough to be seen whole: below the NORMAL and HARD buttons, between two stones.
local function gong(canvas: Paint.Canvas, cx: number, foot: number)
	for _, x in { cx - 18, cx + 15 } do
		Paint.rect(canvas, x, foot - 32, 4, 32, WOOD)
		Paint.rect(canvas, x, foot - 32, 1, 32, WOOD_LIT)
		Paint.rect(canvas, x + 3, foot - 32, 1, 32, WOOD_DARK)
	end
	for row = 0, 4 do
		local half = 25 - row * 2
		local color = if row == 4 then pack(rgb(236, 178, 92)) else WOOD_DARK
		Paint.rect(canvas, cx - half, foot - 31 - row, half * 2 + 1, 1, color)
	end
	for _, tip in { cx - 27, cx + 25 } do
		Paint.rect(canvas, tip, foot - 33, 3, 2, WOOD_DARK)
	end
	local cy = foot - 15
	local rings = {
		{ size = 13, color = rgb(92, 40, 60) },
		{ size = 12, color = rgb(236, 176, 78) },
		{ size = 9, color = rgb(196, 128, 58) },
		{ size = 8, color = rgb(244, 190, 92) },
		{ size = 4, color = rgb(255, 230, 150) },
	}
	for _, ring in rings do
		for y = -ring.size, ring.size do
			local half = math.floor(math.sqrt(ring.size * ring.size - y * y))
			Paint.rect(canvas, cx - half, cy + y, half * 2 + 1, 1, pack(ring.color))
		end
	end
	for i = 0, 3 do -- a gleam
		Paint.rect(canvas, cx - 8 + i, cy - 3 - i, 2, 2, pack(rgb(255, 248, 214)))
	end
end

local function stall(canvas: Paint.Canvas, x: number, foot: number, cloth: Color3)
	Paint.rect(canvas, x + 1, foot - 15, 22, 15, WOOD_DARK)
	Paint.rect(canvas, x + 3, foot - 12, 18, 6, pack(LAMP))
	Paint.rect(canvas, x, foot - 6, 24, 6, WOOD)
	Paint.rect(canvas, x, foot - 6, 24, 1, WOOD_LIT)
	for i = 0, 6 do
		local color = if i % 2 == 0 then pack(cloth) else pack(rgb(255, 238, 206))
		Paint.rect(canvas, x - 2 + i * 4, foot - 19, 4, 5, color)
		Paint.rect(canvas, x - 1 + i * 4, foot - 14, 2, 1, color)
	end
end

-- Little flags on a line that hangs from one end to the other.
local function flags(canvas: Paint.Canvas, x0: number, y0: number, x1: number, y1: number)
	local colors = { pack(rgb(214, 82, 78)), pack(rgb(255, 220, 130)), pack(rgb(70, 136, 142)) }
	for x = x0, x1 do
		local t = (x - x0) / (x1 - x0)
		local y = math.floor(y0 + (y1 - y0) * t + 7 * math.sin(math.pi * t))
		Paint.rect(canvas, x, y, 1, 1, WOOD_DARK)
		if (x - x0) % 8 == 3 then
			local color = colors[(x - x0) // 8 % 3 + 1]
			for row = 0, 3 do
				Paint.rect(canvas, x - 2 + row // 2, y + 1 + row, 5 - row // 2 * 2, 1, color)
			end
		end
	end
end

return function(canvas: Paint.Canvas)
	sky(canvas)
	island(canvas, 262, 34, 22, 24)
	Pen.house(canvas, 252, 32, 20, 10, { wall = rgb(150, 84, 92), roof = rgb(66, 116, 118), window = LAMP }, true)
	pine(canvas, 279, 32, 13)
	island(canvas, 44, 26, 15, 15)
	pine(canvas, 39, 24, 11)
	pine(canvas, 49, 24, 8)
	bank(canvas, 74, 13, 1, rgb(240, 172, 122), rgb(255, 214, 158))

	-- The mountain, with the ring on its top.
	local rock, lit, shade = pack(rgb(150, 96, 98)), pack(rgb(210, 152, 122)), pack(rgb(112, 70, 92))
	Pen.land(canvas, H, rock, lit, function(x)
		return if x < 186 then 77 + Pen.wave(x, 3) * 0.3 else 77 + (x - 186) * 1.1 + Pen.wave(x, 3)
	end)
	for i = 0, 36 do
		Paint.rect(canvas, i * 17 % 186, 85 + i * 13 % 16, 1, 7 + i * 5 % 6, shade)
	end
	Paint.rect(canvas, 0, 78, 184, 3, pack(rgb(236, 196, 142)))
	Paint.rect(canvas, 0, 81, 184, 1, shade)
	gong(canvas, 173, 82)
	flags(canvas, 98, 56, 147, 52)
	flags(canvas, 199, 52, 252, 84)
	bank(canvas, 97, 8, 4, rgb(246, 188, 136), rgb(255, 226, 172))

	-- The terrace with the food stalls.
	local stone, edge = pack(rgb(176, 122, 108)), pack(rgb(236, 190, 144))
	local seam = pack(rgb(150, 98, 98))
	stall(canvas, 101, 105, rgb(206, 78, 74))
	stall(canvas, 162, 104, rgb(66, 130, 136))
	stall(canvas, 222, 104, rgb(206, 78, 74))
	Pen.land(canvas, H, stone, edge, function(x)
		return 103 + math.max(0, 128 - x) * 0.18 + Pen.wave(x, 2) * 0.3
	end)
	for y = 112, 134, 7 do
		for x = 0, W - 1, 26 do
			Paint.rect(canvas, x + y * 3 % 26, y + math.max(0, 128 - x) // 6, 15, 1, seam)
		end
	end

	-- The stairs up, and the clouds they come out of.
	bank(canvas, 150, 12, 2, rgb(250, 200, 148), rgb(255, 234, 188))
	local dot = pack(rgb(255, 222, 172))
	for y = 154, H - 1 do
		for x = 0, W - 1 do
			if Paint.halftone(x, y, (y - 150) / 40, 6) then
				Paint.set(canvas, x, y, dot)
			end
		end
	end
	for _, x in { 8, 280 } do
		pine(canvas, x, 150, 20)
	end
end
