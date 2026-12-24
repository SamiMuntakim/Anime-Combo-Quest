--!strict
-- Cosmetics that move or sound: auras, trails, victory light, finisher sounds,
-- and the fireworks of a server celebration. With reduced motion every effect
-- is still there, only it stands still.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CosmeticArt = require("./CosmeticArt")
local CosmeticLooks = require("./CosmeticLooks")
local Icons = require("../Battle/Icons")
local Motion = require("./Motion")
local Paint = require("./Paint")
local Sound = require("./Sound")
local Theme = require("./Theme")

local Cosmetics = require(ReplicatedStorage.Shared.Data.Cosmetics)

local CosmeticFx = {}

local WHITE = Color3.new(1, 1, 1)

-- Everything lands on whole art pixels.
local function snap(value: number): number
	return math.floor(value / 2 + 0.5) * 2
end

local function square(parent: Instance, name: string, size: number, color: Color3, z: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.Size = UDim2.fromOffset(size, size)
	frame.ZIndex = z
	frame.Parent = parent
	return frame
end

-- One small flying thing: a drawing from CosmeticLooks.BITS in two colours, or a
-- plain square. `flip` mirrors it.
local function bit(
	parent: Instance,
	name: string,
	shape: string?,
	size: number,
	main: Color3,
	second: Color3,
	z: number,
	flip: boolean?
): GuiObject
	if not shape then
		return square(parent, name, size, main, z)
	end
	local rows = string.split(CosmeticLooks.BITS[shape], "\n")
	local w, h = #rows[1], #rows
	local picture = Paint.picture(`bit:{shape}:{main:ToHex()}:{second:ToHex()}:{flip}`, w, h, function(canvas)
		local colors = {
			a = Paint.pack(main),
			b = Paint.pack(second),
			w = 0xFFFFFFFF,
			d = Paint.pack(main:Lerp(Theme.INK, 0.65)),
		}
		for y, row in rows do
			for x = 1, w do
				local color = colors[string.sub(row, x, x)]
				if color then
					Paint.set(canvas, if flip then w - x else x - 1, y - 1, color)
				end
			end
		end
	end)
	if not picture.content then
		return square(parent, name, size, main, z)
	end
	local label = Icons.image(parent, {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(w * 2, h * 2),
		ZIndex = z,
	})
	label.ImageContent = picture.content
	return label
end

-- What `place` and `fade` gave each thing last. They run for every light in every frame,
-- and most lights are still on the same art pixel then: that costs Roblox nothing.
local places: { [GuiObject]: number } = setmetatable({}, { __mode = "k" }) :: any -- only a cache
local fades: { [GuiObject]: number } = setmetatable({}, { __mode = "k" }) :: any -- only a cache

-- `x` and `y` from the middle of its parent.
local function place(node: GuiObject, x: number, y: number)
	local spot = x * 8192 + y
	if places[node] ~= spot then
		places[node] = spot
		node.Position = UDim2.new(0.5, x, 0.5, y)
	end
end

local function fade(node: GuiObject, transparency: number)
	if fades[node] == transparency then
		return
	end
	fades[node] = transparency
	if node:IsA("ImageLabel") then
		node.ImageTransparency = transparency
	else
		node.BackgroundTransparency = transparency
	end
end

-- Curtains of light behind a unit, waving. The light fades out at the top.
local function curtain(parent: Instance, main: Color3, second: Color3, scale: number)
	for i = 1, 9 do
		local bar = Instance.new("Frame")
		bar.Name = "Curtain"
		bar.AnchorPoint = Vector2.new(0.5, 1)
		bar.BackgroundColor3 = if i % 3 == 0 then second else main
		bar.BorderSizePixel = 0
		bar.ZIndex = 0
		bar.Parent = parent
		local shade = Instance.new("UIGradient")
		shade.Rotation = 90
		shade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.6, 0.35),
			NumberSequenceKeypoint.new(1, 0.8),
		})
		shade.Parent = bar
		local tall = 0
		Motion.loop(bar, function(t)
			local wave = math.sin(t * 1.1 + i * 0.9)
			place(bar, snap((i - 5) * 15 * scale), snap((-14 + wave * 8) * scale))
			local high = snap((112 + math.sin(t * 0.8 + i * 1.7) * 22) * scale)
			if high ~= tall then
				tall = high
				bar.Size = UDim2.fromOffset(snap(13 * scale), high)
			end
		end)
	end
