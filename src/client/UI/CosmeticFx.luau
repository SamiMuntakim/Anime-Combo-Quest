--!strict
-- Cosmetics that move or sound: auras, trails, victory light, finisher sounds,
-- and the fireworks of a server celebration. With reduced motion every effect
-- is still there, only it stands still.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CosmeticArt = require("./CosmeticArt")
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
}

type AuraLook = { mote: string, bolts: boolean?, flicker: boolean?, tall: boolean?, extra: Color3? }
local AURAS: { [string]: AuraLook } = {
	aura_vip = { mote = "rise" },
	aura_legend = { mote = "orbit", bolts = true },
	aura_firefly = { mote = "firefly" },
	aura_storm = { mote = "orbit", bolts = true },
	aura_emerald_tempest = { mote = "rise", bolts = true },
	aura_cosmic_frost = { mote = "orbit" },
	aura_deep_tide = { mote = "orbit" },
	aura_falling_snow = { mote = "snow" },
	aura_rising_confetti = { mote = "rise", tall = true, extra = Color3.fromRGB(255, 226, 90) },
	aura_flickering_sign = { mote = "firefly", flicker = true },
	aura_city_glow = { mote = "rise" },
	aura_harbor_lamps = { mote = "firefly" },
	aura_moon_path = { mote = "orbit" },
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

-- An aura around a unit standing on `parent`. `scale` as in UI/Figure.
function CosmeticFx.aura(parent: Instance, cosmeticId: string, scale: number)
	local main, second = CosmeticArt.colors(cosmeticId)
	if not main or not second then
		return
	end
	local look: AuraLook = AURAS[cosmeticId] or { mote = "rise" }
	local glow = CosmeticFx.glow(parent, 220 * scale, main, second)
	local move = MOTES[look.mote]
	local motes = {}
	for i = 1, 10 do
		local color = if look.extra and i % 3 == 0 then look.extra elseif i % 2 == 0 then second else main
		-- Every third light passes in front of the unit.
		local mote = square(parent, "Mote" .. i, 6, color:Lerp(WHITE, 0.2), if i % 3 == 0 then 3 else 1)
		if look.tall then
			mote.Size = UDim2.fromOffset(4, 8)
		elseif i % 4 == 0 then
			mote.Size = UDim2.fromOffset(4, 4)
		end
		motes[i] = mote
	end
	local bolts = {}
	if look.bolts then
		for i = 1, 3 do
			local bolt = Icons.image(parent, {
				Name = "Bolt" .. i,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromOffset(24 * scale, 52 * scale),
				ZIndex = if i == 2 then 3 else 1,
			})
			bolt.ImageContent = boltPicture(main) or Content.none
			bolts[i] = bolt
		end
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
			mote.Position = UDim2.new(0.5, snap(x * scale), 0.5, snap(-y * scale))
			mote.BackgroundTransparency = 1 - math.clamp(solid, 0, 1)
		end
		for i, bolt in bolts do
			-- Each strikes for a moment, somewhere new every time.
			local beat = t * 1.1 + i * 0.37
			local strike = math.floor(beat)
			bolt.Visible = beat - strike < 0.2 or t == 0
			bolt.Position =
				UDim2.new(0.5, snap(math.sin(strike * 7 + i * 2.1) * 48 * scale), 0.5, snap((-44 - i * 16) * scale))
		end
	end)
end

local RIBBON = 13

-- A streak that flows behind a unit standing on `parent`, away from where it
-- looks: 1 or -1, or a function for a unit that turns around.
function CosmeticFx.trail(parent: Instance, cosmeticId: string, scale: number, look: number | () -> number)
	local main, second = CosmeticArt.colors(cosmeticId)
	if not main or not second then
		return
	end
	local parts: { { frame: Frame, row: number, i: number } } = {}
	for row = 1, 2 do
		for i = 1, RIBBON do
			local wide = snap(9 * scale) + 2
			local shell = square(parent, "Trail", wide, main, 0)
			local core = Instance.new("Frame")
			core.BackgroundColor3 = second
			core.BorderSizePixel = 0
			core.Position = UDim2.fromScale(0, 0.3)
			core.Size = UDim2.fromScale(1, 0.4)
			core.Parent = shell
			table.insert(parts, { frame = shell, row = row, i = i })
		end
	end
	Motion.loop(parent, function(t)
		local side = if type(look) == "function" then look() else look
		for _, part in parts do
			local far = part.i / RIBBON
			local base = if part.row == 1 then 66 else 34
			local wave = math.sin(t * 5 - part.i * 0.55 + part.row * 1.7) * (2 + far * 12)
			local x = -side * (8 + part.i * 7 * (if part.row == 1 then 1 else 0.8))
			local thick = (if part.row == 1 then 16 else 10) * (1 - far * 0.8)
			local frame = part.frame
			frame.Position = UDim2.new(0.5, snap(x * scale), 0.5, snap((-base + wave) * scale))
			frame.Size = UDim2.fromOffset(frame.Size.X.Offset, math.max(2, snap(thick * scale)))
			frame.BackgroundTransparency = far * 0.75
			(frame:GetChildren()[1] :: Frame).BackgroundTransparency = far * 0.8
		end
	end)
end

-- The light of a victory pose: a beam on every pair of feet and sparks going
-- up. `feet` are offsets in `parent`; the units stand in front of it.
function CosmeticFx.victory(parent: Instance, cosmeticId: string, feet: { Vector2 }, scale: number?): Frame
	local main, second = CosmeticArt.colors(cosmeticId)
	local color, light = main or Theme.GOLD, second or WHITE
	local size = scale or 1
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
		sparks[i] = square(root, "Spark" .. i, if i % 3 == 0 then 8 else 6, if i % 2 == 0 then light else color, 2)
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
			local x = at.X + math.sin(i * 2.4) * 46 * size
			spark.Position = UDim2.fromOffset(snap(x), snap(at.Y - life * 210 * size))
			spark.BackgroundTransparency = life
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
			for i, dot in dots do
				dot.Visible = open > 0 and open < 1
				local inner = i > SPOKES
				local angle = (i + (if inner then 0.5 else 0)) / SPOKES * math.pi * 2
				local far = (if inner then 38 else 68) * reach
				dot.Position = UDim2.fromOffset(
					snap(x + math.cos(angle) * far),
					snap(y + math.sin(angle) * far + open * open * 26)
				)
				dot.BackgroundTransparency = math.max(0, open * 1.8 - 0.8)
			end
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
