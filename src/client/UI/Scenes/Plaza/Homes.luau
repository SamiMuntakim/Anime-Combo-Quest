--!strict
-- What each saved world brings to the plaza, drawn in code: one thing a chapter, in the
-- corner of the person who came with it. Before that it is a pencil sketch, and before
-- that there is nothing. Sizes are art pixels; none is wider than WIDEST.

local Landmarks = require("./Landmarks")
local Paint = require("../../Paint")
local Pen = require("./Pen")

type Canvas = Paint.Canvas

local block, bricks, pillar, planks, roof = Pen.block, Pen.bricks, Pen.pillar, Pen.planks, Pen.roof
local rect, set = Paint.rect, Paint.set
local shades, rgb = Pen.shades, Pen.rgb
local WOOD, STONE, PALE, RED, GOLD = Pen.WOOD, Pen.STONE, Pen.PALE, Pen.RED, Pen.GOLD
local WHITE, INK = rgb(255, 255, 255), Pen.INK
local PAPER, PAPER_SHADE = rgb(250, 244, 230), rgb(214, 200, 200)

local Homes = {}

Homes.WIDEST = 64

local LIST: { Landmarks.Landmark } = {}

-- 1 Redwake Harbor: a rowing boat on trestles with a patched sail, and the barrel.
LIST[1] = {
	width = 64,
	height = 84,
	paint = function(c: Canvas)
		local h = c.height
		local hull, sail = shades(176, 70, 66), shades(238, 214, 196)
		rect(c, 27, 4, 3, h - 26, WOOD.base)
		rect(c, 27, 4, 1, h - 26, WOOD.light)
		-- The sail, fuller in the middle.
		for y = 0, 38 do
			local wide = 9 + math.floor(math.sin(y / 38 * math.pi) * 5) + y // 5
			rect(c, 31, 8 + y, wide, 1, sail.base)
			rect(c, 31, 8 + y, 2, 1, sail.light)
			rect(c, 31 + wide - 3, 8 + y, 3, 1, sail.dark)
		end
		block(c, 36, 22, 9, 8, shades(108, 160, 210))
		rect(c, 40, 19, 1, 14, sail.dark)
		-- A small pennant.
		for i = 0, 6 do
			rect(c, 26 - i, 5 + i // 2, 1, 6 - i // 2, RED.base)
		end
		-- The boat.
		for y = 0, 15 do
			local inset = y * y // 26
			rect(c, 3 + inset, h - 26 + y, 50 - inset * 2, 1, if y % 5 == 4 then hull.dark else hull.base)
		end
		rect(c, 1, h - 28, 54, 3, WOOD.light)
		rect(c, 1, h - 26, 54, 1, WOOD.dark)
		for _, x in { 13, 38 } do
			block(c, x, h - 11, 5, 11, WOOD)
		end
		-- The barrel of water.
		block(c, 47, h - 19, 15, 19, shades(108, 78, 92))
		rect(c, 47, h - 15, 15, 2, STONE.light)
		rect(c, 47, h - 6, 15, 2, STONE.light)
		rect(c, 49, h - 20, 11, 2, rgb(110, 200, 240))
		Pen.outline(c)
	end,
}

-- 2 Duskveil Village: bamboo, a stone lantern and Umbra's roses.
LIST[2] = {
	width = 60,
	height = 88,
	paint = function(c: Canvas)
		local h = c.height
		local cane, leaf = shades(96, 156, 92), rgb(140, 200, 116)
		for i, stem in { { 8, 78 }, { 17, 86 }, { 26, 70 }, { 35, 80 } } do
			local x, tall = stem[1], stem[2]
			pillar(c, x, h - tall, 4, tall, cane)
			for y = h - tall + 6, h - 6, 12 do
				rect(c, x, y + i, 4, 1, cane.deep)
			end
			for j = 0, 3 do
				local side = if (i + j) % 2 == 0 then 1 else -1
				for d = 0, 6 do
					rect(
						c,
						x + 2 + side * (2 + d),
						h - tall + 5 + j * 11 + d // 2,
						2,
						2,
						if d < 4 then leaf else cane.dark
					)
				end
			end
		end
		-- The lantern.
		local moss = shades(118, 116, 146)
		block(c, 41, h - 5, 17, 5, moss)
		pillar(c, 46, h - 22, 7, 17, moss)
		block(c, 42, h - 34, 15, 12, moss)
		rect(c, 46, h - 32, 7, 8, rgb(255, 224, 140))
		rect(c, 49, h - 32, 1, 8, moss.deep)
		roof(c, 49, h - 34, 9, 6, moss)
		-- A low bed of roses.
		block(c, 2, h - 7, 34, 7, WOOD)
		for i = 0, 5 do
			rect(c, 4 + i * 6, h - 12, 3, 5, cane.dark)
			rect(c, 3 + i * 6, h - 14 + i % 2 * 2, 4, 4, RED.base)
			set(c, 4 + i * 6, h - 13 + i % 2 * 2, RED.light)
		end
		Pen.outline(c)
	end,
}

local SIX = ".xx.\nx...\nxxx.\nx..x\n.xx."

-- 3 Palebell Court: a silver bell in its frame, and the box with the tickets.
LIST[3] = {
	width = 60,
	height = 84,
	paint = function(c: Canvas)
		local h = c.height
		local frame, silver = shades(74, 92, 132), shades(196, 212, 222)
		for _, x in { 4, 36 } do
			pillar(c, x, 16, 5, h - 20, frame)
			block(c, x - 2, h - 5, 9, 5, STONE)
		end
		roof(c, 22, 15, 21, 9, frame)
		rect(c, 21, 16, 3, 5, INK)
		-- The bell.
		for y = 0, 26 do
			local half = if y < 6 then 5 + y else 10 + (y - 6) // 6 + (if y > 23 then 2 else 0)
			rect(c, 22 - half, 21 + y, half * 2, 1, silver.base)
			rect(c, 22 - half + 1, 21 + y, 3, 1, silver.light)
			rect(c, 22 + half - 4, 21 + y, 4, 1, silver.dark)
		end
		rect(c, 11, 40, 22, 2, silver.deep)
		Pen.disc(c, 22, 50, 2, GOLD.base)
		-- Now serving: 6.
		block(c, 43, h - 34, 15, 34, shades(120, 72, 128))
		block(c, 45, h - 31, 11, 11, shades(34, 30, 60))
		Pen.stamp(c, 49, h - 28, SIX, { x = rgb(140, 255, 210) })
		rect(c, 46, h - 15, 9, 2, INK)
		rect(c, 48, h - 14, 5, 7, PAPER)
		rect(c, 49, h - 11, 3, 1, RED.base)
		Pen.outline(c)
	end,
}

-- 4 Midnight Railway: the station clock, a bench, and a forgotten suitcase.
LIST[4] = {
	width = 64,
	height = 90,
	paint = function(c: Canvas)
		local h = c.height
		local iron = shades(52, 70, 118)
		pillar(c, 12, 26, 5, h - 30, iron)
		block(c, 7, h - 6, 15, 6, iron)
		rect(c, 10, 44, 9, 2, GOLD.base)
		Pen.disc(c, 14, 14, 13, iron.base)
		Pen.disc(c, 14, 14, 11, GOLD.base)
		Pen.disc(c, 14, 14, 10, PAPER)
		for _, tick in { { 14, 5 }, { 14, 23 }, { 5, 14 }, { 23, 14 } } do
			rect(c, tick[1], tick[2], 1, 1, INK)
		end
		-- Always midnight.
		rect(c, 14, 6, 1, 9, INK)
		rect(c, 13, 9, 3, 1, INK)
		set(c, 14, 14, RED.base)
		-- The sign of the stop.
		block(c, 18, 32, 34, 11, iron)
		rect(c, 21, 35, 28, 2, PAPER)
		rect(c, 21, 39, 17, 1, rgb(170, 190, 230))
		rect(c, 44, 43, 1, 4, iron.dark)
		-- The bench.
		local seat = shades(150, 84, 72)
		block(c, 22, h - 27, 41, 5, seat)
		block(c, 22, h - 20, 41, 4, seat)
		block(c, 20, h - 14, 44, 4, WOOD)
		for _, x in { 24, 57 } do
			rect(c, x, h - 27, 3, 27, iron.base)
		end
		block(c, 34, h - 10, 17, 10, shades(196, 132, 70))
		rect(c, 40, h - 12, 5, 2, WOOD.dark)
		rect(c, 34, h - 6, 17, 1, WOOD.deep)
		Pen.outline(c)
	end,
}

-- 5 Cursebound Academy: the snack machine. The last button has tape over it.
LIST[5] = {
	width = 52,
	height = 82,
	paint = function(c: Canvas)
		local h = c.height
		local case = shades(66, 78, 158)
		block(c, 4, 6, 44, h - 10, case)
		rect(c, 6, h - 4, 6, 4, INK)
		rect(c, 40, h - 4, 6, 4, INK)
		block(c, 7, 9, 38, 9, RED)
		for i = 0, 4 do
			rect(c, 12 + i * 6, 12, 4, 3, if i % 2 == 0 then GOLD.light else WHITE)
		end
		-- Snacks behind glass.
		rect(c, 8, 21, 25, 36, rgb(28, 26, 58))
		local tints = { rgb(255, 120, 130), rgb(255, 210, 90), rgb(120, 220, 160), rgb(130, 190, 255) }
		for row = 0, 3 do
			rect(c, 8, 29 + row * 9, 25, 1, rgb(120, 140, 200))
			for i = 0, 3 do
				if (row * 3 + i) % 7 ~= 5 then
					block(c, 10 + i * 6, 23 + row * 9, 4, 6, shades(200, 130, 120))
					rect(c, 10 + i * 6, 24 + row * 9, 4, 4, tints[(row + i) % 4 + 1])
				end
			end
		end
		for i = 0, 5 do
			rect(c, 10 + i, 26 - i, 1, 6, rgb(150, 170, 225))
		end
		-- Buttons, and E4.
		for row = 0, 4 do
			for i = 0, 1 do
				rect(c, 36 + i * 5, 23 + row * 6, 3, 4, if row == 4 then case.dark else rgb(200, 214, 250))
			end
		end
		rect(c, 34, 48, 12, 2, rgb(236, 220, 150))
		rect(c, 37, 45, 6, 8, rgb(236, 220, 150))
		rect(c, 9, 61, 30, 9, INK)
		rect(c, 11, 63, 26, 2, case.light)
		Pen.outline(c)
	end,
}

-- 6 The Last Rampart: a gate that stands open, and the big pot.
LIST[6] = {
	width = 64,
	height = 80,
	paint = function(c: Canvas)
		local h = c.height
		local wall = shades(168, 150, 160)
		bricks(c, 2, 14, 13, h - 14, wall, 7, 12)
		bricks(c, 49, 14, 13, h - 14, wall, 7, 12)
		bricks(c, 2, 8, 60, 14, wall, 7, 14)
		for i = 0, 5 do
			block(c, 2 + i * 11, 3, 6, 6, wall)
		end
		-- One wing of the door, folded back.
		planks(c, 15, 24, 9, h - 26, WOOD, 4)
		rect(c, 15, 34, 9, 2, STONE.deep)
		rect(c, 15, 60, 9, 2, STONE.deep)
		rect(c, 30, 22, 1, 4, INK)
		Pen.lamp(c, 38, 21, GOLD)
		-- The pot on its fire.
		local pot = shades(78, 84, 108)
		for y = 0, 17 do
			local half = 12 - (if y > 11 then (y - 11) // 2 else 0)
			rect(c, 37 - half, h - 27 + y, half * 2, 1, pot.base)
			rect(c, 37 - half + 1, h - 27 + y, 3, 1, pot.light)
			rect(c, 37 + half - 4, h - 27 + y, 4, 1, pot.dark)
		end
		block(c, 23, h - 30, 28, 4, pot)
		rect(c, 26, h - 31, 22, 2, rgb(255, 186, 96))
		rect(c, 30, h - 31, 3, 1, rgb(255, 232, 160))
		rect(c, 44, h - 42, 2, 12, WOOD.light)
		for i = 0, 5 do
			rect(
				c,
				27 + i * 4,
				h - 7 - (i * 5) % 4,
				3,
				5 + (i * 5) % 4,
				if i % 2 == 0 then rgb(255, 130, 70) else GOLD.light
			)
		end
		rect(c, 25, h - 3, 25, 3, WOOD.deep)
		Pen.outline(c)
	end,
}

-- 7 Capeline City: capes on a washing line.
LIST[7] = {
	width = 64,
	height = 86,
	paint = function(c: Canvas)
		local h = c.height
		for _, x in { 2, 58 } do
			pillar(c, x, 10, 4, h - 14, PALE)
			block(c, x - 2, h - 5, 8, 5, STONE)
			Pen.disc(c, x + 2, 8, 3, GOLD.base)
		end
		for x = 5, 58 do
			rect(c, x, 15 + math.floor(math.sin((x - 5) / 53 * math.pi) * 4), 1, 1, INK)
		end
		local tints = { shades(214, 62, 88), shades(70, 124, 226), shades(248, 186, 70) }
		for i, tint in tints do
			local left = 8 + (i - 1) * 17
			for x = 0, 13 do
				local top = 17 + math.floor(math.sin((left + x - 5) / 53 * math.pi) * 4)
				local long = 34 + (i * 5) % 8 + math.floor(math.sin(x * 1.1 + i) * 2)
				local s = if x % 5 == 0 then tint.dark elseif x % 5 == 2 then tint.light else tint.base
				rect(c, left + x, top, 1, long, s)
			end
			rect(c, left + 2, 15 + i % 2 * 3, 2, 4, WOOD.light)
			rect(c, left + 10, 16 + i % 2 * 3, 2, 4, WOOD.light)
		end
		-- A star on the middle one.
		Pen.stamp(c, 29, 34, "...x...\n..xxx..\nxxxxxxx\n.xxxxx.\n.xx.xx.\n.x...x.", { x = WHITE })
		-- The basket.
		block(c, 22, h - 12, 22, 12, WOOD)
		for x = 23, 42, 4 do
			rect(c, x, h - 11, 1, 10, WOOD.dark)
		end
		rect(c, 25, h - 15, 9, 4, tints[1].base)
		rect(c, 33, h - 14, 8, 3, PAPER)
		Pen.outline(c)
	end,
}

-- 8 Cloudpeak: the golden gong.
LIST[8] = {
	width = 62,
	height = 80,
	paint = function(c: Canvas)
		local h = c.height
		for _, x in { 5, 52 } do
			pillar(c, x, 12, 5, h - 16, RED)
			block(c, x - 3, h - 5, 11, 5, STONE)
			rect(c, x, 24, 5, 2, GOLD.base)
		end
		block(c, 1, 8, 60, 6, RED)
		rect(c, 1, 6, 60, 2, RED.light)
		for side = -1, 1, 2 do
			rect(c, 31 + side * 30 - 2, 3, 3, 5, GOLD.base)
		end
		rect(c, 22, 14, 1, 8, INK)
		rect(c, 39, 14, 1, 8, INK)
		Pen.disc(c, 31, 38, 19, GOLD.dark)
		Pen.disc(c, 30, 37, 17, GOLD.base)
		Pen.disc(c, 31, 38, 11, GOLD.dark)
		Pen.disc(c, 30, 37, 10, GOLD.light)
		Pen.disc(c, 31, 38, 5, GOLD.base)
		rect(c, 18, 28, 3, 6, WHITE)
		rect(c, 20, 25, 3, 3, WHITE)
		-- The mallet leans against it.
		for i = 0, 18 do
			rect(c, 42 + i // 3, h - 24 + i, 2, 1, WOOD.light)
		end
		Pen.disc(c, 41, h - 26, 4, PALE.base)
		-- Clouds at its feet.
		for _, puff in { { 14, 5 }, { 22, 7 }, { 31, 5 } } do
			Pen.disc(c, puff[1], h - puff[2], puff[2] - 1, rgb(236, 224, 244))
		end
		Pen.outline(c)
	end,
}

-- 9 Eclipse Keep: a bookcase with candles, open to everyone.
LIST[9] = {
	width = 60,
	height = 88,
	paint = function(c: Canvas)
		local h = c.height
		local case = shades(92, 60, 96)
		-- A pointed top with a half sun.
		for y = 0, 13 do
			rect(c, 30 - y * 2 - 2, 4 + y, y * 4 + 4, 1, case.base)
		end
		Pen.disc(c, 30, 12, 5, GOLD.base)
		rect(c, 31, 6, 6, 12, case.dark)
		block(c, 2, 18, 56, h - 18, case)
		local tints = {
			shades(196, 66, 78),
			shades(78, 118, 206),
			shades(84, 160, 118),
			shades(222, 166, 76),
			shades(150, 96, 190),
			shades(214, 200, 190),
		}
		for row = 0, 2 do
			local top = 22 + row * 21
			rect(c, 6, top, 48, 18, rgb(40, 22, 54))
			rect(c, 6, top + 18, 48, 2, case.light)
			local x, i = 7, row * 5
			while x < 49 do
				i += 1
				local wide, tall = 3 + i * 7 % 3, 12 + i * 5 % 5
				if i % 8 == 6 then
					-- One leans.
					for d = 0, 11 do
						rect(c, x + d // 3, top + 6 + d, 3, 1, tints[i % 6 + 1].base)
					end
					wide = 7
				else
					block(c, x, top + 18 - tall, wide, tall, tints[i % 6 + 1])
					rect(c, x, top + 21 - tall, wide, 1, GOLD.light)
				end
				x += wide + 1
			end
		end
		for _, x in { 8, 50 } do
			rect(c, x, 12, 3, 6, PAPER)
			rect(c, x + 1, 9, 1, 3, rgb(255, 210, 110))
			set(c, x + 1, 8, rgb(255, 150, 80))
		end
		Pen.outline(c)
	end,
}

-- 10 The Blank Page: the easel with the picture of this very town, half colored in.
LIST[10] = {
	width = 62,
	height = 86,
	paint = function(c: Canvas)
		local h = c.height
		for i = 0, h - 12 do
			rect(c, 30 - i // 4, 6 + i, 3, 1, WOOD.base)
			rect(c, 30 + i // 4, 6 + i, 3, 1, WOOD.dark)
		end
		block(c, 6, 62, 50, 4, WOOD)
		block(c, 4, 12, 54, 50, WOOD)
		rect(c, 7, 15, 48, 44, PAPER)
		-- Sky, roofs and street, but only up to where the pencil is.
		local pencil = rgb(150, 140, 160)
		for x = 7, 54 do
			local colored = x < 34
			local roofs = 34 - (if (x - 7) % 16 < 8 then (x - 7) % 16 // 2 else (16 - (x - 7) % 16) // 2)
			for y = 15, 58 do
				local edge = y == roofs or y == 48
				if colored and not (x > 30 and Paint.dither(x, y, 0.5)) then
					local color = if y < 24
						then rgb(112, 70, 170)
						elseif y < roofs then rgb(250, 140, 130)
						elseif y < 40 then rgb(90, 48, 120)
						elseif y < 48 then rgb(200, 120, 110)
						else rgb(130, 96, 160)
					set(c, x, y, color)
				elseif edge or (y > roofs and y < 48 and (x - 7) % 16 == 8) then
					set(c, x, y, pencil)
				end
			end
		end
		Pen.disc(c, 17, 24, 4, rgb(255, 226, 140))
		-- Small people on it, the nearest one in front.
		for i, x in { 12, 19, 26, 40, 47 } do
			local color = if x < 34 then ({ RED.base, rgb(90, 170, 230), GOLD.base })[i] else pencil
			rect(c, x, 50, 3, 5, color)
			rect(c, x, 47, 3, 3, if x < 34 then rgb(255, 214, 180) else PAPER_SHADE)
		end
		-- The old pencil.
		for i = 0, 12 do
			rect(c, 36 + i, 57 - i, 2, 2, if i < 2 then INK elseif i > 10 then rgb(240, 130, 150) else GOLD.light)
		end
		Pen.outline(c)
	end,
}

Homes.list = LIST

function Homes.picture(chapter: number): Paint.Picture
	local it = LIST[chapter]
	return Paint.picture(`home:{chapter}`, it.width, it.height, it.paint)
end

-- The same thing as a pencil drawing: only where one color meets another.
function Homes.sketch(chapter: number): Paint.Picture
	local it = LIST[chapter]
	return Paint.picture(`home-sketch:{chapter}`, it.width, it.height, function(c)
		local full = Paint.new(it.width, it.height)
		it.paint(full)
		local line, page = rgb(236, 226, 244), rgb(176, 160, 196)
		for y = 0, it.height - 1 do
			for x = 0, it.width - 1 do
				local here = Paint.get(full, x, y)
				if here == INK then
					-- The pencil skips a little.
					if (x * 3 + y * 5) % 7 ~= 0 then
						set(c, x, y, line)
					end
				elseif here ~= 0 and (x + y) % 4 == 0 then
					set(c, x, y, page)
				end
			end
		end
	end)
end

-- What a featured skin stands on (Screens/Home/Pedestal). Its top is TOP over the base.
Homes.TOP = 34

function Homes.pedestal(): Paint.Picture
	return Paint.picture("pedestal", 54, 38, function(c)
		local h = c.height
		local stone = shades(108, 74, 160)
		block(c, 2, h - 8, 50, 8, STONE)
		block(c, 8, h - 28, 38, 20, stone)
		rect(c, 12, h - 24, 30, 12, stone.dark)
		-- A star on the front.
		Pen.stamp(c, 23, h - 22, "...x...\n..xxx..\nxxxxxxx\n.xxxxx.\n.xx.xx.\n.x...x.", { x = GOLD.light })
		block(c, 4, h - 34, 46, 6, GOLD)
		Pen.outline(c)
	end)
end

local RING = ".xx.\nx..x\nx..x\n.xx."

-- Ten Links on a cord for the gate; the first `count` shine.
function Homes.links(count: number): Paint.Picture
	return Paint.picture(`gate-links:{count}`, 72, 10, function(c)
		for x = 0, 71 do
			rect(c, x, 1 + math.floor(math.sin(x / 71 * math.pi) * 2), 1, 1, INK)
		end
		for i = 0, 9 do
			local lit = i < count
			local x, y = 2 + i * 7, 3 + math.floor(math.sin((i + 0.5) / 10 * math.pi) * 2)
			Pen.stamp(c, x, y, RING, { x = if lit then GOLD.light else rgb(74, 62, 112) })
			if lit then
				set(c, x + 1, y, WHITE)
			end
		end
		Pen.outline(c)
	end)
end

return Homes
