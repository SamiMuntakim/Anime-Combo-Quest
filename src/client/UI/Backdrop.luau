--!strict
-- Painted scenes behind the menus, 1280×720 canvas pixels, so wide phones and
-- square tablets never see an edge; ultrawide screens see it mirrored at both sides. "PLAZA" is the town at dusk with a floor to
-- stand on, "DUSK" only its sky (the hub puts its own town in front); the others
-- share one bold look (slashed colour, manga dots, speed lines, a skyline) in the
-- colours of their screen, dark enough to read on.

local Motion = require("./Motion")
local Paint = require("./Paint")
local Theme = require("./Theme")

local Backdrop = {}

local W, H = 640, 360 -- art pixels
local rgb = Color3.fromRGB
local pack = Paint.pack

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
	local floor = FLOOR
	bands(canvas, 0, floor, {
		rgb(26, 16, 66),
		rgb(56, 28, 112),
		rgb(124, 40, 136),
		rgb(222, 74, 118),
		rgb(255, 146, 82),
		rgb(255, 214, 122),
	})
	-- Stars in the dark part.
	local star = pack(rgb(214, 200, 255))
	for i = 0, 60 do
		local x, y = (i * 137 + 31) % W, (i * 53 + 11) % 96
		Paint.set(canvas, x, y, star)
		if i % 9 == 0 then
			for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
				Paint.set(canvas, x + d[1], y + d[2], star)
			end
		end
	end
	-- The sun behind the showcase unit, cut into stripes near the horizon.
	local cx, cy, radius = 245, 158, 84
	local hot, warm, halo = pack(rgb(255, 250, 206)), pack(rgb(255, 224, 120)), pack(rgb(255, 176, 104))
	for y = cy - radius - 26, floor - 1 do
		for x = cx - radius - 26, cx + radius + 26 do
			local dx, dy = x - cx, y - cy
			local d = math.sqrt(dx * dx + dy * dy)
			if d < radius then
				local low = dy - 14
				if low < 0 or low % 12 >= low // 12 * 2 + 1 then
					Paint.set(canvas, x, y, if (x + y) - (cx + cy) < -30 then hot else warm)
				end
			elseif d < radius + 26 and Paint.halftone(x, y, (radius + 26 - d) / 26 * 0.9, 6) then
				Paint.set(canvas, x, y, halo)
			end
		end
	end
	local pink, rose = pack(rgb(255, 190, 170)), pack(rgb(232, 120, 140))
	cloud(canvas, 430, 96, 130, pink, rose)
	cloud(canvas, 520, 118, 84, pink, rose)
	cloud(canvas, 60, 110, 110, pink, rose)
	cloud(canvas, 176, 74, 60, pack(rgb(214, 110, 170)), pack(rgb(168, 72, 158)))
	cloud(canvas, 372, 60, 74, pack(rgb(190, 90, 170)), pack(rgb(146, 60, 154)))
end

local function plaza(canvas: Paint.Canvas)
	dusk(canvas)
	local floor = FLOOR
	local far, mid, near = pack(rgb(176, 66, 124)), pack(rgb(98, 40, 112)), pack(rgb(48, 24, 78))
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
	Paint.rect(canvas, 0, floor, W, H - floor, pack(rgb(84, 56, 104)))
	Paint.rect(canvas, 0, floor, W, 3, pack(rgb(255, 176, 130)))
	Paint.rect(canvas, 0, floor + 3, W, 3, pack(rgb(150, 84, 122)))
	local joint, lit = pack(rgb(58, 38, 82)), pack(rgb(108, 74, 124))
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
	local dark = pack(rgb(40, 24, 62))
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

export type Look = { deep: Color3, base: Color3, glow: Color3 }
local LOOKS: { [string]: Look } = {
	DOJO = { deep = rgb(20, 16, 40), base = rgb(44, 34, 84), glow = rgb(96, 72, 170) }, -- team, gear
	ALTAR = { deep = rgb(28, 10, 48), base = rgb(78, 22, 104), glow = rgb(190, 62, 170) }, -- summon
	MARKET = { deep = rgb(34, 14, 34), base = rgb(104, 34, 50), glow = rgb(232, 118, 48) }, -- shop
	STUDY = { deep = rgb(10, 24, 44), base = rgb(18, 62, 88), glow = rgb(44, 152, 160) }, -- quests, check-in, inbox
	ROAD = { deep = rgb(12, 20, 54), base = rgb(28, 58, 136), glow = rgb(74, 138, 232) }, -- story, waves
	FESTIVAL = { deep = rgb(44, 8, 36), base = rgb(138, 24, 70), glow = rgb(255, 120, 90) }, -- event
	CROWN = { deep = rgb(30, 18, 30), base = rgb(108, 62, 24), glow = rgb(240, 176, 52) }, -- season
	QUIET = { deep = rgb(16, 14, 30), base = rgb(34, 30, 60), glow = rgb(66, 58, 108) }, -- settings
}