end

-- Soft rings of light behind a standing unit; `parent` is where its feet are.
function CosmeticFx.glow(parent: Instance, size: number, inner: Color3, outer: Color3): ImageLabel?
	local cells = 56
	local picture = Paint.picture(`glow:{inner:ToHex()}:{outer:ToHex()}`, cells, cells, function(canvas)
		-- Rings that fade outwards, each a clear step.
		local hot, edge = Paint.pack(inner) - 0xFF000000, Paint.pack(outer) - 0xFF000000
		for y = 0, cells - 1 do
			for x = 0, cells - 1 do
				local dx, dy = (x - cells / 2 + 0.5) / (cells / 2), (y - cells / 2 + 0.5) / (cells / 2)
				local near = 1 - math.sqrt(dx * dx * 1.5 + dy * dy)
				local ring = math.ceil(near * 6)
				if ring > 0 then
					local color = if ring <= 2 then edge else hot
					Paint.set(canvas, x, y, color + math.min(ring * 26, 130) * 0x1000000)
				end
			end
		end
	end)
	if not picture.content then
		return nil
	end
	local label = Icons.image(parent, {
		Name = "Glow",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0.5, size * 0.16),
		Size = UDim2.fromOffset(size, size),
		ZIndex = 0,
	})
	label.ImageContent = picture.content
	return label
end

-- How the small lights of an aura move. x is across and y up, both around the
-- feet of a unit about 120 high; the last value is how solid the light is.
type Mote = (t: number, i: number) -> (number, number, number)
local MOTES: { [string]: Mote } = {
	rise = function(t, i)
		local life = (t * (0.32 + i % 3 * 0.07) + i * 0.37) % 1
		return math.sin(i * 2.4) * 50 + math.sin(t * 2 + i) * 4, life * 128, math.sin(life * math.pi)
	end,
	snow = function(t, i)
		local life = (t * (0.18 + i % 3 * 0.04) + i * 0.37) % 1
		return math.sin(i * 2.4) * 58 + math.sin(t * 1.4 + i * 2) * 8, 138 - life * 138, math.min(1, (1 - life) * 4)
	end,
	firefly = function(t, i)
		return math.sin(t * 0.7 + i * 1.9) * 58,
			62 + math.sin(t * 0.9 + i * 2.7) * 52,
			math.max(0, math.sin(t * 2.2 + i * 1.7)) * 0.9 + 0.1
	end,
	orbit = function(t, i)
		local angle = t * 1.2 + i * 0.63
		return math.cos(angle) * 60, 12 + i * 9 + math.sin(angle) * 9, 0.55 + math.sin(angle) * 0.4
	end,
	-- Petals and leaves: down and to the side, swinging.
	drift = function(t, i)
		local life = (t * (0.15 + i % 3 * 0.03) + i * 0.31) % 1
		local x = 64 - ((life * 60 + i * 41) % 128) + math.sin(life * 13 + i) * 12
		return x, 140 - life * 140, math.min(1, life * 8, (1 - life) * 6)
	end,
	-- Over a fence that isn't there, one after another.
	hop = function(t, i)
		local life = (t * 0.22 + i / 3) % 1
		return -72 + life * 144, 10 + math.abs(math.sin(life * math.pi * 2)) * 44, math.min(1, life * 8, (1 - life) * 8)
	end,
	-- Bubbles and steam.
	wobble = function(t, i)
		local life = (t * (0.17 + i % 3 * 0.05) + i * 0.29) % 1
		return math.sin(i * 2.4) * 52 + math.sin(t * 1.7 + i * 2) * 9, life * 142, math.min(1, life * 6, (1 - life) * 3)
	end,
	-- Lights that switch on and off where they are.
	blink = function(t, i)
		local on = math.floor(t * 1.6 + i * 0.7) % 3 ~= 0
		local side = if i % 2 == 0 then 1 else -1
		return side * (40 + i * 7 % 22), 14 + (i * 37) % 116, if on then 1 else 0
	end,
	flutter = function(t, i)
		return math.sin(t * 0.9 + i * 1.3) * 66, 84 + math.sin(t * 1.8 + i * 2.6) * 34 + math.sin(t * 9 + i) * 3, 1
	end,
	-- A ring above the head.
	halo = function(t, i)
		local angle = t * 0.9 + i * 0.9
		return math.cos(angle) * 34, 130 + math.sin(angle) * 9, 1
	end,
	streak = function(t, i)
		local life = (t * 0.5 + i * 0.23) % 1
		return -74 + life * 148, 138 - life * 66 - i * 53 % 60, math.min(1, life * 5, (1 - life) * 3)
	end,
	ember = function(t, i)
		local life = (t * (0.5 + i % 4 * 0.11) + i * 0.37) % 1
		return math.sin(i * 2.4) * 46 * (1 - life * 0.5), life * life * 96, 1 - life
	end,
	rain = function(t, i)
		local life = (t * (0.9 + i % 3 * 0.13) + i * 0.37) % 1
		return math.sin(i * 2.4) * 62 - life * 16, 144 - life * 144, 0.85
	end,
	swirl = function(t, i)
		local angle = t * 1.3 + i * 0.9
		local up = (t * 0.12 + i * 0.137) % 1
		return math.cos(angle) * (62 - up * 18), up * 140, math.min(1, up * 8, (1 - up) * 6)
	end,
}

