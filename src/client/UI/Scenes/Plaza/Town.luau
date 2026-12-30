--!strict
-- What lies behind and under the plaza, in strips that repeat every 640 art
-- pixels: far mountains, the rooftops of the town, the houses along the street
-- and the paving. Things further away move slower (Screens/Home/View).

local Brush = require("../Brush")
local Moods = require("./Moods")
local Paint = require("../../Paint")
local Pen = require("./Pen")

export type Strip = {
	key: string,
	height: number,
	paint: (canvas: Paint.Canvas) -> (),
}

local Town = {}

local MOOD = Moods.now
local W = 640
Town.WIDTH = W

-- Waves that fit the strip a whole number of times, so its ends meet.
local function wave(x: number, times: number, shift: number): number
	return math.sin(x / W * math.pi * 2 * times + shift)
end

-- Paints something that may cross the right end again on the left.
local function wrapped(x: number, wide: number, draw: (number) -> ())
	draw(x)
	if x + wide > W then
		draw(x - W)
	elseif x - wide < 0 then
		draw(x + W)
	end
end

local function ridge(canvas: Paint.Canvas, color: number, light: number, height: (number) -> number)
	local h = canvas.height
	for x = 0, W - 1, 2 do
		local tall = math.floor(height(x) / 2) * 2
		Paint.rect(canvas, x, h - tall, 2, tall, color)
		-- Sunlight on the slopes that face it.
		if height(x + 2) > height(x) then
			Paint.rect(canvas, x, h - tall, 2, 3, light)
		end
	end
end

local FAR: Strip = {
	key = "far",
	height = 96,
	paint = function(canvas)
		ridge(canvas, Pen.tone("far"), Pen.tone("farL"), function(x)
			return 46 + 22 * wave(x, 2, 0) + 14 * wave(x, 5, 1) + 8 * wave(x, 11, 2)
		end)
		ridge(canvas, Pen.tone("mid"), Pen.tone("midL"), function(x)
			return 26 + 14 * wave(x, 3, 4) + 8 * wave(x, 8, 0)
		end)
		local roof = Pen.tone("tower")
		for _, tower in { { 70, 44, 3 }, { 330, 52, 4 }, { 520, 40, 2 } } do
			wrapped(tower[1], 60, function(x)
				Brush.tower(canvas, x, canvas.height - 8, tower[2], tower[3], roof, Pen.rgb(255, 170, 110))
			end)
		end
	end,
}

local ROOFTOPS: Strip = {
	key = "rooftops",
	height = 170,
	paint = function(canvas)
		local h = canvas.height
		local body, back = Pen.tone("body"), Pen.tone("back")
		local rim = Pen.tone("rim")
		local lamp = Pen.rgb(255, 200, 112)
		ridge(canvas, back, back, function(x)
			return 40 + 10 * wave(x, 4, 2) + 6 * wave(x, 9, 0)
		end)
		for i, tower in
			{
				{ 24, 92, 3 },
				{ 118, 70, 2 },
				{ 214, 108, 4 },
				{ 318, 74, 2 },
				{ 404, 96, 3 },
				{ 500, 78, 5 },
				{ 590, 84, 2 },
			}
		do
			wrapped(tower[1], 70, function(x)
				Brush.tower(canvas, x, h - (i % 3) * 5, tower[2], tower[3], body, lamp, rim)
			end)
		end
		if MOOD.snow then
			Pen.snow(canvas, 4)
		end
		-- Lanterns on cords between the roofs.
		for _, cord in { { 24, 118, 74 }, { 318, 404, 84 }, { 500, 590, 70 } } do
			Brush.cord(canvas, { cord[1], h - cord[3] }, { cord[2], h - cord[3] - 4 }, 14, body, 6, function(x, y, i)
				Paint.rect(canvas, x - 1, y, 4, 5, if i % 2 == 0 then lamp else Pen.rgb(255, 110, 120))
			end)
		end
	end,
}

