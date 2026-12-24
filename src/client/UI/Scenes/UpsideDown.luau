--!strict
-- Upside-Down Carnival: the whole fairground hangs from the ceiling. Sunbeams
-- come up from the floor and the clouds lie at your feet.

local Brush = require("./Brush")
local Paint = require("../Paint")

local rgb, pack = Color3.fromRGB, Paint.pack

local ROOF = 84 -- the ground, up here

-- A striped tent, point down.
local function tent(canvas: Paint.Canvas, x: number, half: number, tall: number, a: Color3, b: Color3)
	local ink = pack(rgb(66, 16, 74))
	local wall = tall // 3
	local first, second = pack(a), pack(b)
	for row = 0, tall - 1 do
		local reach = if row < wall then half - 6 else math.floor(half * (1 - ((row - wall) / (tall - wall)) ^ 0.72))
		Paint.rect(canvas, x - reach - 1, ROOF + row, reach * 2 + 2, 1, ink)
		for dx = -reach, reach do
			local band = math.floor((dx / math.max(reach, 1) + 1) * 4.5)
			Paint.set(canvas, x + dx, ROOF + row, if band % 2 == 0 then first else second)
		end
	end
	-- A row of flags where wall meets roof.
	for i = -half, half - 1 do
		local drop = 5 - math.abs(i % 12 - 6)
		Paint.rect(canvas, x + i, ROOF + wall, 1, 3 + math.max(drop, 0), pack(rgb(255, 226, 90)))
	end
	Paint.rect(canvas, x - 1, ROOF + tall, 2, 12, ink)
	Paint.rect(canvas, x + 1, ROOF + tall + 5, 12, 7, pack(rgb(120, 255, 210)))
end

local function wheel(canvas: Paint.Canvas, cx: number, cy: number, radius: number)
	local ink, steel = pack(rgb(84, 24, 100)), pack(rgb(196, 120, 220))
	for y = cy - radius - 2, cy + radius + 2 do
		for x = cx - radius - 2, cx + radius + 2 do
			local d = math.sqrt((x - cx) ^ 2 + (y - cy) ^ 2)
			if math.abs(d - radius) < 2 then
				Paint.set(canvas, x, y, steel)
			elseif math.abs(d - radius + 9) < 1 then
				Paint.set(canvas, x, y, ink)
			end
		end
	end
	local cabins = { rgb(255, 226, 90), rgb(120, 255, 210), rgb(255, 120, 180), rgb(130, 170, 255) }
	for i = 0, 7 do
		local angle = i * math.pi / 4 + 0.2
		local dx, dy = math.cos(angle), math.sin(angle)
		for r = 0, radius do
			Paint.set(canvas, math.floor(cx + dx * r), math.floor(cy + dy * r), steel)
		end
		local x, y = math.floor(cx + dx * radius), math.floor(cy + dy * radius)
		Paint.rect(canvas, x - 7, y - 11, 14, 12, ink)
		Paint.rect(canvas, x - 6, y - 10, 12, 10, pack(cabins[i % 4 + 1]))
		Paint.rect(canvas, x - 4, y - 5, 8, 3, ink)
	end
	-- Its legs go up to the ground.
	for i = 0, cy - ROOF do
		for side = -1, 1, 2 do
			Paint.rect(canvas, cx + side * i * 2 // 5 - 2, cy - i, 4, 1, ink)
		end
	end
	Brush.disc(canvas, cx, cy, 6, pack(rgb(255, 226, 90)))
end

return function(canvas: Paint.Canvas)
	-- Beams fan out from below the floor.
	local cx, cy = 320, 420
	local beams = { rgb(186, 52, 160), rgb(226, 88, 180) }
	local top = { rgb(120, 34, 140), rgb(150, 48, 156) }
	for y = 0, Brush.H - 1 do
		local high = 1 - y / Brush.H
		local mixed = {}
		for i = 1, 2 do
			mixed[i] = pack(beams[i]:Lerp(top[i], math.floor(high * 6) / 6))
		end
		for x = 0, Brush.W - 1 do
			local beam = math.floor(math.atan2(y - cy, x - cx) / (math.pi / 26)) % 2
			buffer.writeu32(canvas.data, (y * Brush.W + x) * 4, mixed[beam + 1])
		end
	end
	Brush.disc(canvas, cx, 372, 70, pack(rgb(255, 232, 120)), pack(rgb(255, 160, 170)))

	wheel(canvas, 196, 172, 54)
	tent(canvas, 446, 78, 96, rgb(255, 92, 140), rgb(255, 240, 246))
	tent(canvas, 60, 54, 70, rgb(110, 90, 230), rgb(214, 220, 255))
	tent(canvas, 588, 50, 66, rgb(255, 180, 60), rgb(255, 246, 220))
	Brush.tower(canvas, 320, ROOF, 60, 2, pack(rgb(98, 30, 116)), pack(rgb(255, 226, 110)), nil, true)

	-- A checkered fairground overhead.
	local dark, light, trim = pack(rgb(76, 22, 96)), pack(rgb(116, 42, 136)), pack(rgb(255, 226, 90))
	for y = 0, ROOF - 1 do
		local depth = 1 + (ROOF - y) / 26
		for x = 0, Brush.W - 1 do
			local column = math.floor((x - cx) / (18 * depth))
			local row = math.floor(math.log(depth) * 7)
			Paint.set(canvas, x, y, if (column + row) % 2 == 0 then dark else light)
		end
	end
	Paint.rect(canvas, 0, ROOF - 2, Brush.W, 2, trim)
	Paint.rect(canvas, 0, ROOF, Brush.W, 1, pack(rgb(66, 16, 74)))

	-- Clouds at your feet.
	for i, color in { rgb(238, 150, 214), rgb(214, 110, 196), rgb(150, 60, 160) } do
		Brush.ridge(canvas, Brush.H, pack(color), function(x)
			local bumps = math.abs(math.sin(x / (22 + i * 5) + i)) * 16 + math.abs(math.sin(x / 13 + i * 2)) * 6
			return 74 - i * 17 + bumps
		end)
	end
end