-- A crooked line down, two art pixels wide.
local function boltPicture(color: Color3): any
	return Paint.picture("bolt:" .. color:ToHex(), 12, 26, function(canvas)
		local white, tint = Paint.pack(WHITE), Paint.pack(color)
		local x = 7
		for y = 0, 25 do
			x += if y // 5 % 2 == 0 then -1 else (if y % 5 == 0 then 4 else 0)
			x = math.clamp(x, 1, 9)
			Paint.rect(canvas, x - 1, y, 4, 1, tint)
			Paint.rect(canvas, x, y, 2, 1, white)
		end
	end).content
end

-- Three bolts that each strike for a moment, somewhere new every time. `shift`
-- keeps two units from being struck in step.
local function strikes(parent: Instance, color: Color3, scale: number, shift: number)
	for i = 1, 3 do
		local bolt = Icons.image(parent, {
			Name = "Bolt" .. i,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(24 * scale, 52 * scale),
			ZIndex = if i == 2 then 3 else 1,
		})
		bolt.ImageContent = boltPicture(color) or Content.none
		Motion.loop(bolt, function(t)
			local beat = t * 1.1 + i * 0.37 + shift * 0.21
			local strike = math.floor(beat)
			bolt.Visible = beat - strike < 0.2 or t == 0
			local x = math.sin(strike * 7 + i * 2.1 + shift) * 48
			place(bolt, snap(x * scale), snap((-44 - i * 16) * scale))
		end)
	end
end

-- An aura around a unit standing on `parent`. `scale` as in UI/Figure.
function CosmeticFx.aura(parent: Instance, cosmeticId: string, scale: number)
	local main, second = CosmeticArt.colors(cosmeticId)
	if not main or not second then
		return
	end
	local look: CosmeticLooks.AuraLook = CosmeticLooks.AURAS[cosmeticId] or { mote = "rise" }
	local glow = CosmeticFx.glow(parent, 220 * scale, main, second)
	if look.curtain then
		curtain(parent, main, second, scale)
	end
	local move = MOTES[look.mote]
	local motes = {}
	for i = 1, look.count or 10 do
		local color = if look.extra and i % 3 == 0 then look.extra elseif i % 2 == 0 then second else main
		-- Every third light passes in front of the unit.
		local light, z = color:Lerp(WHITE, 0.2), if i % 3 == 0 then 3 else 1
		local mote = bit(parent, "Mote" .. i, look.bit, 6, light, if color == main then second else main, z)
		if look.bit then
			mote.ZIndex = z -- its drawing sets its size
		elseif look.tall then
			mote.Size = UDim2.fromOffset(4, 8)
		elseif i % 4 == 0 then
			mote.Size = UDim2.fromOffset(4, 4)
		end
		motes[i] = mote
	end
	if look.bolts then
		strikes(parent, main, scale, 0)
	end
	Motion.loop(parent, function(t)
		if glow then
			local shade = 0.2 + math.sin(t * 2.4) * 0.15
			if look.flicker and (t % 1.9 < 0.08 or (t % 1.9 > 0.16 and t % 1.9 < 0.22)) then
				shade = 0.8
			end
			glow.ImageTransparency = shade
		end
		for i, mote in motes do
			local x, y, solid = move(t, i)
			place(mote, snap(x * scale), snap(-y * scale))
			fade(mote, 1 - math.clamp(solid, 0, 1))
		end
	end)