local function slashed(canvas: Paint.Canvas, look: Look)
	local deep, base, glow = look.deep, look.base, look.glow
	bands(canvas, 0, H, { deep, deep:Lerp(base, 0.55), base:Lerp(deep, 0.25) })
	local band, bright, thin = pack(base), pack(base:Lerp(glow, 0.45)), pack(base:Lerp(glow, 0.75))
	-- One wide slash with dotted edges, a bright one inside it and a few speed
	-- lines, all leaning the way every plate in the kit leans.
	local data = canvas.data
	for y = 0, H - 1 do
		local lean = (H - y) // 2
		local from, to = 250 + lean, 470 + lean
		-- Paint.halftone with cells of 8, written out: this runs for 160,000 pixels.
		local shift = y // 8 % 2 * 4
		local down = (y % 8 - 4 + 0.5) ^ 2
		local function dots(first: number, last: number, color: number, start: number, step: number)
			for x = math.max(first, 0), math.min(last, W) - 1 do
				local side = (x + shift) % 8 - 4 + 0.5
				local reach = (start + (x - first) * step) * 5.92
				if side * side + down < reach * reach then
					buffer.writeu32(data, (y * W + x) * 4, color)
				end
			end
		end
		dots(from - 120, from, band, 0, 0.95 / 120)
		Paint.rect(canvas, from, y, to - from, 1, band)
		dots(from, to, bright, -0.1, 0.75 / 220)
		Paint.rect(canvas, from + 150, y, 36, 1, bright)
		Paint.rect(canvas, from + 192, y, 4, 1, thin)
		dots(to, to + 110, band, 1, -1 / 110)
	end
	for _, line in { { 60, 210, 90 }, { 92, 60, 130 }, { 552, 250, 90 }, { 590, 120, 150 }, { 20, 330, 60 } } do
		for i = 0, line[3] do
			Paint.rect(canvas, line[1] + i // 2, line[2] - i, 2, 1, bright)
		end
	end
	-- A skyline along the bottom, so it is still the same town.
	local dark = pack(deep:Lerp(Theme.INK, 0.5))
	ridge(canvas, H, dark, function(x)
		return 34 + 12 * math.sin(x / 41 + 2) + 6 * math.sin(x / 15)
	end)
	tower(canvas, 90, H - 22, 90, 3, dark)
	tower(canvas, 220, H - 30, 60, 2, dark)
	tower(canvas, 560, H - 18, 100, 3, dark)
	gate(canvas, 452, H - 24, 26, dark)
end

-- Fills `parent` (the canvas, or anything centred on it) with a scene.
function Backdrop.new(parent: Instance, name: string): Frame
	local look = LOOKS[name]
	assert(look or name == "PLAZA" or name == "DUSK", `no backdrop called {name}`)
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
	fade.Color = if look
		then ColorSequence.new(look.deep, look.base)
		else ColorSequence.new(rgb(56, 28, 112), rgb(222, 74, 118))
	fade.Parent = root

	local picture = Paint.picture("backdrop:" .. name, W, H, function(canvas)
		if look then
			slashed(canvas, look)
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

	-- Sparks drift up across every scene.
	local sparks = {}
	local color = if look then look.glow else rgb(255, 220, 150)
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
			local y = 720 - (t * speed + i * 97) % 720
			local x = (i * 211 + math.sin(t * 0.7 + i) * 18) % 1280
			spark.Position = UDim2.fromOffset(math.floor(x / 2) * 2, math.floor(y / 2) * 2)
			spark.BackgroundTransparency = 0.25 + 0.5 * math.abs(math.sin(t * 1.3 + i))
		end
	end)
	root.Parent = parent
	return root
end

return Backdrop
