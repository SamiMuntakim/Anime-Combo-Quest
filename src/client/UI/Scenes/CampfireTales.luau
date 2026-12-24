--!strict
-- Campfire Tales: a small fire in a big forest, and behind it the shadow of
-- something that got bigger every time the story was told.

local Brush = require("./Brush")
local Paint = require("../Paint")

local rgb, pack = Color3.fromRGB, Paint.pack
local GROUND = 270

local function pine(canvas: Paint.Canvas, x: number, base: number, tall: number, color: number, lit: number?)
	Paint.rect(canvas, x - 2, base - tall // 4, 5, tall // 4, color)
	for tier = 0, 3 do
		local top = base - tall + tier * tall // 5
		local deep = tall * 2 // 5
		for row = 0, deep do
			local half = math.floor(row * (0.22 + tier * 0.06))
			half -= row % 6 // 3 * 2
			if half > 0 then
				Paint.rect(canvas, x - half, top + row, half * 2 + 1, 1, color)
				if lit and row % 6 < 2 then
					Paint.rect(canvas, x - half, top + row, half // 2, 1, lit)
				end
			end
		end
	end
end

local function tent(canvas: Paint.Canvas, x: number, base: number, size: number, color: Color3, look: number)
	local dark, light = pack(color:Lerp(rgb(20, 10, 40), 0.55)), pack(color:Lerp(rgb(255, 210, 120), 0.35))
	Brush.poly(canvas, { x - size, base, x, base - size, x + size, base }, pack(color))
	Brush.poly(canvas, { x, base - size, x + look * size, base, x + look * size // 3, base }, light)
	Brush.poly(canvas, { x - size // 4, base, x, base - size * 2 // 3, x + size // 4, base }, dark)
	Brush.line(canvas, x, base - size - 5, x, base - size, 2, dark)
end

return function(canvas: Paint.Canvas)
	Brush.sky(canvas, 0, GROUND, { rgb(10, 14, 44), rgb(22, 28, 72), rgb(46, 42, 96), rgb(96, 62, 104) })
	Brush.stars(canvas, 100, 170, pack(rgb(220, 224, 255)))
	Brush.disc(canvas, 150, 92, 22, pack(rgb(250, 240, 210)), pack(rgb(60, 62, 120)))
	local far, mid, near = pack(rgb(38, 40, 88)), pack(rgb(26, 30, 68)), pack(rgb(14, 18, 44))
	for i = 0, 24 do
		pine(canvas, i * 28 - 6, GROUND - 8, 104 + i * 37 % 46, far)
	end

	-- The monster of the story: round, horned, with far too many teeth.
	local shade = pack(rgb(20, 16, 50))
	Brush.disc(canvas, 384, 172, 74, shade)
	Paint.rect(canvas, 310, 172, 148, 100, shade)
	for side = -1, 1, 2 do
		Brush.poly(canvas, { 384 + side * 34, 116, 384 + side * 74, 60, 384 + side * 62, 132 }, shade)
		Brush.poly(
			canvas,
			{ 384 + side * 66, 178, 384 + side * 128, 132, 384 + side * 120, 160, 384 + side * 74, 222 },
			shade
		)
		for claw = 0, 2 do
			Brush.poly(canvas, {
				384 + side * (112 + claw * 7),
				146 - claw * 5,
				384 + side * (124 + claw * 9),
				114 - claw * 2,
				384 + side * (122 + claw * 7),
				148 - claw * 4,
			}, shade)
		end
		Brush.disc(canvas, 384 + side * 26, 150, 13, pack(rgb(255, 226, 120)))
		Brush.disc(canvas, 384 + side * 23, 153, 5, shade)
	end
	for i = 0, 8 do -- a wide zigzag smile
		local x = 346 + i * 9
		Brush.poly(
			canvas,
			{ x, 184 + math.abs(i - 4) * -2, x + 9, 184 + math.abs(i - 4) * -2, x + 4, 198 - math.abs(i - 4) * 2 },
			pack(rgb(255, 226, 120))
		)
	end

	for _, tree in
		{
			{ 236, 146 },
			{ 268, 118 },
			{ 520, 150 },
			{ 552, 122 },
			{ 108, 150 },
			{ 170, 128 },
			{ 620, 160 },
			{ 40, 160 },
		}
	do
		pine(canvas, tree[1], GROUND + 4, tree[2], mid, pack(rgb(58, 46, 84)))
	end

	-- The clearing, brighter near the fire.
	Paint.rect(canvas, 0, GROUND, Brush.W, Brush.H - GROUND, pack(rgb(34, 34, 62)))
	for y = GROUND, Brush.H - 1 do
		for x = 0, Brush.W - 1 do
			local d = math.sqrt(((x - 384) / 250) ^ 2 + ((y - 284) / 56) ^ 2)
			if d < 0.42 then
				Paint.set(canvas, x, y, pack(rgb(170, 92, 62)))
			elseif d < 1 and Paint.halftone(x, y, (1 - d) * 1.3, 5) then
				Paint.set(canvas, x, y, pack(rgb(112, 64, 72)))
			end
		end
	end
	for i = 0, 70 do
		local x, y = i * 89 % 640, GROUND + 4 + i * 23 % 84
		Brush.line(canvas, x, y, x + 2, y - 4, 1, pack(rgb(64, 66, 88)))
	end
	tent(canvas, 262, 276, 40, rgb(214, 92, 66), 1)
	tent(canvas, 520, 280, 46, rgb(58, 132, 138), -1)

	-- The fire: stones, logs, and three tongues.
	Brush.disc(canvas, 384, 258, 40, pack(rgb(255, 170, 70)), pack(rgb(214, 104, 60)))
	Brush.disc(canvas, 384, 258, 30, pack(rgb(255, 196, 96)))
	for i, flame in { { rgb(240, 88, 42), 26, 66 }, { rgb(255, 150, 50), 18, 48 }, { rgb(255, 232, 140), 10, 28 } } do
		for row = 0, flame[3] :: number do
			local a = row / (flame[3] :: number)
			local half = math.floor(
				(flame[2] :: number) * math.sin(math.min(1, a * 1.15) * math.pi * 0.62) * (if a > 0.86 then 0.85 else 1)
			)
			local lean = math.floor(math.sin(a * 5 + i) * 4 * (1 - a))
			Paint.rect(
				canvas,
				384 - half + lean,
				284 - (flame[3] :: number) + row,
				half * 2 + 1,
				1,
				pack(flame[1] :: Color3)
			)
		end
	end
	Brush.line(canvas, 356, 290, 410, 280, 7, pack(rgb(96, 54, 44)))
	Brush.line(canvas, 358, 280, 412, 290, 7, pack(rgb(124, 72, 52)))
	for i = 0, 8 do
		Brush.disc(
			canvas,
			344 + i * 10,
			294 + (4 - math.abs(i - 4)),
			5,
			pack(if i % 2 == 0 then rgb(132, 124, 146) else rgb(98, 92, 122))
		)
	end
	for i = 0, 16 do -- sparks
		Paint.rect(canvas, 352 + i * 37 % 66, 120 + i * 29 % 110, 2, 2, pack(rgb(255, 190, 90)))
	end
	for x = 0, Brush.W - 1, 2 do -- black bushes in front
		local h = 14 + math.abs(math.sin(x / 17)) * 12 + math.abs(math.sin(x / 7 + 1)) * 5
		Paint.rect(canvas, x, Brush.H - math.floor(h), 2, math.floor(h), near)
	end
end
