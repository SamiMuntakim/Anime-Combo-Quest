--!strict
-- Brushes for things that stand on the plaza: shaded wood, stone and roofs, and
-- the dark outline that makes them match the units. Sizes are art pixels, y
-- grows downwards.

local Moods = require("./Moods")
local Paint = require("../../Paint")
local Theme = require("../../Theme")

type Canvas = Paint.Canvas

-- From lit to shaded, packed.
export type Shades = { light: number, base: number, dark: number, deep: number }

local Pen = {}

local INK = Paint.pack(Theme.INK)
Pen.INK = INK

local function color(name: string): Color3
	return assert(Moods.now.tones[name], `no tone called {name}`)
end
Pen.color = color

local WARM, COOL = color("warm"), color("cool")

-- Lit and shaded in the light of the mood.
function Pen.shades(r: number, g: number, b: number): Shades
	local base = Color3.fromRGB(r, g, b)
	return {
		light = Paint.pack(base:Lerp(WARM, 0.38)),
		base = Paint.pack(base),
		dark = Paint.pack(base:Lerp(COOL, 0.35)),
		deep = Paint.pack(base:Lerp(COOL, 0.62)),
	}
end

-- A colour of the mood (UI/Scenes/Plaza/Moods), alone or lit and shaded.
function Pen.tone(name: string): number
	return Paint.pack(color(name))
end

function Pen.toneShades(name: string): Shades
	local base = color(name)
	return Pen.shades(math.round(base.R * 255), math.round(base.G * 255), math.round(base.B * 255))
end

Pen.WOOD = Pen.shades(150, 88, 66)
Pen.STONE = Pen.toneShades("stone")
Pen.PALE = Pen.toneShades("pale")
Pen.RED = Pen.shades(206, 48, 62)
Pen.GOLD = Pen.shades(250, 178, 48)
Pen.PLASTER = Pen.toneShades("plaster")

function Pen.rgb(r: number, g: number, b: number): number
	return Paint.pack(Color3.fromRGB(r, g, b))
end

-- A block with a lit top and left edge.
function Pen.block(canvas: Canvas, x: number, y: number, w: number, h: number, s: Shades)
	Paint.rect(canvas, x, y, w, h, s.base)
	Paint.rect(canvas, x + w - 2, y, 2, h, s.dark)
	Paint.rect(canvas, x, y + h - 2, w, 2, s.dark)
	Paint.rect(canvas, x, y, 1, h, s.light)
	Paint.rect(canvas, x, y, w, 1, s.light)
end