end

local RIBBON = 13

type Side = () -> number

-- `rows` bands of the given heights above the feet, flowing back. `edgy` makes
-- them crackle instead of wave.
local function ribbon(
	parent: Instance,
	scale: number,
	side: Side,
	rows: { { base: number, thick: number, reach: number, shell: Color3, core: Color3? } },
	edgy: boolean,
	together: boolean
)
	local parts: { { frame: Frame, core: Frame?, row: number, i: number } } = {}
	for row, look in rows do
		for i = 1, RIBBON do
			local shell = square(parent, "Trail", snap(9 * scale) + 2, look.shell, 0)
			local core: Frame? = nil
			if look.core then
				local inner = Instance.new("Frame")
				inner.BackgroundColor3 = look.core
				inner.BorderSizePixel = 0
				inner.Position = UDim2.fromScale(0, 0.3)
				inner.Size = UDim2.fromScale(1, 0.4)
				inner.Parent = shell
				core = inner
			end
			table.insert(parts, { frame = shell, core = core, row = row, i = i })
		end
	end
	Motion.loop(parent, function(t)
		local away: number = -side()
		for _, part in parts do
			local look, far = rows[part.row], part.i / RIBBON
			local phase = if together then 0 else part.row * 1.7
			local wave = math.sin(t * 5 - part.i * 0.55 + phase) * (2 + far * 12)
			if edgy then
				-- Jumps to a new crooked line ten times a second.
				local beat = math.floor(t * 10)
				wave = (if part.i % 2 == 0 then 1 else -1) * (4 + (beat * 7 + part.i * 5 + part.row * 3) % 9)
			end
			local x = away * (8 + part.i * 7 * look.reach)
			local thick = look.thick * (1 - far * (if together then 0.5 else 0.8))
			place(part.frame, snap(x * scale), snap((-look.base + wave) * scale))
			if fades[part.frame] == nil then -- these stay as they are
				part.frame.Size = UDim2.fromOffset(part.frame.Size.X.Offset, math.max(2, snap(thick * scale)))
				if part.core then
					part.core.BackgroundTransparency = far * 0.8
				end
			end
			fade(part.frame, far * 0.75)
		end
	end)
end

