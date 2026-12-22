--!strict
-- The things that stand on the plaza, drawn in code. Each is one picture with
-- its feet on the lower edge. Sizes are art pixels.

local Paint = require("../../Paint")
local Pen = require("./Pen")

type Canvas = Paint.Canvas
export type Landmark = { width: number, height: number, frames: number?, paint: (Canvas) -> () }

local block, bricks, pillar, planks, roof = Pen.block, Pen.bricks, Pen.pillar, Pen.planks, Pen.roof
local rect, set = Paint.rect, Paint.set
local shades, rgb = Pen.shades, Pen.rgb
local WOOD, STONE, PALE, RED, GOLD = Pen.WOOD, Pen.STONE, Pen.PALE, Pen.RED, Pen.GOLD
local WHITE = rgb(255, 255, 255)

local SWORDS = [[
aw.........wa
waw.......waw
.waw.....waw.
..waw...waw..
...waw.waw...
....wawaw....
.....waw.....
..g.waway.g..
...gaw.wag...
...ngg.ggn...
..nn.g.g.nn..
.nn.......nn.
.n.........n.]]

local LIST: { [string]: Landmark } = {}

-- The way into every battle: a great red gate around a portal.
LIST.gate = {
	width = 176,
	height = 146,
	paint = function(c: Paint.Canvas)
		local h = c.height
		-- Steps up to it.
		bricks(c, 6, h - 8, 164, 8, STONE, 8, 22)
		bricks(c, 18, h - 15, 140, 7, PALE, 7, 20)
		for _, x in { 30, 130 } do
			pillar(c, x, 34, 16, h - 49, RED)
			block(c, x - 4, h - 29, 24, 14, STONE)
			-- Gold bands and paper charms.
			rect(c, x, 62, 16, 3, GOLD.base)
			rect(c, x, 62, 16, 1, GOLD.light)
			rect(c, x + 4, 72, 8, 18, PALE.light)
			for i = 0, 3 do
				rect(c, x + 6, 75 + i * 4, 4, 2, RED.base)
			end
		end
		block(c, 20, 44, 136, 9, RED)
		block(c, 78, 34, 20, 20, GOLD)
		Pen.stamp(c, 82, 37, SWORDS, { w = WHITE, a = Pen.INK, g = RED.base, n = WOOD.dark, y = RED.base })
		-- The top beam sweeps up at both ends.
		for i = 0, 10 do
			local half = 76 + i // 2
			for x = -half, half - 1 do
				local lift = math.max(0, math.abs(x) - 44) ^ 2 // 110
				local color = if i <= 2
					then Pen.shades(58, 40, 104).base
					elseif i == 3 then RED.light
					elseif i > 8 then RED.dark
					else RED.base
				set(c, 88 + x, 22 + i - lift, color)
			end
		end
		for _, x in { 12, 164 } do
			Pen.lamp(c, x, 32, RED)
		end
		Pen.outline(c)
	end,
}

