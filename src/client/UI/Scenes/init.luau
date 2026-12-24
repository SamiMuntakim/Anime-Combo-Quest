--!strict
-- Painted places for events and seasons, so each one feels like somewhere new.
-- An id without its own painting gets a plain one in its tint, so new content
-- works from data alone.

local AuroraStation = require("@self/AuroraStation")
local Brush = require("@self/Brush")
local CampfireTales = require("@self/CampfireTales")
local ClockworkRelay = require("@self/ClockworkRelay")
local CloudGarden = require("@self/CloudGarden")
local DesertComets = require("@self/DesertComets")
local GhostLibrary = require("@self/GhostLibrary")
local InsertCoin = require("@self/InsertCoin")
local KiteRace = require("@self/KiteRace")
local MapleExpress = require("@self/MapleExpress")
local Masquerade = require("@self/Masquerade")
local MoonlitHarbor = require("@self/MoonlitHarbor")
local Motion = require("./Motion")
local NoodleWar = require("@self/NoodleWar")
local Paint = require("./Paint")
local PaperParade = require("@self/PaperParade")
local PillowFort = require("@self/PillowFort")
local RooftopNeon = require("@self/RooftopNeon")
local SnowLanterns = require("@self/SnowLanterns")
local SplashSummit = require("@self/SplashSummit")
local Theme = require("./Theme")
local ThunderPeak = require("@self/ThunderPeak")
local UpsideDown = require("@self/UpsideDown")

local rgb = Color3.fromRGB

-- Bits that drift across the scene. Speeds are canvas pixels per second.
type Drift = { colors: { Color3 }, count: number, x: number, y: number, sway: number, size: number, soft: boolean? }
type Scene = { paint: (Paint.Canvas) -> (), drift: Drift }

local WHITE = Color3.new(1, 1, 1)

local SCENES: { [string]: Scene } = {
	snow_lanterns_2027 = {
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
	kite_race_2027 = {
		paint = KiteRace,
		-- Blossom on a strong wind.
		drift = {
			colors = { rgb(255, 255, 255), rgb(255, 180, 200) },
			count = 26,
			x = -120,
			y = 14,
			sway = 30,
			size = 6,
		},
	},
	pillow_fort_2027 = {
		paint = PillowFort,
		-- Feathers.
		drift = {
			colors = { rgb(255, 255, 255), rgb(240, 226, 255) },
			count = 30,
			x = 6,
			y = 16,
			sway = 34,
			size = 8,
		},
	},
	splash_summit_2027 = {
		paint = SplashSummit,
		-- Spray.
		drift = {
			colors = { rgb(255, 255, 255), rgb(190, 244, 250) },
			count = 34,
			x = 14,
			y = -30,
			sway = 18,
			size = 6,
		},
	},
	campfire_tales_2027 = {
		paint = CampfireTales,
		-- Sparks.
		drift = {
			colors = { rgb(255, 180, 80), rgb(255, 226, 130) },
			count = 26,
			x = 6,
			y = -46,
			sway = 20,
			size = 4,
		},
	},
	insert_coin_2027 = {
		paint = InsertCoin,
		-- Loose pixels.
		drift = {
			colors = { rgb(255, 96, 200), rgb(90, 230, 255), rgb(120, 245, 140) },
			count = 20,
			x = 0,
			y = -20,
			sway = 0,
			size = 6,
		},
	},
	paper_parade_2027 = {
		paint = PaperParade,
		-- Paper confetti.
		drift = {
			colors = { rgb(255, 253, 246), rgb(244, 120, 110), rgb(255, 214, 110) },
			count = 34,
			x = -20,
			y = 38,
			sway = 26,
			size = 8,
		},
	},
	masquerade_2027 = {
		paint = Masquerade,
		-- Fog.
		drift = {
			colors = { rgb(240, 226, 255) },
			count = 16,
			x = 20,
			y = -4,
			sway = 30,
			size = 28,
			soft = true,
		},
	},
	clockwork_relay_2027 = {
		paint = ClockworkRelay,
		-- Dust in the light.
		drift = {
			colors = { rgb(255, 226, 150), rgb(255, 200, 110) },
			count = 30,
			x = 4,
			y = -8,
			sway = 16,
			size = 4,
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
	season_3 = {
		paint = CloudGarden,
		-- Petals.
		drift = {
			colors = { rgb(255, 190, 214), rgb(255, 255, 255) },
			count = 30,
			x = -26,
			y = 24,
			sway = 24,
			size = 6,
		},
	},
	season_4 = {
		paint = DesertComets,
		-- Sand.
		drift = {
			colors = { rgb(255, 214, 150), rgb(255, 240, 206) },
			count = 26,
			x = 34,
			y = -6,
			sway = 12,
			size = 4,
		},
	},
	season_5 = {
		paint = ThunderPeak,
		-- Rain.
		drift = {
			colors = { rgb(178, 190, 244) },
			count = 44,
			x = -60,
			y = 330,
			sway = 0,
			size = 4,
		},
	},
	season_6 = {
		paint = MapleExpress,
		-- Leaves.
		drift = {
			colors = { rgb(240, 96, 60), rgb(255, 176, 76), rgb(206, 52, 60) },
			count = 32,
			x = -34,
			y = 34,
			sway = 30,
			size = 8,
		},
	},
	season_7 = {
		paint = GhostLibrary,
		-- Dust that glows.
		drift = {
			colors = { rgb(186, 250, 224), rgb(255, 236, 170) },
			count = 22,
			x = 4,
			y = -10,
			sway = 26,
			size = 4,
		},
	},
	season_8 = {
		paint = AuroraStation,
		-- Snow.
		drift = {
			colors = { rgb(255, 255, 255), rgb(214, 236, 255) },
			count = 44,
			x = -10,
			y = 32,
			sway = 18,
			size = 6,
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
