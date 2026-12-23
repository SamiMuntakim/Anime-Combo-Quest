--!strict
-- Aurora Station: a dome with a telescope at the top of the world, under
-- curtains of green and violet light. The penguins are on holiday here.

local Brush = require("./Brush")
local Paint = require("../Paint")

local rgb, pack = Color3.fromRGB, Paint.pack
local GROUND = 254

-- One curtain: rays that hang from a winding line and fade upwards.
local function curtain(canvas: Paint.Canvas, base: (number) -> number, tall: number, low: Color3, high: Color3)
	for x = 0, Brush.W - 1 do
		local foot = math.floor(base(x))
		local ray = 0.62 + 0.38 * math.sin(x / 5 + math.sin(x / 23) * 4)
		local reach = math.floor(tall * (0.6 + 0.4 * ray))
		for i = 0, reach do
			local a = i / reach
			local y = foot - i
			-- Solid at the foot, thinner and thinner on the way up.
			if y >= 0 and Paint.dither(x, y, (1 - a) ^ 1.4 * (0.45 + 0.65 * ray)) then
				Paint.set(canvas, x, y, pack(low:Lerp(high, math.min(1, a * 1.25))))
			end
		end
		Paint.rect(canvas, x, foot, 1, 2, pack(low:Lerp(rgb(255, 255, 255), 0.45)))
	end
end