-- The light inside the gate, turning. Four frames side by side.
LIST.portal = {
	width = 336,
	height = 80,
	frames = 4,
	paint = function(c: Paint.Canvas)
		local wide, h = 84, 80
		local colors = {
			rgb(30, 18, 92),
			rgb(52, 40, 160),
			rgb(66, 92, 226),
			rgb(80, 168, 255),
			rgb(150, 232, 255),
			WHITE,
		}
		for frame = 0, 3 do
			for y = 0, h - 1 do
				for x = 0, wide - 1 do
					local dx, dy = (x - wide / 2 + 0.5) / (wide / 2), (y - h / 2 + 0.5) / (h / 2)
					local far = math.sqrt(dx * dx + dy * dy)
					local turn = math.atan2(dy, dx) + far * 5.2 - frame * math.pi / 6
					local arm = (math.sin(turn * 3) + 1) / 2
					local level = arm * 2.6 + (1 - math.min(far, 1)) * 3.6
					local index = math.floor(level)
					if Paint.dither(x, y, level - index) then
						index += 1
					end
					set(c, frame * wide + x, y, colors[math.clamp(index + 1, 1, #colors)])
				end
			end
		end
	end,
}

-- Where new teammates appear.
LIST.altar = {
	width = 150,
	height = 96,
	paint = function(c: Paint.Canvas)
		local h = c.height
		local stone, rune = shades(116, 76, 158), rgb(255, 150, 226)
		bricks(c, 4, h - 9, 142, 9, STONE, 9, 24)
		bricks(c, 18, h - 18, 114, 9, stone, 9, 20)
		bricks(c, 34, h - 28, 82, 10, PALE, 10, 18)
		-- Runes glow along the steps.
		for i = 0, 6 do
			local x = 27 + i * 16
			rect(c, x, h - 15, 5, 1, rune)
			rect(c, x + (i % 3), h - 16, 2, 4, rune)
		end
		-- Two horned posts.
		for side = -1, 1, 2 do
			local x = 75 + side * 58
			pillar(c, x - 6, 26, 12, h - 35, stone)
			block(c, x - 9, h - 18, 18, 9, STONE)
			block(c, x - 8, 22, 16, 6, GOLD)
			for i = 0, 15 do
				rect(c, x - side * (i * i // 34) - 3 + i // 6, 21 - i, math.max(2, 7 - i // 3), 1, stone.light)
			end
			Pen.disc(c, x, 40, 3, rune)
			set(c, x - 1, 39, WHITE)
		end
		-- The bowl the crystal floats over.
		block(c, 55, h - 34, 40, 6, GOLD)
		rect(c, 59, h - 35, 32, 2, rune)
		rect(c, 65, h - 35, 20, 1, WHITE)
		Pen.outline(c)
	end,
}

LIST.crystal = {
	width = 30,
	height = 50,
	paint = function(c: Paint.Canvas)
		local faces = { rgb(255, 214, 246), rgb(255, 128, 214), rgb(214, 60, 178), rgb(146, 34, 150) }
		for y = 0, 47 do
			local half = if y < 16 then 1 + y * 12 / 16 else 13 * (1 - (y - 16) / 32)
			for x = -math.floor(half), math.floor(half) do
				local a = x / math.max(half, 1)
				local face = if a < -0.45 then 1 elseif a < 0.1 then 2 elseif a < 0.6 then 3 else 4
				if y >= 16 and face < 4 then
					face += 1
				end
				set(c, 15 + x, 1 + y, faces[face])
			end
		end
		rect(c, 10, 11, 2, 7, WHITE)
		rect(c, 12, 8, 2, 3, WHITE)
		Pen.outline(c)
	end,
}

local BOTTLE = [[
.nn.
.ww.
.cc.
cwcc
cccc
cccc
.cc.]]

LIST.shop = {
	width = 150,
	height = 118,
	paint = function(c: Paint.Canvas)
		local h = c.height
		local inside = shades(70, 36, 78)
		rect(c, 16, 48, 118, h - 50, inside.base)
		rect(c, 16, 48, 118, 8, inside.deep)
		-- A shelf with things to look at.
		rect(c, 20, 74, 110, 2, WOOD.light)
		local tints =
			{ rgb(255, 96, 120), rgb(110, 200, 255), rgb(140, 236, 130), rgb(255, 214, 84), rgb(200, 130, 255) }
		for i = 0, 9 do
			Pen.stamp(c, 23 + i * 11, 66, BOTTLE, { n = WOOD.light, w = WHITE, c = tints[i % 5 + 1] })
		end
		for _, x in { 10, 132 } do
			pillar(c, x, 40, 8, h - 40, WOOD)
		end
		-- The counter.
		planks(c, 8, h - 32, 134, 30, WOOD, 12)
		block(c, 4, h - 37, 142, 6, Pen.shades(186, 116, 78))
		rect(c, 8, h - 3, 134, 3, WOOD.deep)
		local cloth = shades(132, 66, 214)
		rect(c, 62, h - 31, 26, 14, cloth.base)
		rect(c, 62, h - 31, 26, 2, cloth.light)
		rect(c, 62, h - 17, 26, 1, GOLD.base)
		Pen.disc(c, 75, h - 23, 5, GOLD.base)
		Pen.disc(c, 74, h - 24, 3, GOLD.light)
		-- A sword and a gift on top.
		rect(c, 22, h - 40, 22, 2, rgb(214, 226, 246))
		rect(c, 18, h - 42, 2, 6, GOLD.base)
		block(c, 112, h - 49, 14, 12, RED)
		rect(c, 118, h - 49, 3, 12, GOLD.light)
		-- Striped awning with a wavy edge.
		for x = 0, 149 do
			local stripe = (x // 12) % 2 == 0
			local s = if stripe then cloth else shades(250, 226, 226)
			local dip = math.abs((x % 12) - 5.5)
			for y = 0, 27 do
				local lean = (27 - y) // 3
				if x >= lean and x < 150 - lean then
					set(c, x, 26 + y, if y < 2 then s.light elseif y > 20 then s.dark else s.base)
				end
			end
			rect(c, x, 54, 1, 5 - math.floor(dip / 1.6), s.dark)
		end
		block(c, 6, 21, 138, 6, WOOD)
		Pen.lamp(c, 8, 60, RED)
		Pen.lamp(c, 141, 60, RED)
		Pen.outline(c)
	end,
}

LIST.quests = {
	width = 104,
	height = 104,
	paint = function(c: Paint.Canvas)
		local h = c.height
		for _, x in { 12, 84 } do
			pillar(c, x, 24, 8, h - 24, WOOD)
			block(c, x - 3, h - 6, 14, 6, STONE)
		end
		block(c, 6, 32, 92, 50, WOOD)
		planks(c, 10, 36, 84, 42, shades(178, 112, 74), 14)
		local paper, line = rgb(255, 244, 220), rgb(170, 130, 140)
		local pins = { RED.base, rgb(70, 160, 250), rgb(80, 200, 120), GOLD.base }
		for i, note in
			{
				{ 14, 39, 16, 20 },
				{ 34, 38, 22, 15 },
				{ 61, 40, 14, 18 },
				{ 78, 38, 14, 15 },
				{ 33, 57, 15, 18 },
				{ 52, 61, 22, 14 },
				{ 78, 57, 13, 17 },
				{ 15, 62, 14, 13 },
			}
		do
			local x, y, w, tall = note[1], note[2], note[3], note[4]
			rect(c, x + 1, y + 1, w, tall, WOOD.dark)
			rect(c, x, y, w, tall, if i % 4 == 2 then GOLD.light else paper)
			for row = y + 5, y + tall - 3, 3 do
				rect(c, x + 2, row, w - 4 - (row * i) % 4, 1, line)
			end
			rect(c, x + w // 2, y + 1, 2, 2, pins[i % 4 + 1])
		end
		-- One done.
		Pen.stamp(c, 55, 62, "......g\n.....gg\ng...gg.\ngg.gg..\n.ggg...\n..g....", { g = rgb(50, 180, 90) })
		roof(c, 52, 32, 48, 17, shades(70, 104, 168))
		Pen.outline(c)
	end,
}

local TROPHY = [[
.yyyyyyyyyyyyyyy.
.lwyyyyyyyyyyodd.
yylwyyyyyyyyodyyy
y.lwyyyyyyyyod..y
y.lwyyyyyyyyod..y
yylwyyyyyyyyodyyy
.ylwyyyyyyyyody..
...lwyyyyyyod....
....lyyyyyod.....
.....lyyyod......
......lyod.......
.......yd........
.......yd........
......lyod.......
....lyyyyodd.....
...lyyyyyyodd....]]

LIST.leaders = {
	width = 64,
	height = 112,
	paint = function(c: Paint.Canvas)
		local h = c.height
		bricks(c, 4, h - 10, 56, 10, STONE, 10, 18)
		block(c, 10, h - 62, 44, 52, shades(92, 62, 150))
		block(c, 14, h - 58, 36, 40, shades(60, 40, 110))
		local row = rgb(214, 190, 255)
		for i, color in { GOLD.light, rgb(214, 226, 246), rgb(236, 150, 92), row, row } do
			rect(c, 18, h - 60 + i * 7, 4, 4, color)
			rect(c, 25, h - 59 + i * 7, 20 - i * 2, 2, color)
		end
		block(c, 6, h - 68, 52, 7, GOLD)
		Pen.stamp(c, 23, h - 84, TROPHY, {
			y = GOLD.base,
			l = GOLD.light,
			w = WHITE,
			o = GOLD.dark,
			d = GOLD.deep,
		})
		Pen.outline(c)
	end,
}

local ONE, TWO, THREE =
	"..x..\n.xx..\n..x..\n..x..\n..x..\n..x..\n.xxx.",
	".xxx.\nx...x\n....x\n...x.\n..x..\n.x...\nxxxxx",
	"xxxx.\n....x\n....x\n.xxx.\n....x\n....x\nxxxx."

-- Three steps. Where the feet go is in Screens/Home/Podium.
LIST.podium = {
	width = 118,
	height = 44,
	paint = function(c: Paint.Canvas)
		local h = c.height
		local silver, bronze = shades(178, 186, 214), shades(214, 128, 82)
		for _, step in
			{ { 2, 18, 40, silver, TWO }, { 78, 12, 38, bronze, THREE }, { 38, 34, 42, GOLD, ONE } } :: { { any } }
		do
			local x, tall, wide, s = step[1], step[2], step[3], step[4]
			block(c, x, h - tall - 4, wide, tall + 4, s)
			rect(c, x, h - tall - 4, wide, 4, s.light)
			rect(c, x, h - tall, wide, 1, s.dark)
			if tall > 12 then
				Pen.stamp(c, x + wide // 2 - 2, h - tall + 4, step[5], { x = s.deep })
			else
				Pen.stamp(c, x + wide // 2 - 2, h - 10, step[5], { x = s.deep })
			end
		end
		rect(c, 1, h - 3, 116, 3, STONE.dark)
		Pen.outline(c)
	end,
}

LIST.dummy = {
	width = 54,
	height = 66,
	paint = function(c: Paint.Canvas)
		local h = c.height
		local straw = shades(226, 170, 84)
		-- Arms, body and head are bundles of straw.
		pillar(c, 24, 40, 6, h - 44, WOOD)
		block(c, 4, 25, 46, 6, WOOD)
		for _, x in { 2, 44 } do
			for i = 0, 7 do
				rect(c, x + i, 21 + (i * 5) % 4, 1, 13 - (i * 3) % 4, if i % 3 == 0 then straw.light else straw.base)
			end
		end
		for x = -10, 10 do
			local tall = 26 + (x * x * 3) % 4
			rect(c, 27 + x, 22, 1, tall, if x % 4 == 0 then straw.dark elseif x < -5 then straw.light else straw.base)
		end
		rect(c, 16, 38, 23, 3, RED.dark)
		rect(c, 16, 38, 23, 1, RED.base)
		Pen.disc(c, 27, 12, 9, straw.base)
		for i = -8, 8, 3 do
			rect(c, 27 + i, 6 + math.abs(i) // 2, 1, 12 - math.abs(i), straw.dark)
		end
		rect(c, 19, 4, 17, 3, RED.base)
		rect(c, 36, 5, 4, 2, RED.base)
		rect(c, 23, 11, 2, 4, Pen.INK)
		rect(c, 30, 11, 2, 4, Pen.INK)
		rect(c, 25, 17, 5, 1, Pen.INK)
		-- The target.
		Pen.disc(c, 27, 30, 6, WHITE)
		Pen.disc(c, 27, 30, 4, RED.base)
		Pen.disc(c, 27, 30, 1, WHITE)
		block(c, 14, h - 6, 26, 6, STONE)
		Pen.outline(c)
	end,
}

LIST.arena = {
	width = 190,
	height = 132,
	paint = function(c: Paint.Canvas)
		local h = c.height
		local wall, dark = shades(170, 132, 158), rgb(40, 22, 66)
		bricks(c, 6, 46, 178, h - 46, wall, 9, 24)
		-- Two rows of arches; the big one is the way in.
		for i = 0, 6 do
			local x = 14 + i * 24
			for y = 0, 21 do
				local half = if y < 7 then math.floor(math.sqrt(49 - (7 - y) ^ 2)) else 7
				rect(c, x + 8 - half, 58 + y, half * 2, 1, if y > 14 then rgb(120, 52, 92) else dark)
			end
		end
		for y = 0, 41 do
			local half = if y < 22 then math.floor(math.sqrt(22 * 22 - (22 - y) ^ 2)) else 22
			rect(c, 95 - half - 4, h - 42 + y, half * 2 + 8, 1, GOLD.base)
			rect(c, 95 - half, h - 42 + y, half * 2, 1, if (y // 3) % 2 == 0 then rgb(62, 34, 92) else dark)
		end
		block(c, 0, 40, 190, 8, shades(208, 170, 184))
		for i = 0, 15 do
			block(c, 2 + i * 12, 32, 7, 9, wall)
		end
		for _, x in { 24, 146 } do
			-- Long banners.
			block(c, x, 48, 20, 5, GOLD)
			local flag = shades(48, 108, 224)
			rect(c, x + 1, 53, 18, 44, flag.base)
			rect(c, x + 1, 53, 2, 44, flag.light)
			rect(c, x + 17, 53, 2, 44, flag.dark)
			for i = 0, 8 do
				rect(c, x + 1 + i, 97, 18 - i * 2, 1 + i // 2, flag.base)
			end
			Pen.stamp(c, x + 4, 66, SWORDS, { w = WHITE, a = flag.deep, g = GOLD.base, n = GOLD.dark, y = GOLD.base })
		end
		for _, x in { 12, 94, 166 } do
			rect(c, x, 4, 2, 30, WOOD.dark)
			for i = 0, 15 do
				rect(c, x + 2 + i, 5 + i // 3 + (i // 5) % 2, 1, 11 - i // 2, if i % 5 == 4 then RED.dark else RED.base)
			end
		end
		Pen.outline(c)
	end,
}

LIST.auction = {
	width = 160,
	height = 116,
	paint = function(c: Paint.Canvas)
		local h = c.height
		local cloth, back = shades(22, 140, 150), shades(58, 34, 86)
		rect(c, 14, 30, 132, h - 40, back.base)
		for x = 14, 145, 8 do
			rect(c, x, 30, 3, h - 40, back.deep)
		end
		-- Curtains drawn to the sides.
		for side = 0, 1 do
			for i = 0, 30 do
				local x = if side == 0 then 14 + i else 145 - i
				local long = math.floor(58 - i * i / 26)
				rect(
					c,
					x,
					28,
					1,
					long,
					if i % 6 == 0 then cloth.dark elseif i % 6 == 2 then cloth.light else cloth.base
				)
			end
			rect(c, if side == 0 then 14 else 128, 62, 18, 3, GOLD.base)
		end
		planks(c, 4, h - 18, 152, 18, WOOD, 16)
		block(c, 2, h - 22, 156, 5, shades(196, 122, 80))
		-- The desk, the hammer and what is on offer.
		block(c, 62, h - 48, 36, 27, shades(130, 70, 60))
		block(c, 58, h - 52, 44, 5, GOLD)
		block(c, 76, h - 62, 14, 7, WOOD)
		rect(c, 68, h - 58, 9, 2, WOOD.light)
		block(c, 116, h - 36, 20, 14, STONE)
		Pen.stamp(c, 119, h - 47, "...ww...\n..wccc..\n.wccccc.\nwccccccd\n.ccccdd.\n..cccd..\n...cd...", {
			w = WHITE,
			c = rgb(110, 214, 255),
			d = rgb(40, 110, 200),
		})
		block(c, 24, h - 33, 24, 11, WOOD)
		for i = 0, 6 do
			Pen.disc(c, 28 + i * 3, h - 35 - (i * 2) % 3, 2, if i % 2 == 0 then GOLD.light else GOLD.base)
		end
		for x = 8, 151 do
			local dip = math.floor(5 * math.abs(math.sin((x - 8) / 24 * math.pi)))
			rect(c, x, 24, 1, 9 + dip, if x % 24 < 3 then cloth.light else cloth.base)
			rect(c, x, 32 + dip, 1, 2, GOLD.base)
		end
		roof(c, 80, 26, 76, 18, shades(28, 92, 128))
		Pen.outline(c)
	end,
}

-- A cherry tree in full bloom.
LIST.tree = {
	width = 116,
	height = 122,
	paint = function(c: Paint.Canvas)
		local h = c.height
		local bark = shades(98, 52, 72)
		for y = 0, 62 do
			local bend = math.floor(math.sin(y / 20) * 5)
			local wide = 8 + math.max(0, y - 48) // 3
			rect(c, 56 + bend - wide // 2, h - 63 + y, wide, 1, bark.base)
			rect(c, 56 + bend - wide // 2, h - 63 + y, 2, 1, bark.light)
			rect(c, 56 + bend + wide // 2 - 2, h - 63 + y, 2, 1, bark.dark)
		end
		for i = 0, 24 do
			rect(c, 56 - i, h - 52 - i, 4, 3, bark.base)
			rect(c, 58 + i, h - 44 - i, 4, 3, bark.dark)
		end
		local pink = shades(246, 128, 172)
		local shine = rgb(255, 214, 226)
		local clouds = {
			{ 30, 58, 21 },
			{ 88, 60, 20 },
			{ 58, 62, 22 },
			{ 22, 40, 17 },
			{ 94, 38, 18 },
			{ 46, 34, 24 },
			{ 72, 28, 22 },
			{ 58, 18, 15 },
		}
		-- Round clumps, back to front, each lit from the upper left.
		for _, cloud in clouds do
			local radius = cloud[3]
			for y = -radius, radius do
				for x = -radius, radius do
					-- A leafy, uneven rim.
					local rim = radius - (x * x * 3 + y * 7) % 3
					local far = x * x + y * y
					if far <= rim * rim then
						-- How far this leaf is from the sunny spot, in uneven rings.
						local dx, dy = x + radius * 0.35, y + radius * 0.5
						local ring = math.sqrt(dx * dx + dy * dy) / radius + ((x * 5 + y * 3) % 7) * 0.025
						local color = pink.dark
						if ring < 0.42 then
							color = shine
						elseif ring < 0.8 then
							color = pink.light
						elseif ring < 1.32 then
							color = pink.base
						end
						set(c, cloud[1] + x, cloud[2] + y, color)
					end
				end
			end
			-- A few loose blossoms.
			for i = 1, 9 do
				local x, y = (i * 13) % radius - radius // 2, (i * 7) % radius - radius // 3
				rect(c, cloud[1] + x, cloud[2] + y, 2, 1, if i % 3 == 0 then shine else pink.light)
			end
		end
		Pen.outline(c)
	end,
}

LIST.lamp = {
	width = 26,
	height = 92,
	paint = function(c: Paint.Canvas)
		local h = c.height
		local iron = shades(74, 62, 118)
		pillar(c, 11, 26, 4, h - 30, iron)
		block(c, 7, h - 7, 12, 7, STONE)
		block(c, 9, 44, 8, 3, GOLD)
		local hot = rgb(255, 246, 190)
		rect(c, 6, 10, 14, 16, rgb(255, 196, 92))
		rect(c, 9, 12, 8, 12, hot)
		rect(c, 12, 10, 2, 16, iron.base)
		block(c, 5, 25, 16, 3, iron)
		roof(c, 13, 10, 10, 6, iron)
		Pen.outline(c)
	end,
}

LIST.bench = {
	width = 56,
	height = 24,
	paint = function(c: Paint.Canvas)
		block(c, 2, 2, 52, 4, WOOD)
		block(c, 2, 7, 52, 3, WOOD)
		block(c, 0, 12, 56, 4, shades(186, 116, 78))
		for _, x in { 6, 46 } do
			rect(c, x, 2, 4, 22, WOOD.dark)
		end
		Pen.outline(c)
	end,
}

local function flowers(c: Canvas, y: number)
	local tints = { rgb(255, 120, 160), rgb(255, 214, 90), rgb(180, 140, 255), rgb(255, 250, 240) }
	local green, leaf = rgb(58, 128, 96), rgb(110, 188, 112)
	for x = 3, c.width - 5 do
		local tall = 5 + (x * 7) % 5
		rect(c, x, y - tall, 1, tall, if x % 3 == 0 then leaf else green)
		if x % 5 == 1 then
			rect(c, x, y - tall - 2, 3, 3, tints[(x // 5) % 4 + 1])
			set(c, x + 1, y - tall - 1, GOLD.light)
		end
	end
end

LIST.planter = {
	width = 60,
	height = 30,
	paint = function(c: Paint.Canvas)
		flowers(c, 18)
		block(c, 1, 17, 58, 13, STONE)
		block(c, 0, 15, 60, 4, PALE)
		Pen.outline(c)
	end,
}

LIST.fountain = {
	width = 110,
	height = 66,
	paint = function(c: Paint.Canvas)
		local h = c.height
		local water, foam = rgb(86, 170, 236), rgb(214, 244, 255)
		pillar(c, 49, 18, 12, 32, STONE)
		block(c, 34, 24, 42, 5, PALE)
		rect(c, 36, 22, 38, 3, water)
		for _, x in { 36, 44, 64, 72 } do
			rect(c, x, 29, 2, 19, foam)
			rect(c, x + 2, 30, 1, 18, water)
		end
		block(c, 45, 12, 20, 5, PALE)
		for i = 0, 9 do
			rect(c, 54 - i // 3, 2 + i, 2 + i // 3 * 2, 1, if i % 2 == 0 then foam else water)
		end
		rect(c, 6, h - 20, 98, 6, water)
		for x = 8, 100, 9 do
			rect(c, x, h - 19 + (x % 2), 5, 1, foam)
		end
		bricks(c, 2, h - 15, 106, 13, STONE, 13, 18)
		block(c, 0, h - 17, 110, 4, PALE)
		rect(c, 4, h - 3, 102, 3, STONE.deep)
		Pen.outline(c)
	end,
}

local Landmarks = {}

Landmarks.list = table.freeze(LIST)

function Landmarks.picture(id: string): Paint.Picture
	local it = LIST[id]
	return Paint.picture("landmark:" .. id, it.width, it.height, it.paint)
end

return Landmarks
