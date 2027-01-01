--!strict
-- Painted scenes behind the menus, 1280×720 canvas pixels, so wide phones and
-- square tablets never see an edge; ultrawide screens see it mirrored at both sides. "PLAZA" is the town with a floor to stand
-- on, "DUSK" only its sky (the hub puts its own town in front), both in the colours of
-- Scenes/Plaza/Moods; the others share one night sky over the same town, each with
-- a little of its own colour, dark enough to read on.

local Moods = require("./Scenes/Plaza/Moods")
local Motion = require("./Motion")
local Paint = require("./Paint")
local Theme = require("./Theme")

local Backdrop = {}

local W, H = 640, 360 -- art pixels
local rgb = Color3.fromRGB
local pack = Paint.pack
local MOOD = Moods.now

-- Canvas height to art row.
local function rowOf(y: number): number
	return 45 + y // 2
end

-- Colours from top to bottom, blended with dither so bands look hand made.
local function bands(canvas: Paint.Canvas, top: number, bottom: number, colors: { Color3 })
	local steps = {}
	local perColor = 3
	for i = 0, (#colors - 1) * perColor do
		local at = i / perColor
		local index = math.min(math.floor(at) + 1, #colors - 1)
		steps[i] = pack(colors[index]:Lerp(colors[index + 1], at - (index - 1)))
	end
	local last = (#colors - 1) * perColor
	for y = top, bottom - 1 do
		local level = (y - top) / (bottom - top) * last
		local index = math.floor(level)
		local rest = level - index
		-- Only the end of each band is dithered: clean stripes, soft seams.
		local mix = math.max(0, (rest - 0.6) / 0.4)
		Paint.blend(canvas, y, steps[math.min(index, last)], steps[math.min(index + 1, last)], mix)
	end
end

-- Fills each column from height(x) down to `bottom`. Steps of 2 keep it chunky.
local function ridge(canvas: Paint.Canvas, bottom: number, color: number, height: (number) -> number)
	for x = 0, W - 1, 2 do
		local top = bottom - math.floor(height(x) / 2) * 2
		Paint.rect(canvas, x, top, 2, bottom - top, color)
	end
end

-- A curved temple roof with a body under it.
local function tower(
	canvas: Paint.Canvas,
	x: number,
	base: number,
	width: number,
	floors: number,
	color: number,
	lamp: number?
)
	local y = base
	local w = width
	for floor = 1, floors do
		local tall = 16
		Paint.rect(canvas, x - w // 2 + 6, y - tall, w - 12, tall, color)
		if lamp then
			for i = -1, 1 do
				Paint.rect(canvas, x + i * (w // 4) - 2, y - 11, 4, 6, lamp)
			end
		end
		y -= tall
		for i = 0, 8 do
			-- Eaves sweep up at the tips.
			local half = w // 2 + 8 - i * 2
			Paint.rect(canvas, x - half, y - i, half * 2, 1, color)
		end
		for side = -1, 1, 2 do
			Paint.rect(canvas, x + side * (w // 2 + 8) - 2, y - 3, 4, 3, color)
		end
		y -= 8
		w -= 12
		if floor == floors then
			Paint.rect(canvas, x - 1, y - 14, 2, 14, color)
			Paint.rect(canvas, x - 3, y - 9, 6, 2, color)
		end
	end
end

local function gate(canvas: Paint.Canvas, x: number, base: number, size: number, color: number)
	Paint.rect(canvas, x - size, base - size * 2, 7, size * 2, color)
	Paint.rect(canvas, x + size - 7, base - size * 2, 7, size * 2, color)
	Paint.rect(canvas, x - size - 6, base - size * 2 + 14, size * 2 + 12, 5, color)
	for i = 0, 7 do
		local half = size + 18 - i // 2
		Paint.rect(canvas, x - half, base - size * 2 - i, half * 2, 1, color)
	end
	for side = -1, 1, 2 do
		Paint.rect(canvas, x + side * (size + 17) - 3, base - size * 2 - 11, 6, 5, color)
	end
end

local function cloud(canvas: Paint.Canvas, x: number, y: number, w: number, color: number, shade: number)
	for i, part in { { 0.1, 0.5 }, { 0.02, 0.8 }, { 0, 1 }, { 0.08, 0.9 } } do
		local from = x + math.floor(w * part[1])
		Paint.rect(canvas, from, y + (i - 1) * 4, math.floor(w * part[2]), 4, if i >= 4 then shade else color)
	end
end

local FLOOR = rowOf(368)

local function dusk(canvas: Paint.Canvas)
	bands(canvas, 0, FLOOR, MOOD.sky)
	if MOOD.stars then
		local star = pack(rgb(190, 214, 220))
		for i = 0, 60 do
			Paint.set(canvas, (i * 137 + 31) % W, (i * 53 + 11) % 130, star)
		end
	end
	-- The sun, or the moon, behind the showcase unit.
	local sun = MOOD.sun
	local cx, cy, radius = 245, sun.y, sun.radius
	local hot, warm, halo = pack(sun.hot), pack(sun.warm), pack(sun.halo)
	for y = cy - radius - 20, cy + radius + 20 do
		for x = cx - radius - 20, cx + radius + 20 do
			local d = math.sqrt((x - cx) ^ 2 + (y - cy) ^ 2)
			if d < radius then
				Paint.set(canvas, x, y, if d < radius - 6 then hot else warm)
			elseif d < radius + 20 and Paint.halftone(x, y, (radius + 20 - d) / 20 * 0.8, 6) then
				Paint.set(canvas, x, y, halo)
			end
		end
	end
	local light, shade = pack(MOOD.cloud), pack(MOOD.cloudShade)
	for _, it in { { 430, 96, 130 }, { 520, 118, 84 }, { 60, 110, 110 }, { 150, 74, 60 }, { 372, 66, 74 } } do
		cloud(canvas, it[1], it[2], it[3], light, shade)
	end
end

local function plaza(canvas: Paint.Canvas)
	dusk(canvas)
	local floor = FLOOR
	local far, mid, near = pack(MOOD.tones.far), pack(MOOD.tones.tower), pack(MOOD.tones.body)
	ridge(canvas, floor, far, function(x)
		return 34 + 22 * math.sin(x / 47) + 12 * math.sin(x / 19 + 1) + 16 * math.sin(x / 120 + 2)
	end)
	ridge(canvas, floor, mid, function(x)
		return 16 + 10 * math.sin(x / 33 + 4) + 7 * math.sin(x / 13)
	end)
	local lamp = pack(rgb(255, 206, 110))
	tower(canvas, 96, floor, 84, 3, mid, lamp)
	tower(canvas, 480, floor, 72, 4, mid, lamp)
	tower(canvas, 590, floor, 96, 2, near, lamp)
	tower(canvas, 26, floor, 90, 2, near, lamp)
	gate(canvas, 400, floor, 34, pack(rgb(150, 34, 66)))

	-- Stone floor: lit edge, then rows of slabs that widen towards the viewer.
	Paint.rect(canvas, 0, floor, W, H - floor, pack(MOOD.tones.slab))
	Paint.rect(canvas, 0, floor, W, 3, pack(MOOD.tones.kerb))
	Paint.rect(canvas, 0, floor + 3, W, 3, pack(MOOD.tones.kerbD))
	local joint, lit = pack(MOOD.tones.joint), pack(MOOD.tones.slabL)
	local y, step = floor + 6, 10
	local index = 0
	while y < H do
		Paint.rect(canvas, 0, y, W, 1, joint)
		Paint.rect(canvas, 0, y + 1, W, 1, lit)
		local spread = 0.55 + (y - floor) / 90
		for i = -14, 14 do
			local x = math.floor(W / 2 + (i + (index % 2) * 0.5) * 52 * spread)
			for down = 0, step - 1 do
				Paint.set(canvas, x + math.floor(i * down * 0.09), y + down, joint)
			end
		end
		y += step
		step += 6
		index += 1
	end
	-- Darker towards the bottom corners, in dots.
	local dark = pack(MOOD.tones.dots)
	for row = floor + 30, H - 1 do
		-- Paint.halftone with cells of 6, written out.
		local shift = row // 6 % 2 * 3
		local down = (row % 6 - 3 + 0.5) ^ 2
		local low = (row - floor) / 260 - 0.3
		for x = 0, W - 1 do
			local side = (x + shift) % 6 - 3 + 0.5
			local reach = (math.abs(x - W / 2) / (W / 2) * 0.9 + low) * 4.44
			if side * side + down < reach * reach then
				buffer.writeu32(canvas.data, (row * W + x) * 4, dark)
			end
		end
	end
end

-- A breath of each screen's own colour, low in the sky.
local TINTS: { [string]: Color3 } = {
	DOJO = rgb(96, 150, 200), -- team, gear
	ALTAR = rgb(110, 200, 240), -- summon
	MARKET = rgb(232, 150, 90), -- shop
	STUDY = rgb(60, 170, 170), -- quests, check-in, inbox
	ROAD = rgb(74, 138, 232), -- story, waves
	FESTIVAL = rgb(230, 110, 90), -- event
	CROWN = rgb(240, 176, 52), -- season
	QUIET = rgb(80, 120, 160), -- settings
}
local NIGHT = { rgb(11, 26, 54), rgb(20, 48, 90), rgb(36, 80, 127) } -- top to bottom
local FLAKE = rgb(225, 240, 250)

-- The town by night, far off and dark enough to read on.
local function night(canvas: Paint.Canvas, tint: Color3)
	local top, mid, low = NIGHT[1], NIGHT[2], NIGHT[3]
	bands(canvas, 0, H, { top, mid, low:Lerp(tint, 0.15) })
	local star = pack(low:Lerp(Color3.new(1, 1, 1), 0.45))
	for i = 0, 50 do
		Paint.set(canvas, (i * 137 + 31) % W, (i * 53 + 11) % 190, star)
	end
	local light, shade = pack(mid:Lerp(low, 0.7)), pack(mid:Lerp(low, 0.35))
	for _, it in { { 420, 96, 150 }, { 60, 130, 120 }, { 250, 60, 90 }, { 540, 170, 90 } } do
		cloud(canvas, it[1], it[2], it[3], light, shade)
	end
	ridge(canvas, H, pack(mid:Lerp(top, 0.3)), function(x)
		return 92 + 24 * math.sin(x / 52) + 12 * math.sin(x / 21 + 1)
	end)
	local dark, lamp = pack(top:Lerp(Theme.INK, 0.45)), pack(rgb(214, 150, 78))
	ridge(canvas, H, dark, function(x)
		return 34 + 12 * math.sin(x / 41 + 2) + 6 * math.sin(x / 15)
	end)
	tower(canvas, 90, H - 22, 90, 3, dark, lamp)
	tower(canvas, 220, H - 30, 60, 2, dark, lamp)
	tower(canvas, 560, H - 18, 100, 3, dark, lamp)
	gate(canvas, 452, H - 24, 26, dark)
	if not MOOD.snow then
		return
	end
	-- Snow on everything dark that has sky above it. From the bottom up, so it never lands on itself.
	local snow = pack(low:Lerp(Color3.new(1, 1, 1), 0.5))
	local data = canvas.data
	for y = H - 1, H - 150, -1 do
		for x = 0, W - 1 do
			if buffer.readu32(data, (y * W + x) * 4) == dark then
				local above = buffer.readu32(data, ((y - 1) * W + x) * 4)
				if above ~= dark and above ~= lamp then
					Paint.rect(canvas, x, y - 1, 1, 2, snow)
				end
			end
		end
	end
end

-- Fills `parent` (the canvas, or anything centred on it) with a scene.
function Backdrop.new(parent: Instance, name: string): Frame
	local tint = TINTS[name]
	assert(tint or name == "PLAZA" or name == "DUSK", `no backdrop called {name}`)
	local root = Instance.new("Frame")
	root.Name = "Backdrop"
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.BorderSizePixel = 0
	root.Position = UDim2.fromScale(0.5, 0.5)
	root.Size = UDim2.fromOffset(W * 2, H * 2)
	root.ZIndex = 0
	-- Colours alone, in case the picture can't be made.
	root.BackgroundColor3 = Color3.new(1, 1, 1)
	local fade = Instance.new("UIGradient")
	fade.Rotation = 90
	fade.Color = if tint
		then ColorSequence.new(NIGHT[1], NIGHT[3])
		else ColorSequence.new(MOOD.sky[1], MOOD.sky[#MOOD.sky])
	fade.Parent = root

	local picture = Paint.picture("backdrop:" .. name, W, H, function(canvas)
		if tint then
			night(canvas, tint)
		elseif name == "DUSK" then
			dusk(canvas)
		else
			plaza(canvas)
		end
	end)
	local image = Instance.new("ImageLabel")
	image.Name = "Scene"
	image.BackgroundTransparency = 1
	image.BorderSizePixel = 0
	image.ResampleMode = Enum.ResamplerMode.Pixelated
	image.Size = UDim2.fromScale(1, 1)
	if picture.content then
		image.ImageContent = picture.content
	end
	image.Parent = root
	if picture.content then
		for side = -1, 1, 2 do
			local mirror = image:Clone()
			mirror.Name = "Mirror"
			mirror.ImageRectOffset = Vector2.new(W, 0)
			mirror.ImageRectSize = Vector2.new(-W, H)
			mirror.Position = UDim2.fromScale(side, 0)
			mirror.Parent = root
		end
	end

	-- Snow falls across every scene, or sparks drift up when there is none.
	local sparks = {}
	local color = if MOOD.snow then FLAKE else tint or rgb(255, 220, 150)
	for i = 1, 14 do
		local spark = Instance.new("Frame")
		spark.Name = "Spark" .. i
		spark.BorderSizePixel = 0
		spark.BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), 0.3)
		spark.Size = UDim2.fromOffset(if i % 3 == 0 then 6 else 4, if i % 3 == 0 then 6 else 4)
		spark.Parent = root
		sparks[i] = spark
	end
	Motion.loop(root, function(t)
		for i, spark in sparks do
			local speed = 16 + i * 5 % 22
			local y = (t * speed + i * 97) % 720
			if not MOOD.snow then
				y = 720 - y
			end
			local x = (i * 211 + math.sin(t * 0.7 + i) * 18) % 1280
			spark.Position = UDim2.fromOffset(math.floor(x / 2) * 2, math.floor(y / 2) * 2)
			spark.BackgroundTransparency = 0.25 + 0.5 * math.abs(math.sin(t * 1.3 + i))
		end
	end)
	root.Parent = parent
	return root
end

return Backdrop