local function penguin(canvas: Paint.Canvas, x: number, base: number, size: number, scarf: Color3)
	local ink, belly = pack(rgb(24, 28, 58)), pack(rgb(250, 252, 255))
	for dy = 0, size * 2 do
		local half = math.floor(size * 0.62 * math.sin(math.min(1, dy / (size * 2) * 0.86 + 0.14) * math.pi) ^ 0.5)
		Paint.rect(canvas, x - half, base - size * 2 + dy, half * 2 + 1, 1, ink)
		if dy > size // 2 then
			Paint.rect(canvas, x - half * 2 // 3, base - size * 2 + dy, half * 4 // 3 + 1, 1, belly)
		end
	end
	local eye = math.max(1, size // 6)
	Paint.rect(canvas, x - size // 3, base - size * 2 + size // 2, eye * 2, eye * 2, belly)
	Paint.rect(canvas, x + size // 6, base - size * 2 + size // 2, eye * 2, eye * 2, belly)
	Paint.rect(canvas, x - 1, base - size * 2 + size * 3 // 4, 4, 3, pack(rgb(255, 170, 60)))
	Paint.rect(canvas, x - size // 2, base - size - 1, size + 1, math.max(3, size // 4), pack(scarf))
	Paint.rect(canvas, x + size // 4, base - size, math.max(3, size // 4), size * 3 // 5, pack(scarf))
	Paint.rect(canvas, x - size // 2, base - 1, size // 2 - 1, 3, pack(rgb(255, 170, 60)))
	Paint.rect(canvas, x + 2, base - 1, size // 2 - 1, 3, pack(rgb(255, 170, 60)))
end

return function(canvas: Paint.Canvas)
	Brush.sky(canvas, 0, GROUND, { rgb(8, 10, 38), rgb(14, 24, 68), rgb(22, 52, 100), rgb(46, 104, 134) })
	Brush.stars(canvas, 150, 200, pack(rgb(226, 240, 255)))
	curtain(canvas, function(x)
		return 118 + 26 * math.sin(x / 74 + 2) + 8 * math.sin(x / 29)
	end, 104, rgb(176, 96, 236), rgb(84, 40, 150))
	curtain(canvas, function(x)
		return 172 + 24 * math.sin(x / 88) + 9 * math.sin(x / 26 + 1)
	end, 128, rgb(82, 240, 164), rgb(28, 112, 140))

	local ice, shade = rgb(120, 170, 210), rgb(62, 104, 160)
	for i, berg in { { 60, 70, 96 }, { 180, 46, 80 }, { 560, 76, 104 }, { 470, 40, 70 } } do -- mountains of ice
		local x, tall, w = berg[1], berg[2], berg[3]
		Brush.poly(
			canvas,
			{ x - w, GROUND + 6, x - w // 4, GROUND - tall, x + w // 6, GROUND - tall * 3 // 4, x + w, GROUND + 6 },
			pack(shade)
		)
		Brush.poly(canvas, { x - w, GROUND + 6, x - w // 4, GROUND - tall, x - w // 8 + i * 3, GROUND + 6 }, pack(ice))
	end

	Brush.ridge(canvas, 300, pack(rgb(168, 206, 232)), function(x)
		return 58 + 12 * math.sin(x / 80 + 1) + 4 * math.sin(x / 21)
	end)
	Paint.rect(canvas, 0, 244, Brush.W, 24, pack(rgb(168, 206, 232)))
	-- The station: a dome open to the sky, a hut and a mast.
	local wall, dark, metal, lit =
		pack(rgb(214, 226, 242)), pack(rgb(130, 150, 190)), pack(rgb(236, 110, 84)), pack(rgb(255, 224, 130))
	Paint.rect(canvas, 326, 212, 92, 38, wall)
	Paint.rect(canvas, 394, 212, 24, 38, dark)
	Paint.rect(canvas, 326, 212, 92, 4, metal)
	for i = 0, 3 do
		Paint.rect(canvas, 334 + i * 21, 224, 11, 11, pack(rgb(48, 60, 104)))
		Paint.rect(canvas, 335 + i * 21, 225, 9, 9, lit)
	end
	for dy = 0, 46 do
		local half = math.floor(46 * math.sqrt(1 - (dy / 47) ^ 2))
		for dx = -half, half do
			local seam = math.abs(dx) > 1 and (dx + 200) % 15 == 0
			Paint.set(canvas, 372 + dx, 211 - dy, if seam then dark elseif dx > half * 0.5 then dark else wall)
		end
	end
	Brush.poly(canvas, { 372, 208, 384, 210, 412, 168, 396, 160 }, pack(rgb(22, 30, 70)))
	Brush.poly(canvas, { 378, 206, 390, 210, 436, 142, 420, 132 }, pack(rgb(92, 106, 156)))
	Brush.poly(canvas, { 378, 206, 383, 208, 427, 136, 420, 132 }, wall)
	Brush.poly(canvas, { 416, 130, 440, 144, 444, 138, 420, 124 }, metal)
	Paint.rect(canvas, 292, 224, 30, 26, metal)
	Brush.poly(canvas, { 286, 226, 307, 210, 328, 226 }, wall)
	Paint.rect(canvas, 301, 234, 11, 16, pack(rgb(48, 60, 104)))
	Paint.rect(canvas, 452, 160, 3, 92, dark)
	for i = 0, 3 do
		Paint.rect(canvas, 445 + i, 168 + i * 18, 17 - i * 2, 2, dark)
	end
	Brush.disc(canvas, 453, 158, 4, pack(rgb(255, 96, 96)), pack(rgb(130, 70, 110)))
	-- A round igloo.
	for dy = 0, 26 do
		local half = math.floor(34 * math.sqrt(1 - (dy / 27) ^ 2))
		for dx = -half, half do
			local seam = dy % 9 == 0 or (dx + dy // 9 * 8 + 90) % 16 == 0
			Paint.set(canvas, 226 + dx, 262 - dy, pack(if seam then rgb(150, 190, 224) else rgb(238, 247, 255)))
		end
	end
	Brush.disc(canvas, 234, 258, 11, pack(rgb(60, 92, 146)))
	Paint.rect(canvas, 220, 262, 30, 10, pack(rgb(214, 234, 250)))

	for i, color in { rgb(214, 234, 250), rgb(180, 212, 240), rgb(128, 170, 216), rgb(86, 126, 184) } do
		Brush.ridge(canvas, Brush.H, pack(color), function(x)
			return 116 - i * 22 + 6 * math.sin(x / (43 + i * 8) + i * 2) + 2 * math.sin(x / 13)
		end)
	end
	-- Green light lying on the snow.
	for y = 262, 330 do
		for x = 200, 560 do
			local d = math.sqrt(((x - 380) / 180) ^ 2 + ((y - 280) / 40) ^ 2)
			if d < 1 and Paint.halftone(x, y, (1 - d) * 0.6, 5) then
				Paint.set(canvas, x, y, pack(rgb(158, 236, 214)))
			end
		end
	end
	penguin(canvas, 286, 276, 13, rgb(236, 84, 92))
	penguin(canvas, 306, 280, 10, rgb(250, 200, 80))
	penguin(canvas, 470, 278, 12, rgb(92, 130, 236))
	penguin(canvas, 130, 306, 16, rgb(250, 200, 80))
	penguin(canvas, 520, 312, 15, rgb(176, 96, 220))
end
