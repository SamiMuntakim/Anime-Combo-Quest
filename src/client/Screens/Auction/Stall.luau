--!strict
-- The market's own pictures: striped cloth roofs and wooden counters.

local Paint = require("../../UI/Paint")
local Theme = require("../../UI/Theme")

local pack = Paint.pack
local rgb = Color3.fromRGB

local Stall = {}

local PIXEL = Theme.PIXEL
local CREAM, CREAM_SHADE = pack(rgb(255, 240, 214)), pack(rgb(222, 190, 176))
local WOOD, WOOD_LIGHT, WOOD_DARK = pack(rgb(142, 78, 56)), pack(rgb(196, 122, 80)), pack(rgb(92, 46, 44))
local INK = pack(Theme.INK)
local STRIPE = 12 -- art pixels
local ROOF = 16 -- its height, with the scallops

Stall.ROOF = ROOF * PIXEL
Stall.COUNTER = 36

local function show(parent: Instance, name: string, picture: Paint.Picture, props: { [string]: any }): ImageLabel
	local label = Instance.new("ImageLabel")
	label.Name = name
	label.BorderSizePixel = 0
	label.ResampleMode = Enum.ResamplerMode.Pixelated
	label.Size = UDim2.fromOffset(picture.width * PIXEL, picture.height * PIXEL)
	for key, value in props do
		(label :: any)[key] = value
	end
	Paint.apply(label, picture, Theme.tone("teal").base)
	label.Parent = parent
	return label
end

-- A cloth roof with a scalloped edge, `width` canvas pixels wide.
function Stall.roof(parent: Instance, width: number, tone: string, props: { [string]: any }): ImageLabel
	local w = width // PIXEL
	return show(
		parent,
		"Roof",
		Paint.picture(`stall-roof:{tone}:{w}`, w, ROOF, function(canvas)
			local colors = Theme.tone(tone)
			local base, light, deep = pack(colors.base), pack(colors.light), pack(colors.deep)
			for x = 0, w - 1 do
				local odd = (x // STRIPE) % 2 == 0
				-- Each stripe ends in a half circle.
				local across = x % STRIPE - STRIPE / 2 + 0.5
				local drop = math.floor(math.sqrt(math.max(0, (STRIPE / 2) ^ 2 - across * across)) * 0.8)
				local bottom = ROOF - 6 + drop
				for y = 0, bottom do
					local color = if odd then base else CREAM
					if y == 0 or y == bottom or x == 0 or x == w - 1 then
						color = INK
					elseif y == 1 then
						color = if odd then light else CREAM
					elseif y >= ROOF - 8 then
						color = if odd then deep else CREAM_SHADE -- it hangs down here
					end
					Paint.set(canvas, x, y, color)
				end
			end
		end),
		props
	)
end

-- The planks things stand on.
function Stall.counter(parent: Instance, width: number, props: { [string]: any }): ImageLabel
	local w, h = width // PIXEL, Stall.COUNTER // PIXEL
	return show(
		parent,
		"Counter",
		Paint.picture(`stall-counter:{w}`, w, h, function(canvas)
			Paint.rect(canvas, 0, 0, w, h, INK)
			Paint.rect(canvas, 1, 1, w - 2, 4, WOOD_LIGHT)
			Paint.rect(canvas, 1, 5, w - 2, 1, WOOD_DARK)
			Paint.rect(canvas, 2, 6, w - 4, h - 7, WOOD)
			for x = 14, w - 8, 18 do
				Paint.rect(canvas, x, 6, 1, h - 7, WOOD_DARK)
				Paint.set(canvas, x + 3, 9, WOOD_LIGHT)
				Paint.set(canvas, x - 4, h - 4, WOOD_DARK)
			end
		end),
		props
	)
end

return Stall
