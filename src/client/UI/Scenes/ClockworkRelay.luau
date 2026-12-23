--!strict
-- The Clockwork Relay: inside the town's clock tower, behind the great lit dial,
-- among wheels that have all stopped at the same moment.

local Brush = require("./Brush")
local Paint = require("../Paint")

local rgb, pack = Color3.fromRGB, Paint.pack
local FLOOR = 268
local CX, CY, R = 372, 146, 92

return function(canvas: Paint.Canvas)
	Brush.sky(canvas, 0, FLOOR, { rgb(38, 22, 34), rgb(62, 36, 42), rgb(92, 54, 48) })
	-- Brick walls, darker away from the dial.
	for row = 0, FLOOR // 12 do
		for column = 0, 27 do
			local x, y = column * 26 - row % 2 * 13, row * 12
			local d = math.sqrt((x - CX) ^ 2 + (y - CY) ^ 2)
			local lit = math.clamp(1 - (d - R) / 220, 0, 1)
			local color = rgb(54, 32, 42):Lerp(rgb(164, 96, 62), lit * 0.75 + (row * 7 + column * 5) % 4 * 0.05)
			Paint.rect(canvas, x, y, 25, 11, pack(color))
			Paint.rect(canvas, x, y, 25, 1, pack(color:Lerp(rgb(255, 210, 150), 0.25)))
		end
	end

	-- The dial, seen from behind, with the evening shining through.
	Brush.disc(canvas, CX, CY, R + 9, pack(rgb(74, 40, 34)))
	Brush.disc(canvas, CX, CY, R + 6, pack(rgb(206, 146, 66)))
	Brush.disc(canvas, CX, CY, R + 1, pack(rgb(96, 54, 40)))
	for y = -R, R do
		local half = math.floor(math.sqrt(R * R - y * y))
		for x = -half, half do
			local d = math.sqrt(x * x + y * y) / R
			local color = rgb(255, 250, 214):Lerp(rgb(255, 184, 92), math.floor(d * 5) / 5)
			Paint.set(canvas, CX + x, CY + y, pack(color))
		end
	end
	local iron = pack(rgb(84, 46, 40))
	for i = 0, 59 do
		local angle = i / 60 * math.pi * 2
		local long = if i % 15 == 0 then 20 elseif i % 5 == 0 then 13 else 4
		Brush.line(
			canvas,
			math.round(CX + math.cos(angle) * (R - 6)),
			math.round(CY + math.sin(angle) * (R - 6)),
			math.round(CX + math.cos(angle) * (R - 6 - long)),
			math.round(CY + math.sin(angle) * (R - 6 - long)),
			if i % 15 == 0 then 6 elseif i % 5 == 0 then 4 else 1,
			iron
		)
	end
	-- Two minutes to twelve.
	Brush.poly(canvas, { CX - 5, CY + 14, CX - 13, CY - 66, CX - 8, CY - 78, CX - 1, CY - 67, CX + 5, CY + 14 }, iron)
	Brush.poly(canvas, { CX - 6, CY + 10, CX - 7, CY - 38, CX + 1, CY - 52, CX + 8, CY - 38, CX + 6, CY + 10 }, iron)
	Brush.disc(canvas, CX, CY, 9, pack(rgb(206, 146, 66)))
	Brush.disc(canvas, CX, CY, 4, iron)

	-- Wheels in three metals.
	local brass = { edge = pack(rgb(255, 222, 130)), face = pack(rgb(206, 148, 66)), dark = pack(rgb(132, 82, 46)) }
	local copper = { edge = pack(rgb(250, 172, 126)), face = pack(rgb(186, 96, 66)), dark = pack(rgb(112, 52, 48)) }
	local steel = { edge = pack(rgb(196, 204, 220)), face = pack(rgb(122, 126, 152)), dark = pack(rgb(72, 70, 98)) }
	Brush.gear(canvas, 236, 86, 46, 16, 0.1, copper)
	Brush.gear(canvas, 170, 138, 38, 14, 0.3, brass)
	Brush.gear(canvas, 508, 206, 52, 18, 0.2, brass)
	Brush.gear(canvas, 566, 122, 42, 14, 0, steel)
	Brush.gear(canvas, 496, 74, 28, 10, 0.5, copper)
	Brush.gear(canvas, 252, 214, 36, 12, 0.2, steel)
	Brush.gear(canvas, 104, 218, 48, 16, 0.4, copper)
	Brush.gear(canvas, 62, 96, 40, 14, 0.2, steel)

	-- Beams, chains and a pendulum.
	local wood, grain = pack(rgb(70, 38, 36)), pack(rgb(118, 68, 50))
	Paint.rect(canvas, 0, 40, Brush.W, 14, wood)
	Paint.rect(canvas, 0, 40, Brush.W, 3, grain)
	for _, x in { 134, 296, 456, 600 } do
		Paint.rect(canvas, x, 0, 12, 54, wood)
		Paint.rect(canvas, x, 0, 3, 54, grain)
	end
	for _, chain in { { 206, 54, 120 }, { 540, 54, 96 } } do
		for i = 0, (chain[3] :: number) // 7 do
			Paint.rect(canvas, chain[1] - i % 2, chain[2] + i * 7, 3 + i % 2 * 2, 5, pack(rgb(168, 150, 150)))
			Paint.rect(canvas, chain[1] + 1, chain[2] + i * 7 + 1, 1, 3, wood)
		end
		Paint.rect(canvas, chain[1] - 9, chain[2] + chain[3], 20, 34, brass.dark)
		Paint.rect(canvas, chain[1] - 7, chain[2] + chain[3], 16, 32, brass.face)
		Paint.rect(canvas, chain[1] - 7, chain[2] + chain[3], 4, 32, brass.edge)
	end

	-- The boards, with the light of the dial lying on them.
	Brush.sky(canvas, FLOOR, Brush.H, { rgb(122, 70, 52), rgb(82, 46, 44), rgb(48, 28, 38) })
	Paint.rect(canvas, 0, FLOOR, Brush.W, 3, pack(rgb(214, 142, 82)))
	for i = 0, 6 do
		Paint.rect(canvas, 0, FLOOR + 6 + i * i * 2 + i * 3, Brush.W, 1, pack(rgb(56, 32, 38)))
	end
	for y = FLOOR + 3, Brush.H - 1 do
		local half = 104 + (y - FLOOR)
		for x = CX - half, CX + half do
			if Paint.halftone(x, y, 0.8 - math.abs(x - CX) / half * 0.5 - (y - FLOOR) / 200, 5) then
				Paint.set(canvas, x, y, pack(rgb(212, 140, 80)))
			end
		end
	end
	for i, at in { { 160, 300, 11 }, { 470, 310, 13 }, { 296, 324, 9 } } do -- wheels that fell out
		Brush.gear(canvas, at[1], at[2], at[3], 8, i, if i == 2 then steel else brass)
	end
end
