--!strict
-- Brushes for the festival and season scenes: 640×360 art pixels, two canvas
-- pixels each. The part every device shows is x 80..560, y 45..315.

local Paint = require("../Paint")

local Brush = {}

local W, H = 640, 360
Brush.W, Brush.H = W, H

local pack = Paint.pack

-- Colours from top to bottom. Each band ends in a dithered seam.
function Brush.sky(canvas: Paint.Canvas, top: number, bottom: number, colors: { Color3 })
	local steps, perColor = {}, 3
	local last = (#colors - 1) * perColor
	for i = 0, last do
		local at = i / perColor
		local index = math.min(math.floor(at) + 1, #colors - 1)
		steps[i] = pack(colors[index]:Lerp(colors[index + 1], at - (index - 1)))
	end
	for y = top, bottom - 1 do
		local level = (y - top) / (bottom - top) * last
		local index = math.floor(level)
		local mix = math.max(0, (level - index - 0.6) / 0.4)
		for x = 0, W - 1 do
			local pick = if mix > 0 and Paint.dither(x, y, mix) then index + 1 else index
			buffer.writeu32(canvas.data, (y * W + x) * 4, steps[math.min(pick, last)])
		end
	end
end

-- A disc, with a ring of shrinking dots around it if `halo` is given.
function Brush.disc(canvas: Paint.Canvas, cx: number, cy: number, radius: number, color: number, halo: number?)
	local reach = if halo then radius + math.max(10, radius // 3) else radius
	for y = cy - reach, cy + reach do
		for x = cx - reach, cx + reach do
			local d = math.sqrt((x - cx) ^ 2 + (y - cy) ^ 2)
			if d < radius then
				Paint.set(canvas, x, y, color)
			elseif halo and d < reach and Paint.halftone(x, y, (reach - d) / (reach - radius) * 0.9, 6) then
				Paint.set(canvas, x, y, halo)
			end
		end
	end
end

-- Any flat shape from its corners, in order: { x, y, x, y, ... }.
function Brush.poly(canvas: Paint.Canvas, points: { number }, color: number)
	local count = #points // 2
	local top: number, bottom: number = math.huge, -math.huge
	for i = 1, count do
		local y: number = points[i * 2]
		top, bottom = math.min(top, y), math.max(bottom, y)
	end
	for y = math.floor(top), math.ceil(bottom) - 1 do
		local cuts: { number } = {}
		for i = 1, count do
			local j = i % count + 1
			local x0, y0, x1, y1 = points[i * 2 - 1], points[i * 2], points[j * 2 - 1], points[j * 2]
			if (y0 <= y + 0.5) ~= (y1 <= y + 0.5) then
				table.insert(cuts, x0 + (y + 0.5 - y0) / (y1 - y0) * (x1 - x0))
			end
		end
		table.sort(cuts)
		for i = 1, #cuts - 1, 2 do
			local from = math.round(cuts[i])
			Paint.rect(canvas, from, y, math.max(1, math.round(cuts[i + 1]) - from), 1, color)
		end
	end
end

-- A straight line, `thick` pixels wide.
function Brush.line(canvas: Paint.Canvas, x0: number, y0: number, x1: number, y1: number, thick: number, color: number)
	local steps = math.max(math.abs(x1 - x0), math.abs(y1 - y0), 1)
	for i = 0, steps do
		local x, y = x0 + (x1 - x0) * i / steps, y0 + (y1 - y0) * i / steps
		Paint.rect(canvas, math.round(x - thick / 2), math.round(y - thick / 2), thick, thick, color)
	end
end

-- A puffy cloud with a flat bottom, `width` wide, lit from above.
function Brush.cloud(canvas: Paint.Canvas, x: number, base: number, width: number, light: number, shade: number)
	for pass, color in { shade, light } do
		for i, puff in { { -0.32, 0.17 }, { -0.08, 0.27 }, { 0.17, 0.22 }, { 0.36, 0.13 } } do
			local radius = math.floor(width * puff[2])
			local cx = math.floor(x + width * puff[1])
			local lift = if pass == 2 then 3 + i % 2 else 0
			for dy = -radius, 0 do
				local half = math.floor(math.sqrt(radius * radius - dy * dy))
				if pass == 1 or dy < -radius * 0.3 then
					Paint.rect(
						canvas,
						cx - half + lift,
						base + dy - (lift // 2),
						math.max(0, half * 2 - lift * 2),
						1,
						color
					)
				end
			end
		end
	end
end

-- A gear wheel with a hole in the middle.
function Brush.gear(
	canvas: Paint.Canvas,
	cx: number,
	cy: number,
	radius: number,
	teeth: number,
	turn: number,
	colors: { edge: number, face: number, dark: number },
	hole: number?
)
	local spokes = math.max(4, teeth // 3)
	for y = cy - radius - 1, cy + radius + 1 do
		for x = cx - radius - 1, cx + radius + 1 do
			local d = math.sqrt((x - cx) ^ 2 + (y - cy) ^ 2)
			local angle = math.atan2(y - cy, x - cx) + turn
			local tooth = math.sin(angle * teeth) > -0.1
			local rim = radius * (if tooth then 1 else 0.86)
			if d > rim then
				continue
			end
			local color: number? = colors.face
			if d < radius * 0.12 then
				color = hole or colors.dark
			elseif d > rim - 2 or d < radius * 0.22 then
				color = colors.edge
			elseif d < radius * 0.62 then
				-- Open between the spokes.
				color = if math.abs(math.sin(angle * spokes / 2)) < 0.3 then colors.dark else hole
			end
			if color then
				Paint.set(canvas, x, y, color)
			end
		end
	end
end

-- Fills each column from height(x) down to `bottom`, in steps of 2.
function Brush.ridge(canvas: Paint.Canvas, bottom: number, color: number, height: (number) -> number)
	for x = 0, W - 1, 2 do
		local top = bottom - math.floor(height(x) / 2) * 2
		Paint.rect(canvas, x, top, 2, bottom - top, color)
	end
end

-- A temple tower. `flip` hangs it from above: `base` is then its top edge.
-- `cap` colours the roofs' upper edge (snow, moonlight).
function Brush.tower(
	canvas: Paint.Canvas,
	x: number,
	base: number,
	width: number,
	floors: number,
	color: number,
	lamp: number?,
	cap: number?,
	flip: boolean?
)
	local function rect(rx: number, ry: number, w: number, h: number, fill: number)
		Paint.rect(canvas, rx, if flip then 2 * base - ry - h else ry, w, h, fill)
	end
	local y, w = base, width
	for _ = 1, floors do
		rect(x - w // 2 + 6, y - 18, w - 12, 18, color)
		if lamp then
			for i = -1, 1 do
				rect(x + i * (w // 4) - 2, y - 13, 5, 7, lamp)
			end
		end
		y -= 18
		for i = 0, 8 do
			local half = w // 2 + 8 - i * 2
			rect(x - half, y - i, half * 2, 1, color)
		end
		for side = -1, 1, 2 do
			rect(x + side * (w // 2 + 8) - 2, y - 3, 4, 3, color)
		end
		if cap then
			for i = 5, 8 do
				local half = w // 2 + 8 - i * 2
				rect(x - half, y - i, half * 2, 1, cap)
			end
			for side = -1, 1, 2 do
				rect(x + side * (w // 2 + 8) - 2, y - 5, 4, 2, cap)
				rect(x + side * (w // 2 + 2) - 5, y - 3, 10, 2, cap)
			end
		end
		y -= 8
		w -= 12
	end
	rect(x - 1, y - 14, 2, 14, color)
	-- Rings on the tip, smaller towards the top.
	for i = 0, 2 do
		rect(x - 4 + i, y - 4 - i * 3, 8 - i * 2, 2, color)
	end
end

-- A cord that sags between two points. Calls `each` along it, `count` times.
function Brush.cord(
	canvas: Paint.Canvas,
	from: { number },
	to: { number },
	sag: number,
	color: number,
	count: number,
	each: (x: number, y: number, index: number) -> ()
)
	local function at(a: number): (number, number)
		return math.round(from[1] + (to[1] - from[1]) * a),
			math.round(from[2] + (to[2] - from[2]) * a + math.sin(a * math.pi) * sag)
	end
	local steps = math.max(math.abs(to[1] - from[1]), 1)
	for i = 0, steps do
		local x, y = at(i / steps)
		Paint.rect(canvas, x, y, 1, 2, color)
	end
	for i = 1, count do
		local x, y = at((i - 0.5) / count)
		each(x, y + 2, i)
	end
end

-- A round paper lantern hanging from (x, y), `size` wide.
function Brush.lantern(canvas: Paint.Canvas, x: number, y: number, size: number, paper: Color3, glow: Color3)
	local ink, edge = pack(paper:Lerp(Color3.new(0, 0, 0), 0.55)), pack(paper)
	local mid, hot = pack(paper:Lerp(glow, 0.45)), pack(glow)
	local tall = math.floor(size * 1.15)
	-- Warm air around it.
	for dy = -size, tall + size do
		for dx = -size * 3 // 2, size * 3 // 2 do
			local d = math.sqrt(dx * dx + (dy - tall / 2) ^ 2) / (size * 1.5)
			if d < 1 and Paint.halftone(x + dx, y + dy, (1 - d) * 0.6, 4) then
				Paint.set(canvas, x + dx, y + dy, edge)
			end
		end
	end
	Paint.rect(canvas, x - size // 4, y, size // 2, 2, ink)
	for row = 0, tall - 1 do
		local a = (row + 0.5) / tall * 2 - 1
		local half = math.floor(size / 2 * math.sqrt(1 - a * a * 0.72))
		for dx = -half, half do
			local near = math.abs(dx) / math.max(half, 1)
			local color = if near == 1 then ink elseif near < 0.38 then hot elseif near < 0.7 then mid else edge
			if row % 5 == 4 and near < 1 then
				color = edge
			end
			Paint.set(canvas, x + dx, y + 2 + row, color)
		end
	end
	Paint.rect(canvas, x - size // 4, y + 2 + tall, size // 2, 2, ink)
	Paint.rect(canvas, x, y + 4 + tall, 1, 5, edge)
end

function Brush.stars(canvas: Paint.Canvas, count: number, bottom: number, color: number)
	for i = 0, count do
		local x, y = (i * 137 + 31) % W, (i * i * 7 + i * 29 + 13) % bottom
		Paint.set(canvas, x, y, color)
		if i % 7 == 0 then
			for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
				Paint.set(canvas, x + d[1], y + d[2], color)
			end
		end
	end
end

return Brush
