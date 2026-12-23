--!strict
-- Cloud Garden: islands that float above a sea of clouds, each with a garden, a
-- waterfall and nobody minding the edge.

local Brush = require("./Brush")
local Paint = require("../Paint")

local rgb, pack = Color3.fromRGB, Paint.pack

local function tree(canvas: Paint.Canvas, x: number, base: number, size: number, leaf: Color3)
	Paint.rect(canvas, x - size // 10, base - size // 2, math.max(3, size // 5), size // 2, pack(rgb(126, 82, 74)))
	local dark, light = pack(leaf:Lerp(rgb(60, 50, 120), 0.3)), pack(leaf:Lerp(rgb(255, 255, 240), 0.45))
	for pass, color in { dark, pack(leaf), light } do
		for i, puff in { { -0.3, 0.62, 0.3 }, { 0.3, 0.6, 0.3 }, { 0, 0.86, 0.36 } } do
			local r = math.floor(size * puff[3] * (1.15 - pass * 0.17))
			Brush.disc(
				canvas,
				math.floor(x + size * puff[1]) - (pass - 1) * 2,
				math.floor(base - size * puff[2]) - (pass - 1) * 3 + i % 2,
				math.max(2, if pass == 3 then r // 2 else r),
				color
			)
		end
	end
end

-- Grass on top, rock that narrows to a point below.
local function island(canvas: Paint.Canvas, x: number, y: number, w: number, falls: number?)
	local rock, shade, lit = pack(rgb(164, 128, 158)), pack(rgb(118, 88, 138)), pack(rgb(206, 170, 182))
	local tall = w * 3 // 5
	for row = 0, tall do
		local a = row / tall
		local half = math.floor(w / 2 * (1 - a) ^ 0.7 + math.sin(row / 4) * 3)
		for dx = -half, half do
			local side = dx / math.max(half, 1)
			local crack = (dx + math.floor(math.sin(row / 7) * 5)) % 17 < 2
			Paint.set(
				canvas,
				x + dx,
				y + row,
				if crack or side > 0.45 then shade elseif side < -0.55 then lit else rock
			)
		end
	end
	for row = -4, 5 do
		local half = math.floor(w / 2 * math.sqrt(math.max(0, 1 - (row / 7) ^ 2))) + 4
		Paint.rect(
			canvas,
			x - half,
			y + row,
			half * 2,
			1,
			pack(if row < 0 then rgb(170, 228, 134) else rgb(104, 188, 118))
		)
	end
	for i = 0, w // 5 do -- grass hanging over the edge
		local gx = x - w // 2 + i * 5
		Paint.rect(canvas, gx, y + 4, 3, 3 + i * 7 % 6, pack(rgb(84, 164, 112)))
	end
	if falls then
		local fx = x + falls
		for row = 0, 110 do
			local wide = 7 + row // 14
			for dx = 0, wide do
				local streak = (dx * 3 + row // 5) % 5
				if row < 70 or Paint.halftone(fx + dx, y + row, (110 - row) / 44, 4) then
					Paint.set(
						canvas,
						fx + dx - row // 28,
						y + row,
						pack(if streak < 2 then rgb(255, 255, 255) else rgb(160, 222, 248))
					)
				end
			end
		end
	end
end

return function(canvas: Paint.Canvas)
	Brush.sky(canvas, 0, 300, { rgb(92, 158, 236), rgb(142, 204, 250), rgb(206, 232, 250), rgb(255, 222, 224) })
	Brush.disc(canvas, 220, 100, 30, pack(rgb(255, 252, 226)), pack(rgb(178, 222, 250)))
	-- A thin rainbow behind the big island.
	for i, color in
		{ rgb(255, 158, 158), rgb(255, 208, 140), rgb(250, 244, 168), rgb(170, 230, 170), rgb(160, 200, 250) }
	do
		local r = 176 - i * 5
		for a = 0, 700 do
			local angle = math.pi + a / 700 * math.pi
			local x, y = math.round(368 + math.cos(angle) * r), math.round(262 + math.sin(angle) * r)
			if (x + y) % 2 == 0 then
				Paint.rect(canvas, x, y, 3, 3, pack(color))
			end
		end
	end
	local white, mist, far = pack(rgb(255, 255, 255)), pack(rgb(214, 226, 248)), pack(rgb(232, 240, 252))
	Brush.cloud(canvas, 126, 156, 110, white, mist)
	Brush.cloud(canvas, 560, 100, 90, white, mist)
	Brush.cloud(canvas, 470, 246, 150, far, mist)

	island(canvas, 508, 166, 84, -24)
	tree(canvas, 500, 164, 40, rgb(250, 166, 196))
	tree(canvas, 530, 165, 26, rgb(150, 214, 140))
	island(canvas, 236, 190, 70, 12)
	tree(canvas, 228, 188, 34, rgb(255, 206, 140))
	island(canvas, 100, 228, 100, 30)
	tree(canvas, 88, 226, 48, rgb(250, 166, 196))
	island(canvas, 588, 236, 90)
	tree(canvas, 596, 234, 44, rgb(150, 214, 140))

	-- The big one, with a flower arch and beds of flowers.
	island(canvas, 368, 184, 168, 44)
	tree(canvas, 312, 182, 66, rgb(250, 150, 186))
	tree(canvas, 346, 181, 34, rgb(255, 196, 212))
	for a = 0, 60 do
		local angle = math.pi + a / 60 * math.pi
		local x, y = math.round(407 + math.cos(angle) * 22), math.round(158 + math.sin(angle) * 24)
		Paint.rect(canvas, x - 2, y - 2, 5, 5, pack(if a % 2 == 0 then rgb(104, 188, 118) else rgb(70, 146, 100)))
	end
	for _, x in { 383, 427 } do
		Paint.rect(canvas, x, 158, 5, 26, pack(rgb(250, 244, 236)))
		Paint.rect(canvas, x + 3, 158, 2, 26, pack(rgb(200, 190, 214)))
	end
	for a = 0, 12 do
		local angle = math.pi + a / 12 * math.pi
		local x, y = math.round(407 + math.cos(angle) * 23), math.round(158 + math.sin(angle) * 25)
		Brush.disc(canvas, x, y, 3, pack(if a % 3 == 0 then rgb(255, 255, 255) else rgb(255, 120, 164)))
		Paint.rect(canvas, x, y, 2, 2, pack(rgb(255, 226, 120)))
	end
	for i = 0, 26 do
		local x = 290 + i * 6
		local color = ({ rgb(255, 130, 170), rgb(255, 232, 120), rgb(255, 255, 255), rgb(190, 150, 250) })[i % 4 + 1]
		if x < 386 or x > 428 then
			Paint.rect(canvas, x, 180 + i % 3 * 2, 3, 3, pack(color))
			Paint.rect(canvas, x + 1, 183 + i % 3 * 2, 1, 3, pack(rgb(70, 146, 100)))
		end
	end

	-- A sea of clouds below.
	for i, color in { rgb(244, 232, 248), rgb(255, 246, 250), rgb(255, 255, 255) } do
		Brush.ridge(canvas, Brush.H, pack(color), function(x)
			local bumps = math.abs(math.sin(x / (26 + i * 6) + i)) * 20 + math.abs(math.sin(x / 15 + i * 2)) * 8
			return 92 - i * 22 + bumps
		end)
	end
end
