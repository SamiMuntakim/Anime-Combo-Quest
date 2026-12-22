--!strict
-- The Arena's emblems: a shield for every tier that grows wings, spikes and a
-- blaze on the way up, and the ticket.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../../UI")
local Paint = require("../../UI/Paint")
local Theme = require("../../UI/Theme")

local Data = require(ReplicatedStorage.Shared.Data.Arena)

local Badge = {}

local PIXEL = Theme.PIXEL
local pack = Paint.pack

-- What stands on the shield, and how much is around it.
type Look = { icon: string, wings: number, spikes: number, blaze: boolean? }
local LOOKS: { [string]: Look } = {
	SPROUT = { icon = "BLOOM", wings = 0, spikes = 0 },
	BRAWLER = { icon = "FIST", wings = 1, spikes = 0 },
	RIVAL = { icon = "SWORD", wings = 2, spikes = 0 },
	ACE = { icon = "STAR", wings = 3, spikes = 0 },
	MASTER = { icon = "FIRE", wings = 3, spikes = 3 },
	CHAMPION = { icon = "CROWN", wings = 4, spikes = 3 },
	SKYBREAKER = { icon = "BOLT", wings = 4, spikes = 5, blaze = true },
}

-- Shapes are in units of half a badge: x from -1 to 1, y from -0.9 to 0.9.
type Shape = (x: number, y: number) -> boolean

local function shield(x: number, y: number): boolean
	local side = math.abs(x)
	if y < -0.5 + side * 0.12 or y > 0.78 then
		return false
	elseif y < 0.1 then
		return side < 0.5
	end
	return side < 0.5 * math.sqrt(math.max(0, 1 - ((y - 0.1) / 0.68) ^ 1.7))
end

-- `count` feathers on each side, the top one longest.
local function wings(count: number): Shape
	return function(x, y)
		local out = math.abs(x) - 0.42
		for i = 0, count - 1 do
			local long = 0.57 - i * 0.1
			local top = -0.34 + i * 0.19 - out * 0.7
			local tall = 0.3 * math.sqrt(math.max(0, 1 - out / long)) -- round tips
			if out > 0 and y > top and y < top + tall then
				return true
			end
		end
		return false
	end
end

local function spikes(count: number): Shape
	return function(x, y)
		for i = 1, count do
			local at = (i - (count + 1) / 2) * 0.24
			local tall = 0.38 - math.abs(at) * 0.45
			local up = -0.42 - y
			if up > -0.1 and up < tall and math.abs(x - at) < 0.12 * (1 - up / tall) then
				return true
			end
		end
		return false
	end
end

local function blaze(x: number, y: number): boolean
	local far = math.sqrt(x * x + y * y)
	local ray = math.cos(math.atan2(y, x) * 12)
	return far < 0.72 + ray * 0.16
end

-- Fills a shape: ink around it, a light edge, then light falling to dark.
local function part(canvas: Paint.Canvas, tone: Theme.Tone, inside: Shape, soft: boolean?)
	local w, h = canvas.width, canvas.height
	local half = w / 2
	local function has(px: number, py: number): boolean
		return inside((px + 0.5 - half) / half, (py + 0.5 - h / 2) / half)
	end
	local ink, deep, base, light, shine =
		pack(Theme.INK), pack(tone.deep), pack(tone.base), pack(tone.light), pack(tone.shine)
	for y = 0, h - 1 do
		for x = 0, w - 1 do
			if not has(x, y) then
				continue
			end
			local rim = not (has(x - 1, y) and has(x + 1, y) and has(x, y - 1) and has(x, y + 1))
			local color = base
			if soft then
				color = if Paint.halftone(x, y, 0.8, 4) then light else base
			elseif rim then
				color = ink
			elseif not (has(x - 2, y) and has(x, y - 2)) then
				color = shine
			elseif not (has(x + 2, y) and has(x, y + 2)) or (x >= half and Paint.dither(x, y, y / h - 0.2)) then
				color = deep
			elseif x < half and Paint.dither(x, y, 0.7 - y / h) then
				color = light
			end
			Paint.set(canvas, x, y, color)
		end
	end
end

local function paint(tier: Data.TierDef, look: Look): (Paint.Canvas) -> ()
	return function(canvas)
		local tone = Theme.tone(tier.tone)
		local metal = Theme.tone(if look.spikes > 0 then "LEGENDARY" else "raised")
		if look.blaze then
			part(canvas, Theme.tone("violet"), blaze, true)
		end
		if look.wings > 0 then
			part(canvas, metal, wings(look.wings))
		end
		if look.spikes > 0 then
			part(canvas, metal, spikes(look.spikes))
		end
		part(canvas, metal, shield)
		part(canvas, tone, function(x, y)
			return shield(x * 1.24, y * 1.2 - 0.03)
		end)
	end
end

-- A tier's emblem, `width` wide and nine tenths as tall.
function Badge.new(parent: Instance, tier: number, width: number, props: { [string]: any }): ImageLabel
	local def = Data.TIERS[tier]
	local look = LOOKS[def.id]
	local w, h = width // PIXEL, width * 0.9 // PIXEL
	local label = Instance.new("ImageLabel")
	label.Name = "Badge"
	label.BorderSizePixel = 0
	label.ResampleMode = Enum.ResamplerMode.Pixelated
	label.Size = UDim2.fromOffset(w * PIXEL, h * PIXEL)
	for key, value in props do
		(label :: any)[key] = value
	end
	Paint.apply(label, Paint.picture(`arena:{def.id}:{w}`, w, h, paint(def, look)), Theme.tone(def.tone).base)
	local side = if width >= 120 then 48 elseif width >= 80 then 32 else 16
	Kit.icon(label, look.icon, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.53),
		Size = UDim2.fromOffset(side, side),
	})
	label.Parent = parent
	return label
end

local TICKET = Vector2.new(36, 24)

-- One ticket; a used one is only an outline.
function Badge.ticket(parent: Instance, left: boolean, props: { [string]: any }): ImageLabel
	local tone = Theme.tone(if left then "gold" else "panel")
	local w, h = TICKET.X // PIXEL, TICKET.Y // PIXEL
	local label = Instance.new("ImageLabel")
	label.Name = if left then "Ticket" else "Used"
	label.BorderSizePixel = 0
	label.ResampleMode = Enum.ResamplerMode.Pixelated
	label.Size = UDim2.fromOffset(TICKET.X, TICKET.Y)
	for key, value in props do
		(label :: any)[key] = value
	end
	local picture = Paint.picture(`arena:ticket:{left}`, w, h, function(canvas)
		local ink, base, light, deep = pack(Theme.INK), pack(tone.base), pack(tone.light), pack(tone.deep)
		for y = 0, h - 1 do
			for x = 0, w - 1 do
				local side = math.min(x, w - 1 - x)
				local bite = math.abs(y - (h - 1) / 2) -- a notch on each side
				if side == 0 and bite < 2 then
					continue
				end
				local edge = y == 0 or y == h - 1 or side == 0 or (side == 1 and bite < 2)
				local color = if edge
					then ink
					elseif y == 1 then light
					elseif y == h - 2 then deep
					elseif x == w - 6 and y % 2 == 0 then deep
					else base
				Paint.set(canvas, x, y, color)
			end
		end
	end)
	Paint.apply(label, picture, tone.base)
	label.Parent = parent
	return label
end

return Badge
