--!strict
-- Painted places for events and seasons, so each one feels like somewhere new.
-- An id without its own painting gets a plain one in its tint, so new content
-- works from data alone.

local Brush = require("@self/Brush")
local MoonlitHarbor = require("@self/MoonlitHarbor")
local Motion = require("./Motion")
local NoodleWar = require("@self/NoodleWar")
local Paint = require("./Paint")
local RooftopNeon = require("@self/RooftopNeon")
local SnowLanterns = require("@self/SnowLanterns")
local Theme = require("./Theme")
local UpsideDown = require("@self/UpsideDown")

local rgb = Color3.fromRGB

-- Bits that drift across the scene. Speeds are canvas pixels per second.
type Drift = { colors: { Color3 }, count: number, x: number, y: number, sway: number, size: number, soft: boolean? }
type Scene = { paint: (Paint.Canvas) -> (), drift: Drift }

local WHITE = Color3.new(1, 1, 1)

local SCENES: { [string]: Scene } = {
	snow_lanterns_2026 = {
		paint = SnowLanterns,
		drift = { colors = { WHITE, rgb(206, 224, 255) }, count = 46, x = -14, y = 44, sway = 16, size = 6 },
	},
	noodle_war_2027 = {
		paint = NoodleWar,
		-- Steam.
		drift = {
			colors = { rgb(255, 240, 220) },
			count = 22,
			x = 6,
			y = -34,
			sway = 26,
			size = 26,
			soft = true,
		},
	},
	upside_down_2027 = {
		paint = UpsideDown,
		-- Confetti falls up.
		drift = {
			colors = { rgb(255, 226, 90), rgb(120, 255, 210), rgb(255, 255, 255), rgb(130, 170, 255) },
			count = 40,
			x = 10,
			y = -58,
			sway = 22,
			size = 8,
		},
	},
	season_1 = {
		paint = RooftopNeon,
		drift = {
			colors = { rgb(255, 80, 180), rgb(80, 236, 255) },
			count = 18,
			x = 60,
			y = -8,
			sway = 4,
			size = 4,
		},
	},
	season_2 = {
		paint = MoonlitHarbor,
		drift = {
			colors = { rgb(226, 240, 248), rgb(120, 220, 210) },
			count = 20,
			x = 8,
			y = -10,
			sway = 20,
			size = 4,
		},
	},
}

-- Leaning stripes and dots in one colour.
local function plain(tint: Color3): (Paint.Canvas) -> ()
	return function(canvas)
		local deep = tint:Lerp(rgb(14, 10, 30), 0.82)
		local base = tint:Lerp(rgb(24, 16, 44), 0.58)
		Brush.sky(canvas, 0, Brush.H, { deep, base, base:Lerp(tint, 0.3) })
		local band, dots = Paint.pack(base:Lerp(tint, 0.22)), Paint.pack(base:Lerp(tint, 0.42))
		for y = 0, Brush.H - 1 do
			for x = 0, Brush.W - 1 do
				local along = (x + y // 2) % 190
				if along < 74 then
					Paint.set(canvas, x, y, if along > 20 and along < 32 then dots else band)
				elseif along < 124 and Paint.halftone(x, y, (124 - along) / 50 * 0.9, 8) then
					Paint.set(canvas, x, y, band)
				end
			end
		end
	end
end

local Scenes = {}

-- The kit tone nearest to a tint, for plates and marks.
function Scenes.tone(tint: { number }): string
	local hue = Theme.toColor(tint):ToHSV()
	local best, bestGap = "blue", math.huge
	for _, name in { "red", "gold", "green", "teal", "blue", "violet", "pink" } do
		local gap = math.abs(hue - (Theme.tone(name).base:ToHSV()))
		gap = math.min(gap, 1 - gap)
		if gap < bestGap then
			best, bestGap = name, gap
		end
	end
	return best
end

-- Fills the 960×540 canvas around `center` (in `parent`) and past its edges.
function Scenes.new(parent: Instance, id: string, tint: { number }, center: UDim2): Frame
	local color = rgb(tint[1], tint[2], tint[3])
	local scene: Scene = SCENES[id]
		or {
			paint = plain(color),
			drift = { colors = { color:Lerp(WHITE, 0.4) }, count = 24, x = 6, y = -24, sway = 18, size = 6 },
		}
	local root = Instance.new("Frame")
	root.Name = "Scene"
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.BackgroundColor3 = color:Lerp(rgb(20, 14, 40), 0.6)
	root.BorderSizePixel = 0
	root.Position = center
	root.Size = UDim2.fromOffset(Brush.W * 2, Brush.H * 2)
	root.ZIndex = 0

	local picture = Paint.picture("scene:" .. id, Brush.W, Brush.H, scene.paint)
	local image = Instance.new("ImageLabel")
	image.Name = "Picture"
	image.BackgroundTransparency = 1
	image.BorderSizePixel = 0
	image.ResampleMode = Enum.ResamplerMode.Pixelated
	image.Size = UDim2.fromScale(1, 1)
	if picture.content then
		image.ImageContent = picture.content
	end
	image.Parent = root

	local drift = scene.drift
	local bits: { Frame } = {}
	for i = 1, drift.count do
		local bit = Instance.new("Frame")
		bit.Name = "Bit"
		bit.BackgroundColor3 = drift.colors[i % #drift.colors + 1]
		bit.BackgroundTransparency = if drift.soft then 0.86 else 0.1
		bit.BorderSizePixel = 0
		local size = math.max(4, math.round(drift.size * (0.5 + i * 7 % 10 / 14) / 2) * 2)
		bit.Size = UDim2.fromOffset(size, if drift.size == 8 then size // 4 * 2 else size)
		bit.Parent = root
		bits[i] = bit
	end
	local wide, tall = Brush.W * 2, Brush.H * 2
	Motion.loop(root, function(t)
		for i, bit in bits do
			local speed = 0.6 + i * 13 % 10 / 11
			local x = (i * 283 + drift.x * speed * t + math.sin(t * 0.8 + i) * drift.sway) % wide
			local y = (i * 179 + drift.y * speed * t) % tall
			bit.Position = UDim2.fromOffset(math.floor(x / 2) * 2, math.floor(y / 2) * 2)
		end
	end)
	root.Parent = parent
	return root
end

return Scenes
