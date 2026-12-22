--!strict
-- What both world maps are painted with. Art pixels, on a canvas of any size.

local Paint = require("../../../UI/Paint")

local Pen = {}

local pack = Paint.pack

-- A gentle, never repeating wave for hills and shores.
function Pen.wave(x: number, seed: number): number
	return math.sin(x * 0.21 + seed) * 2.4 + math.sin(x * 0.53 + seed * 2.3) * 1.6 + math.sin(x * 0.087 + seed) * 3
end

-- Colours from top to bottom, with dithered seams.
function Pen.sky(canvas: Paint.Canvas, top: number, bottom: number, colors: { Color3 })
	local steps = (#colors - 1) * 3
	for y = top, bottom - 1 do
		local at = (y - top) / (bottom - top) * steps
		local band = math.floor(at)
		local mix = math.max(0, (at - band - 0.5) / 0.5)
		local function tone(step: number): number
			local along = math.min(step / 3, #colors - 1.001)
			local i = math.floor(along)
			return pack(colors[i + 1]:Lerp(colors[i + 2], along - i))
		end
		local a, b = tone(band), tone(band + 1)
		for x = 0, canvas.width - 1 do
			Paint.set(canvas, x, y, if Paint.dither(x, y, mix) then b else a)
		end
	end
end

-- A sun or moon with a ring of shrinking dots.
function Pen.disc(canvas: Paint.Canvas, cx: number, cy: number, radius: number, color: number, halo: number)
	local reach = radius + 12
	for y = cy - reach, cy + reach do
		for x = cx - reach, cx + reach do
			local far = math.sqrt((x - cx) ^ 2 + (y - cy) ^ 2)
			if far < radius then
				Paint.set(canvas, x, y, color)
			elseif far < reach and Paint.halftone(x, y, (reach - far) / 12 * 0.9, 6) then
				Paint.set(canvas, x, y, halo)
			end
		end
	end
end

function Pen.cloud(canvas: Paint.Canvas, x: number, y: number, wide: number, color: number)
	Paint.rect(canvas, x, y, wide, 3, color)
	Paint.rect(canvas, x + 6, y - 3, wide - 18, 3, color)
	Paint.rect(canvas, x + 12, y + 3, wide - 14, 2, color)
end

-- Fills each column from top(x) down to `bottom`, with a brighter edge.
function Pen.land(canvas: Paint.Canvas, bottom: number, color: number, edge: number, top: (x: number) -> number?)
	for x = 0, canvas.width - 1 do
		local y = top(x)
		if y then
			local from = math.floor(y)
			Paint.rect(canvas, x, from, 1, bottom - from, color)
			Paint.rect(canvas, x, from, 1, 2, edge)
		end
	end
end

export type House = { wall: Color3, roof: Color3, window: Color3 }

-- A house seen from the front. `curl` lifts the ends of its roof.
function Pen.house(
	canvas: Paint.Canvas,
	x: number,
	foot: number,
	wide: number,
	tall: number,
	look: House,
	curl: boolean
)
	local wall, shade = pack(look.wall), pack(look.wall:Lerp(Color3.new(0, 0, 0), 0.35))
	local roof, light = pack(look.roof), pack(look.roof:Lerp(Color3.new(1, 1, 1), 0.3))
	local window = pack(look.window)
	Paint.rect(canvas, x, foot - tall, wide, tall, wall)
	Paint.rect(canvas, x + wide - 3, foot - tall, 3, tall, shade)
	for at = x + 4, x + wide - 8, 8 do
		Paint.rect(canvas, at, foot - tall + 5, 4, 4, window)
		Paint.rect(canvas, at + 1, foot - tall + 5, 1, 4, shade)
	end
	local high = math.max(5, wide // 5)
	for row = 0, high - 1 do
		local inset = if curl then row * 2 else row
		Paint.rect(
			canvas,
			x - 3 + inset,
			foot - tall - row,
			wide + 6 - inset * 2,
			1,
			if row == high - 1 then light else roof
		)
	end
	if curl then
		for _, tip in { x - 5, x + wide + 3 } do
			Paint.rect(canvas, tip, foot - tall - 2, 2, 2, roof)
		end
	end
end

return Pen