-- One house of the street: dark wood, warm windows, a tiled roof.
local function house(canvas: Paint.Canvas, x: number, wide: number, tall: number, kind: number)
	local h = canvas.height
	local wall = if kind % 2 == 0 then Pen.toneShades("wallA") else Pen.toneShades("wallB")
	local roof = if kind % 3 == 0
		then Pen.toneShades("roofA")
		elseif kind % 3 == 1 then Pen.toneShades("roofB")
		else Pen.toneShades("roofC")
	local beam = Pen.toneShades("beam")
	local top = h - tall
	Paint.rect(canvas, x, top, wide, tall, wall.base)
	for at = 0, wide - 1, 16 do
		Paint.rect(canvas, x + at, top, 2, tall, beam.base)
	end
	Paint.rect(canvas, x + wide - 2, top, 2, tall, beam.base)
	Paint.rect(canvas, x, h - 4, wide, 4, beam.dark)
	local glow, warm = Pen.rgb(255, 206, 116), Pen.rgb(246, 150, 88)
	-- Paper windows, some of them dark.
	for at = 5, wide - 14, 16 do
		local lit = (at // 16 + kind) % 3 ~= 1
		local pane, bar = if lit then glow else beam.base, if lit then warm else beam.dark
		Paint.rect(canvas, x + at, h - 30, 9, 14, pane)
		Paint.rect(canvas, x + at + 4, h - 30, 1, 14, bar)
		Paint.rect(canvas, x + at, h - 24, 9, 1, bar)
		if tall > 50 then
			Paint.rect(canvas, x + at + 1, top + 7, 7, 7, if lit then warm else beam.dark)
		end
	end
	if tall > 50 then
		Pen.roof(canvas, x + wide // 2, h - 36, wide // 2 + 4, 8, roof)
	end
	Pen.roof(canvas, x + wide // 2, top + 2, wide // 2 + 6, 16, roof)
	-- A cloth over the door.
	if kind % 2 == 1 then
		local cloth = if kind % 4 == 1 then Pen.toneShades("cloth") else Pen.shades(48, 128, 150)
		local door = x + wide // 2 - 10
		Paint.rect(canvas, door, h - 32, 20, 32, beam.deep)
		for i = 0, 3 do
			Paint.rect(canvas, door + i * 5, h - 32, 4, 11, cloth.base)
			Paint.rect(canvas, door + i * 5, h - 32, 1, 11, cloth.light)
		end
	end
end

-- Where each house of the street starts, how wide and how tall it is.
local HOUSES = { { 12, 98, 70 }, { 150, 82, 48 }, { 266, 114, 76 }, { 420, 82, 50 }, { 530, 98, 66 } }

local STREET: Strip = {
	key = "street",
	height = 104,
	paint = function(canvas)
		-- A garden wall joins the houses.
		local wall, h = Pen.toneShades("fence"), canvas.height
		Paint.rect(canvas, 0, h - 22, W, 22, wall.base)
		Paint.rect(canvas, 0, h - 5, W, 5, wall.deep)
		for x = 0, W - 1, 4 do
			Paint.rect(canvas, x, h - 26, 3, 4, wall.deep)
			Paint.rect(canvas, x, h - 27, 3, 1, wall.light)
		end
		local bush, leaf = Pen.tone("bush"), Pen.tone("leaf")
		for x = 0, W - 1, 2 do
			local tall = math.floor(8 + 5 * wave(x, 9, 1) + 3 * wave(x, 23, 0))
			Paint.rect(canvas, x, h - 27 - tall, 2, tall, bush)
			if x % 6 < 4 then
				Paint.rect(canvas, x, h - 27 - tall, 2, 2, leaf)
			end
		end
		for i, it in HOUSES do
			house(canvas, it[1], it[2], it[3], i)
		end
		if MOOD.snow then
			Pen.snow(canvas, 5)
		end
		if MOOD.christmas then
			-- Coloured lights along the eaves of every house.
			local tints = { Pen.rgb(255, 84, 72), Pen.rgb(255, 220, 96), Pen.rgb(96, 210, 130), Pen.rgb(104, 196, 255) }
			for _, it in HOUSES do
				for i = 0, it[2] // 7 do
					Paint.rect(canvas, it[1] + i * 7, h - it[3] + 4 + i % 2, 3, 3, tints[i % 4 + 1])
				end
			end
		end
	end,
}

local GROUND: Strip = {
	key = "ground",
	height = 134,
	paint = function(canvas)
		local h = canvas.height
		local slab, lit = Pen.tone("slab"), Pen.tone("slabL")
		local joint, warm = Pen.tone("joint"), Pen.tone("slabW")
		Paint.rect(canvas, 0, 0, W, h, slab)
		-- The kerb catches the light.
		Paint.rect(canvas, 0, 0, W, 2, Pen.tone("kerb"))
		Paint.rect(canvas, 0, 2, W, 4, Pen.tone("kerbD"))
		Paint.rect(canvas, 0, 6, W, 2, joint)
		local y, row = 8, 0
		for _, tall in { 8, 10, 13, 17, 22, 28, 34 } do
			-- Whole slabs per strip, wider in front.
			local long = ({ 32, 40, 40, 64, 64, 80, 80 })[row + 1]
			for i = 0, W // long - 1 do
				local x = i * long + (row % 2) * long // 2
				local tone = (i * 7 + row * 5) % 9
				for dx = 0, long - 1 do
					local at = (x + dx) % W
					if tone == 0 then
						Paint.rect(canvas, at, y, 1, tall, lit)
					elseif tone == 4 and Paint.dither(at, dx, 0.4) then
						Paint.rect(canvas, at, y, 1, tall, joint)
					end
				end
				Paint.rect(canvas, x % W, y, 1, tall, joint)
				Paint.rect(canvas, (x + 1) % W, y + 1, 1, tall - 1, lit)
			end
			Paint.rect(canvas, 0, y, W, 1, joint)
			Paint.rect(canvas, 0, y + 1, W, 1, if row < 3 then warm else lit)
			y += tall
			row += 1
		end
		-- Darker towards the viewer, in dots.
		local dark = Pen.tone("dots")
		for at = 48, h - 1 do
			for x = 0, W - 1 do
				if Paint.halftone(x, at, (at - 48) / (h - 48) * 0.85, 8) then
					Paint.set(canvas, x, at, dark)
				end
			end
		end
	end,
}

Town.FAR, Town.ROOFTOPS, Town.STREET, Town.GROUND = FAR, ROOFTOPS, STREET, GROUND

function Town.picture(strip: Strip): Paint.Picture
	return Paint.picture("town:" .. strip.key, W, strip.height, strip.paint)
end

return Town