-- A round post.
function Pen.pillar(canvas: Canvas, x: number, y: number, w: number, h: number, s: Shades)
	Paint.rect(canvas, x, y, w, h, s.base)
	Paint.rect(canvas, x + 1, y, math.max(1, w // 5), h, s.light)
	Paint.rect(canvas, x + w - math.max(1, w // 3), y, math.max(1, w // 3), h, s.dark)
end

-- Courses of cut stone.
function Pen.bricks(canvas: Canvas, x: number, y: number, w: number, h: number, s: Shades, row: number, long: number)
	Paint.rect(canvas, x, y, w, h, s.base)
	for i = 0, (h - 1) // row do
		local top = y + i * row
		Paint.rect(canvas, x, top, w, 1, s.light)
		local tall = math.min(row, y + h - top)
		if tall == row then
			Paint.rect(canvas, x, top + row - 1, w, 1, s.dark)
		end
		for at = x + (i % 2) * long // 2, x + w - 1, long do
			Paint.rect(canvas, at, top, 1, tall, s.dark)
		end
	end
end

-- Boards side by side.
function Pen.planks(canvas: Canvas, x: number, y: number, w: number, h: number, s: Shades, wide: number)
	Paint.rect(canvas, x, y, w, h, s.base)
	for at = 0, w - 1, wide do
		Paint.rect(canvas, x + at, y, 1, h, s.dark)
		Paint.rect(canvas, x + at + 1, y, 1, h, s.light)
		-- A knot here and there.
		local knot = (at * 7 + 5) % math.max(h - 2, 1)
		Paint.rect(canvas, x + at + wide // 2, y + knot, 2, 1, s.dark)
	end
end

-- A curved tile roof whose eaves turn up at the tips. `y` is its lower edge.
function Pen.roof(canvas: Canvas, cx: number, y: number, half: number, tall: number, s: Shades)
	for i = 0, tall - 1 do
		-- Wide at the bottom, then quickly in: a sagging slope.
		local a = i / math.max(tall - 1, 1)
		local reach = math.floor(half - (half * 0.42) * (1 - (1 - a) ^ 1.7))
		for x = -reach, reach - 1 do
			local tile = (x + reach) % 5
			local color = if tile == 0 then s.deep elseif tile == 1 then s.light elseif tile == 4 then s.dark else s.base
			if i <= 1 then
				color = if i == 0 then s.deep else s.light
			elseif i % 5 == 0 and tile ~= 0 then
				color = s.dark
			end
			Paint.set(canvas, cx + x, y - i, color)
		end
	end
	for side = -1, 1, 2 do
		for i = 0, 6 do
			local x = cx + side * (half + i - 3)
			Paint.rect(
				canvas,
				if side < 0 then x - 1 else x - 1,
				y - 2 - i // 2 - (if i > 4 then 1 else 0),
				2,
				3,
				s.base
			)
		end
	end
	local top = math.floor(half * 0.58)
	Pen.block(canvas, cx - top - 2, y - tall - 2, top * 2 + 4, 4, s)
end

function Pen.disc(canvas: Canvas, cx: number, cy: number, radius: number, color: number)
	for y = -radius, radius do
		for x = -radius, radius do
			if x * x + y * y <= radius * radius + radius * 0.6 then
				Paint.set(canvas, cx + x, cy + y, color)
			end
		end
	end
end

-- A small paper lamp hanging from (x, y).
function Pen.lamp(canvas: Canvas, x: number, y: number, s: Shades)
	local hot = Pen.rgb(255, 244, 180)
	Paint.rect(canvas, x, y, 1, 2, INK)
	Paint.rect(canvas, x - 2, y + 2, 5, 1, INK)
	Paint.rect(canvas, x - 3, y + 3, 7, 7, s.base)
	Paint.rect(canvas, x - 1, y + 3, 3, 7, hot)
	Paint.rect(canvas, x - 3, y + 6, 7, 1, s.light)
	Paint.rect(canvas, x + 3, y + 3, 1, 7, s.dark)
	Paint.rect(canvas, x - 2, y + 10, 5, 1, INK)
end

-- Letters: x is a pixel of the colour, anything else is left alone.
function Pen.stamp(canvas: Canvas, x: number, y: number, art: string, colors: { [string]: number })
	for row, line in string.split(art, "\n") do
		for column = 1, #line do
			local color = colors[string.sub(line, column, column)]
			if color then
				Paint.set(canvas, x + column - 1, y + row - 1, color)
			end
		end
	end
end

-- Snow lying on whatever has open sky above it.
function Pen.snow(canvas: Canvas, deep: number)
	local white, shade = Pen.rgb(236, 243, 247), Pen.rgb(190, 210, 224)
	for x = 0, canvas.width - 1 do
		for y = 0, canvas.height - 1 do
			if Paint.get(canvas, x, y) ~= 0 then
				local tall = deep + (x // 3 * 5) % 3 - 1
				for i = 0, tall - 1 do
					if Paint.get(canvas, x, y + i) ~= 0 then
						Paint.set(canvas, x, y + i, if i == tall - 1 then shade else white)
					end
				end
				break
			end
		end
	end
end

-- One dark pixel around everything painted so far.
function Pen.outline(canvas: Canvas)
	local w, h = canvas.width, canvas.height
	local solid = buffer.create(w * h)
	for i = 0, w * h - 1 do
		if buffer.readu32(canvas.data, i * 4) >= 0x80000000 then
			buffer.writeu8(solid, i, 1)
		end
	end
	local function at(x: number, y: number): boolean
		return x >= 0 and y >= 0 and x < w and y < h and buffer.readu8(solid, y * w + x) == 1
	end
	for y = 0, h - 1 do
		for x = 0, w - 1 do
			if not at(x, y) and (at(x - 1, y) or at(x + 1, y) or at(x, y - 1) or at(x, y + 1)) then
				Paint.set(canvas, x, y, INK)
			end
		end
	end
end

return Pen