-- Small things that tumble back from the unit, or prints that it leaves.
local function litter(
	parent: Instance,
	scale: number,
	side: Side,
	shape: string?,
	main: Color3,
	second: Color3,
	steps: boolean
)
	local bits = {}
	for i = 1, if steps then 6 else 12 do
		local color, other = main, second
		if i % 2 == 0 then
			color, other = second, main
		end
		-- One drawing for each way the unit can look.
		bits[i] = {
			right = bit(parent, "Trail", shape, 6, color, other, 0),
			left = bit(parent, "Trail", shape, 6, color, other, 0, true),
		}
	end
	local turned: number? = nil
	Motion.loop(parent, function(t)
		local look = side()
		for i, pair in bits do
			local life = (t * (if steps then 0.45 else 0.6 + i % 3 * 0.12) + i / #bits) % 1
			local x: number, y: number, solid: number
			if steps then
				x, y, solid = 12 + life * 88, 2 + i % 2 * 9, 1 - life
			else
				x = 10 + life * 92
				y = 14 + i * 29 % 72 + math.sin(t * 3 + i * 1.9) * (3 + life * 9)
				solid = math.min(1, (1 - life) * 1.6)
			end
			for way, node in pair :: { [string]: any } do
				local on = (way == "right") == (look >= 0)
				if turned ~= look then
					node.Visible = on
				end
				if on then
					place(node, snap(-look * x * scale), snap(-y * scale))
					fade(node, 1 - solid)
				end
			end
		end
		turned = look
	end)
end

-- Two rails with sleepers running away under them.
local function rails(parent: Instance, scale: number, side: Side, main: Color3, second: Color3)
	local ties: { Frame } = {}
	for i = 1, 8 do
		ties[i] = square(parent, "Trail", 4, main, 0)
		ties[i].Size = UDim2.fromOffset(snap(4 * scale), snap(12 * scale))
	end
	local lines: { { frame: Frame, row: number, i: number } } = {}
	for row = 1, 2 do
		for i = 1, 6 do
			local line = square(parent, "Trail", 4, second, 0)
			line.Size = UDim2.fromOffset(snap(16 * scale) + 2, 2)
			table.insert(lines, { frame = line, row = row, i = i })
		end
	end
	Motion.loop(parent, function(t)
		local away = -side()
		for i, tie in ties do
			local life = (t * 0.7 + i / #ties) % 1
			place(tie, snap(away * (8 + life * 92) * scale), snap(-3 * scale))
			tie.BackgroundTransparency = life * life
		end
		for _, line in lines do
			local x, y = away * (line.i * 16) * scale, (if line.row == 1 then -7 else 1) * scale
			place(line.frame, snap(x), snap(y))
			fade(line.frame, (line.i - 1) / 6)
		end
	end)
end

-- What flows behind a unit standing on `parent`, away from where it looks: 1 or
-- -1, or a function for a unit that turns around.
function CosmeticFx.trail(parent: Instance, cosmeticId: string, scale: number, look: number | () -> number)
	local main, second = CosmeticArt.colors(cosmeticId)
	if not main or not second then
		return
	end
	local side: Side
	if type(look) == "function" then
		side = look :: Side
	else
		local fixed = look :: number
		side = function(): number
			return fixed
		end
	end
	local kind: CosmeticLooks.TrailLook = CosmeticLooks.TRAILS[cosmeticId] or { style = "ribbon" }
	if kind.style == "bits" or kind.style == "steps" then
		litter(parent, scale, side, kind.bit, main, second, kind.style == "steps")
	elseif kind.style == "rails" then
		rails(parent, scale, side, main, second)
	elseif kind.style == "bands" then
		local bands: { any } = {}
		for i, color in { main, second, kind.extra or WHITE } do
			bands[i] = { base = 74 - i * 12, thick = 13, reach = 1, shell = color }
		end
		ribbon(parent, scale, side, bands, false, true)
	else
		ribbon(parent, scale, side, {
			{ base = 66, thick = 16, reach = 1, shell = main, core = second },
			{ base = 34, thick = 10, reach = 0.8, shell = main, core = second },
		}, kind.style == "zigzag", false)
	end
end

-- The light of a victory pose: a beam on every pair of feet, and sparks or small
-- things going up, down or across. `feet` are offsets in `parent`; the units stand in front of it.
function CosmeticFx.victory(parent: Instance, cosmeticId: string, feet: { Vector2 }, scale: number?): Frame
	local main, second = CosmeticArt.colors(cosmeticId)
	local color, light = main or Theme.GOLD, second or WHITE
	local size = scale or 1
	local look: CosmeticLooks.PoseLook = CosmeticLooks.POSES[cosmeticId] or { move = "up" }
	local root = Instance.new("Frame")
	root.Name = "VictoryLight"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = 1
	root.Parent = parent
	local beams = {}
	for i, at in feet do
		for ring, wide in { 104, 72, 36 } do
			local beam = Instance.new("Frame")
			beam.Name = "Beam"
			beam.AnchorPoint = Vector2.new(0.5, 1)
			beam.BackgroundColor3 = if ring == 3 then light else color
			beam.BorderSizePixel = 0
			beam.Position = UDim2.fromOffset(at.X, at.Y + 6)
			beam.Size = UDim2.fromOffset(wide * size, 230 * size)
			beam.Parent = root
			local fade = Instance.new("UIGradient")
			fade.Rotation = 90
			fade.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(1, 0.55),
			})
			fade.Parent = beam
			table.insert(beams, { frame = beam, wide = wide * size, i = i })
		end
	end
	local sparks = {}
	for i = 1, #feet * 7 do
		local first, other = color, light
		if i % 2 == 0 then
			first, other = light, color
		end
		sparks[i] = bit(root, "Spark" .. i, look.bit, if i % 3 == 0 then 8 else 6, first, other, 2)
	end
	if look.curtain or look.bolts then
		for i, at in feet do
			local spot = Instance.new("Frame")
			spot.Name = "Spot"
			spot.BackgroundTransparency = 1
			spot.Position = UDim2.fromOffset(at.X, at.Y)
			spot.ZIndex = 1
			spot.Parent = root
			if look.curtain then
				curtain(spot, color, light, size)
			end
			if look.bolts then
				strikes(spot, light, size, i)
			end
		end
	end
	Motion.loop(root, function(t)
		for _, beam in beams do
			local grown = if Motion.reduced then 1 else math.min(1, t * 5)
			local pulse = 1 + math.sin(t * 5 + beam.i) * 0.08
			beam.frame.Size = UDim2.fromOffset(snap(beam.wide * grown * pulse), 230 * size)
		end
		for i, spark in sparks do
			local at = feet[(i - 1) % #feet + 1]
			local life = (t * 0.7 + i * 0.37) % 1
			local x, y = math.sin(i * 2.4) * 46, life * 210
			if look.move == "down" then
				x, y = x + math.sin(life * 9 + i) * 10, 210 - life * 210
			elseif look.move == "across" then
				x, y = -70 + life * 140, 24 + i * 47 % 170 - life * 26
			end
			spark.Position = UDim2.fromOffset(snap(at.X + x * size), snap(at.Y - y * size))
			fade(spark, if look.move == "up" then life else math.max(0, life * 4 - 3))
		end
	end)
	return root
end

local SPOKES = 14
local PARTY = {
	{ Color3.fromRGB(255, 226, 110), Color3.fromRGB(255, 120, 90) },
	{ Color3.fromRGB(130, 235, 255), Color3.fromRGB(110, 140, 255) },
	{ Color3.fromRGB(255, 160, 220), Color3.fromRGB(190, 100, 255) },
	{ Color3.fromRGB(170, 255, 150), Color3.fromRGB(60, 200, 140) },
}

-- Fireworks going off over a sky of `size`, for as long as `parent` is there.
function CosmeticFx.fireworks(parent: Instance, size: Vector2, count: number)
	for n = 1, count do
		local dots = {}
		local colors = PARTY[(n - 1) % #PARTY + 1]
		for i = 1, SPOKES * 2 do
			dots[i] = square(parent, "Firework", if i <= SPOKES then 10 else 8, colors[if i <= SPOKES then 1 else 2], 1)
		end
		local rocket = square(parent, "Rocket", 6, WHITE, 1)
		local lit: boolean? = nil
		Motion.loop(parent, function(t)
			-- 0.6 s up, 1.2 s open, then a short wait. Starts opened, so a still
			-- picture shows them too.
			local beat = t / 2.4 + 0.42 + (n - 1) * 0.31
			local shot = math.floor(beat)
			local at = (beat - shot) * 2.4
			local x = ((shot * 0.37 + n * 0.29) % 1) * size.X
			local y = ((shot * 0.53 + n * 0.41) % 1) * size.Y
			rocket.Visible = at < 0.6
			rocket.Position = UDim2.fromOffset(snap(x), snap(y + (0.6 - at) / 0.6 * 160))
			local open = math.clamp((at - 0.6) / 1.2, 0, 1)
			local reach = 1 - (1 - open) ^ 3
			local seen = open > 0 and open < 1
			if not seen and lit == seen then
				return -- on its way up
			end
			for i, dot in dots do
				if lit ~= seen then
					dot.Visible = seen
				end
				local inner = i > SPOKES
				local angle = (i + (if inner then 0.5 else 0)) / SPOKES * math.pi * 2
				local far = (if inner then 38 else 68) * reach
				dot.Position = UDim2.fromOffset(
					snap(x + math.cos(angle) * far),
					snap(y + math.sin(angle) * far + open * open * 26)
				)
				dot.BackgroundTransparency = math.max(0, open * 1.8 - 0.8)
			end
			lit = seen
		end)
	end
end

-- Plays a finisher sound: the equipped one when a combo reaches 16 hits, or
-- any of them as a preview. Nothing happens for nil.
function CosmeticFx.finisher(cosmeticId: string?)
	local def = if cosmeticId then Cosmetics.byId[cosmeticId] else nil
	if def and def.sound then
		Sound.play(def.sound)
	end
end

return CosmeticFx
