--!strict
-- The Last Rampart in the late afternoon: a square at the bottom, red roofs up to the
-- foot of an enormous wall, and two giants looking over it. The shut gate is where the
-- road ends.

local Paint = require("../../../UI/Paint")
local Pen = require("./Pen")

local rgb, pack = Color3.fromRGB, Paint.pack

local W, H = 294, 168
local FOOT = 78 -- where the wall meets the town

local LAMP = rgb(255, 222, 140)
local LINE, EDGE = pack(rgb(92, 84, 112)), pack(rgb(222, 206, 184))

-- The top of the wall. It falls to the right, so that both giants look out between
-- the buttons that lie over the map.
local function top(x: number): number
	return math.min(34 + x // 5, 69)
end

local function sky(canvas: Paint.Canvas)
	Pen.sky(canvas, 0, 72, { rgb(72, 128, 190), rgb(124, 176, 206), rgb(220, 214, 184), rgb(255, 224, 168) })
	local cloud, glow = pack(rgb(236, 240, 236)), pack(rgb(255, 238, 206))
	Pen.cloud(canvas, 4, 12, 40, cloud)
	Pen.cloud(canvas, 84, 7, 48, cloud)
	Pen.cloud(canvas, 150, 27, 60, glow)
	Pen.cloud(canvas, 262, 25, 44, glow)
end

local function ball(canvas: Paint.Canvas, cx: number, cy: number, radius: number, color: number)
	for y = -radius, radius do
		local half = math.floor(math.sqrt(radius * radius - y * y) + 0.5)
		Paint.rect(canvas, cx - half, cy + y, half * 2 + 1, 1, color)
	end
end

type Face = { x: number, radius: number, skin: Color3, hair: Color3, bunches: boolean }

-- Eyes, nose and hair; the rest of the giant is behind the wall.
local function giant(canvas: Paint.Canvas, face: Face)
	local x, r = face.x, face.radius
	local y = top(x) - r // 2
	local skin, shade = pack(face.skin), pack(face.skin:Lerp(rgb(110, 50, 70), 0.35))
	local hair, dark = pack(face.hair), pack(face.hair:Lerp(rgb(40, 20, 40), 0.4))
	if face.bunches then
		ball(canvas, x - r - 2, y - 2, 4, dark)
		ball(canvas, x + r + 2, y - 2, 4, dark)
		ball(canvas, x - r - 2, y - 3, 3, hair)
		ball(canvas, x + r + 2, y - 3, 3, hair)
	end
	ball(canvas, x, y, r, dark)
	ball(canvas, x, y - 1, r - 1, hair)
	ball(canvas, x, y + 4, r - 2, shade)
	ball(canvas, x - 1, y + 4, r - 3, skin)
	for _, side in { -1, 1 } do
		local eye = x + side * (r // 3 + 1)
		Paint.rect(canvas, eye - 2, y + 1, 4, 5, pack(rgb(255, 250, 238)))
		Paint.rect(canvas, eye - 1, y + 3, 2, 3, pack(rgb(48, 34, 58)))
		Paint.rect(canvas, eye - 2, y - 2, 4, 1, dark)
	end
	ball(canvas, x, y + 7, 2, shade)
end

-- Eight fingers holding on, in front of the wall.
local function fingers(canvas: Paint.Canvas, face: Face)
	local skin, shade = pack(face.skin), pack(face.skin:Lerp(rgb(110, 50, 70), 0.35))
	for _, side in { -1, 1 } do
		for i = 0, 3 do
			local x = face.x + side * (face.radius + 4 + i * 5)
			local y = top(x) - 3
			local long = if i == 0 or i == 3 then 7 else 9
			Paint.rect(canvas, x - 2, y, 5, long, shade)
			Paint.rect(canvas, x - 1, y - 1, 3, long, skin)
		end
	end
end

local function wall(canvas: Paint.Canvas)
	local stone, dim, light = pack(rgb(158, 144, 154)), pack(rgb(136, 122, 140)), pack(rgb(176, 162, 164))
	for x = 0, W - 1 do
		local y = top(x)
		Paint.rect(canvas, x, y, 1, FOOT + 14 - y, stone)
		for row = y, FOOT + 14 do
			if Paint.dither(x, row, (row - y) / 60) then
				Paint.set(canvas, x, row, dim)
			end
		end
	end
	for row = 0, 7 do
		for x = 0, W - 1 do
			local y = top(x) + 7 + row * 7
			if y < FOOT + 12 then
				Paint.set(canvas, x, y, LINE)
				if (x + row % 2 * 9) % 18 == 0 then
					Paint.rect(canvas, x, y - 6, 1, 6, LINE)
				end
			end
		end
	end
	for i = 0, 15 do
		local x = i * 71 % W
		Paint.rect(canvas, x, top(x) + 10 + i * 13 % 28, 7, 2, light)
	end
	for x = 0, W - 1 do
		if x % 10 < 6 then
			Paint.rect(canvas, x, top(x) - 4, 1, 4, stone)
			Paint.set(canvas, x, top(x) - 5, EDGE)
		end
		Paint.rect(canvas, x, top(x), 1, 2, EDGE)
	end
end

-- Shut, barred and chained. The last stone of the road lies in front of it.
local function gate(canvas: Paint.Canvas)
	local x, foot = 98, FOOT + 4
	local arch, wood, plank = pack(rgb(112, 100, 124)), pack(rgb(122, 78, 62)), pack(rgb(84, 50, 52))
	Paint.rect(canvas, x - 27, 34, 54, foot - 34, arch)
	Paint.rect(canvas, x - 27, 34, 54, 1, EDGE)
	Paint.rect(canvas, x - 22, 44, 44, foot - 44, plank)
	Paint.rect(canvas, x - 20, 46, 40, foot - 46, wood)
	for i = 1, 4 do
		Paint.rect(canvas, x - 20 + i * 8, 46, 1, foot - 46, plank)
	end
	for _, y in { 60, 70 } do
		Paint.rect(canvas, x - 24, y, 48, 4, pack(rgb(196, 148, 92)))
		Paint.rect(canvas, x - 24, y + 4, 48, 1, plank)
	end
end

local function towers(canvas: Paint.Canvas)
	for _, x in { 2, 262 } do
		local y = top(x) - 10
		Paint.rect(canvas, x, y, 22, FOOT + 10 - y, pack(rgb(172, 156, 160)))
		Paint.rect(canvas, x + 16, y, 6, FOOT + 10 - y, pack(rgb(136, 122, 140)))
		for i = 0, 2 do
			Paint.rect(canvas, x - 2 + i * 9, y - 5, 6, 5, pack(rgb(172, 156, 160)))
			Paint.rect(canvas, x - 2 + i * 9, y - 6, 6, 1, EDGE)
		end
		Paint.rect(canvas, x - 2, y, 26, 2, EDGE)
		Paint.rect(canvas, x + 7, y + 10, 4, 8, pack(LAMP))
		-- A plain red flag.
		Paint.rect(canvas, x + 10, y - 17, 1, 13, pack(rgb(92, 60, 60)))
		Paint.rect(canvas, x + 11, y - 17, 11, 6, pack(rgb(214, 74, 64)))
		Paint.rect(canvas, x + 11, y - 17, 11, 1, pack(rgb(246, 124, 92)))
	end
end

local RED = { rgb(206, 80, 66), rgb(224, 104, 66), rgb(176, 62, 74) }

local function town(canvas: Paint.Canvas, foot: number, houses: { { number } })
	for i, spot in houses do
		local look = {
			wall = if i % 2 == 0 then rgb(236, 210, 164) else rgb(220, 188, 150),
			roof = RED[i % 3 + 1],
			window = LAMP,
		}
		local x, wide = spot[1], spot[2]
		Pen.house(canvas, x, foot, wide, 13, look, false)
		-- Pen's roofs are flat; these are steep.
		local roof, light = pack(look.roof), pack(look.roof:Lerp(rgb(255, 255, 255), 0.3))
		for row = 0, wide // 2 do
			Paint.rect(
				canvas,
				x - 3 + row,
				foot - 13 - row,
				wide + 6 - row * 2,
				1,
				if row % 4 == 3 then light else roof
			)
		end
		if i % 2 == 1 then
			Paint.rect(canvas, x + wide - 7, foot - 13 - wide // 2, 4, 9, pack(rgb(132, 84, 78)))
			local steam = pack(rgb(244, 240, 232))
			ball(canvas, x + wide - 4, foot - 17 - wide // 2, 2, steam)
			ball(canvas, x + wide - 1, foot - 22 - wide // 2, 3, steam)
		end
	end
end

local function cobbles(canvas: Paint.Canvas)
	local ground, light, seam = pack(rgb(186, 160, 144)), pack(rgb(232, 206, 172)), pack(rgb(160, 134, 130))
	Pen.land(canvas, H, ground, light, function(x)
		return 119 + Pen.wave(x, 3) * 0.2
	end)
	for row = 0, 5 do
		local y = 125 + row * 7
		for x = 0, W - 1 do
			if (x + row * 11) % 23 > 3 then
				Paint.set(canvas, x, y, seam)
			end
			if (x + row % 2 * 8) % 16 == 0 then
				Paint.rect(canvas, x, y + 2, 1, 4, seam)
			end
		end
	end
	-- Somebody stepped here. By accident.
	local dent = pack(rgb(164, 138, 134))
	for y = 0, 8 do
		local half = math.floor(math.sqrt(math.max(0, 16 - (y - 4) ^ 2)) * 3.4)
		Paint.rect(canvas, 238 - half, 148 + y, half * 2, 1, dent)
	end
	for i = 0, 3 do
		ball(canvas, 256 + i % 3, 147 + i * 4, 1, dent)
	end
end

return function(canvas: Paint.Canvas)
	sky(canvas)
	local big: Face = { x = 58, radius = 13, skin = rgb(244, 196, 156), hair = rgb(134, 92, 60), bunches = false }
	local small: Face = { x = 180, radius = 11, skin = rgb(250, 200, 178), hair = rgb(226, 112, 62), bunches = true }
	giant(canvas, big)
	giant(canvas, small)
	wall(canvas)
	towers(canvas)
	gate(canvas)
	fingers(canvas, big)
	fingers(canvas, small)
	-- The street along the wall, where the road turns.
	town(canvas, 81, { { 130, 14 }, { 214, 16 }, { 268, 20 } })
	local street, kerb = pack(rgb(200, 174, 150)), pack(rgb(240, 216, 180))
	Pen.land(canvas, 122, street, kerb, function(x)
		return 80 + Pen.wave(x, 1) * 0.2
	end)
	for i = 0, 40 do
		Paint.rect(canvas, i * 37 % W, 84 + i * 11 % 16, 5, 1, pack(rgb(174, 148, 138)))
	end
	town(canvas, 121, { { 52, 18 }, { 108, 18 }, { 166, 20 }, { 218, 18 } })
	cobbles(canvas)
end
