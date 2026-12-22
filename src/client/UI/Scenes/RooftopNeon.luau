--!strict
-- Rooftop Neon: a violet city at night, seen from a rooftop, with signs that
-- never go off.

local Brush = require("./Brush")
local Paint = require("../Paint")

local rgb, pack = Color3.fromRGB, Paint.pack

-- A row of blocks. Every second window is lit, picked by a fixed pattern.
local function blocks(canvas: Paint.Canvas, bottom: number, seed: number, tall: number, wall: Color3, lamps: { Color3 })
	local x, i = -10, seed
	while x < Brush.W do
		local width = 34 + i * 29 % 40
		local height = tall + i * 47 % 74
		local top = bottom - height
		Paint.rect(canvas, x, top, width - 3, height, pack(wall))
		Paint.rect(canvas, x, top, width - 3, 2, pack(wall:Lerp(Color3.new(1, 1, 1), 0.2)))
		if i % 3 == 0 then
			Paint.rect(canvas, x + width // 2, top - 18, 2, 18, pack(wall))
			Paint.rect(canvas, x + width // 2 - 1, top - 20, 4, 3, pack(rgb(255, 80, 110)))
		end
		for wy = 0, height // 10 - 2 do
			for wx = 0, (width - 10) // 8 - 1 do
				local pick = (wx * 7 + wy * 13 + i * 5) % 11
				if pick < 4 then
					Paint.rect(canvas, x + 5 + wx * 8, top + 8 + wy * 10, 4, 5, pack(lamps[pick % #lamps + 1]))
				end
			end
		end
		x += width
		i += 1
	end
end

-- A glowing tube outline.
local function tube(canvas: Paint.Canvas, x: number, y: number, w: number, h: number, color: Color3)
	for dy = -7, h + 6 do
		for dx = -7, w + 6 do
			local out = math.max(-dx, dx - w + 1, -dy, dy - h + 1, 0)
			if out > 0 and Paint.halftone(x + dx, y + dy, (1 - out / 8) * 0.65, 4) then
				Paint.set(canvas, x + dx, y + dy, pack(color:Lerp(rgb(30, 14, 60), 0.35)))
			end
		end
	end
	Paint.rect(canvas, x, y, w, h, pack(color))
	Paint.rect(canvas, x + 1, y + 1, w - 2, h - 2, pack(color:Lerp(Color3.new(1, 1, 1), 0.65)))
	Paint.rect(canvas, x + 3, y + 3, w - 6, h - 6, pack(rgb(30, 14, 60)))
end

return function(canvas: Paint.Canvas)
	local pink, cyan, gold = rgb(255, 80, 180), rgb(80, 236, 255), rgb(255, 206, 100)
	Brush.sky(canvas, 0, 280, {
		rgb(12, 8, 38),
		rgb(34, 18, 84),
		rgb(84, 34, 142),
		rgb(172, 52, 156),
		rgb(255, 120, 140),
	})
	Brush.stars(canvas, 60, 110, pack(rgb(210, 200, 255)))
	blocks(canvas, 290, 4, 92, rgb(82, 40, 134), { rgb(180, 110, 200), rgb(222, 130, 180) })
	blocks(canvas, 306, 11, 58, rgb(44, 24, 88), { gold, cyan, pink })
	-- Signs on the near blocks.
	tube(canvas, 112, 132, 22, 74, pink)
	for i = 0, 3 do
		Paint.rect(canvas, 118, 140 + i * 16, 10, 8, pack(if i % 2 == 0 then pink else gold))
	end
	tube(canvas, 498, 118, 58, 30, cyan)
	for i = 0, 4 do
		Paint.rect(canvas, 506 + i * 9, 126 + math.abs(i - 2) * 4, 5, 10 - math.abs(i - 2) * 2, pack(gold))
	end
	Paint.rect(canvas, 322, 118, 3, 40, pack(rgb(44, 24, 88)))
	tube(canvas, 310, 92, 26, 26, gold)
	Brush.disc(canvas, 323, 105, 6, pack(pink))

	-- Our rooftop: a ledge with a rail and a lit edge.
	Paint.rect(canvas, 0, 290, Brush.W, 70, pack(rgb(28, 16, 58)))
	Paint.rect(canvas, 0, 290, Brush.W, 3, pack(rgb(214, 90, 200)))
	Paint.rect(canvas, 0, 293, Brush.W, 4, pack(rgb(66, 34, 116)))
	for i = 0, 12 do
		Paint.rect(canvas, i * 52 + 8, 304, 38, 2, pack(rgb(48, 28, 92)))
	end
	local wire = pack(rgb(18, 10, 40))
	for i = 0, 2 do
		Brush.cord(canvas, { 0, 60 + i * 7 }, { 640, 40 + i * 9 }, 30, wire, 0, function() end)
	end
end
