--!strict
-- Battle screen layout constants (852×480 reference canvas), colors and the
-- building blocks of the HUD. One art pixel is two canvas pixels everywhere, so
-- every size and position here is an even number.

local Lettering = require("./Lettering")
local Worlds = require("./Worlds")

local Theme = {}

Theme.CANVAS = Vector2.new(852, 480)
Theme.PIXEL = 2 -- canvas pixels per art pixel
Theme.GROUND_Y = 336 -- leaves room for the move bar

-- Distance from the centre on the narrowest screens; slot 1 stands closest to it. Slots 2 and 4 form a back row.
Theme.SLOT_X = { 110, 194, 278, 362 }
Theme.SLOT_DEPTH = { 0, -68, 0, -68 }

-- Combo-state positions relative to the target's home (x is away from attacker).
local STATE_OFFSET: { [string]: Vector2 } = {
	HIGH_FLOAT = Vector2.new(0, -120),
	LOW_FLOAT = Vector2.new(0, -60),
	KNOCKDOWN = Vector2.new(0, 0),
	KNOCKBACK = Vector2.new(110, 0),
}

local STATE_LABEL: { [string]: string } = {
	HIGH_FLOAT = "HIGH FLOAT",
	LOW_FLOAT = "LOW FLOAT",
	KNOCKDOWN = "KNOCKDOWN",
	KNOCKBACK = "KNOCKBACK",
}

local ELEMENT_COLOR: { [string]: Color3 } = {
	FIRE = Color3.fromRGB(232, 84, 60),
	WIND = Color3.fromRGB(86, 196, 110),
	WATER = Color3.fromRGB(70, 140, 230),
	LIGHT = Color3.fromRGB(240, 200, 80),
	DARK = Color3.fromRGB(150, 90, 200),
}

-- How each status looks and reads everywhere: chips, callouts, move text.
-- `buff` decides the chip colour. `order` keeps the scariest ones first.
export type StatusInfo = { label: string, color: Color3, buff: boolean, order: number }
local STATUS: { [string]: StatusInfo } = {
	-- Not a status: the chip that explains an enemy's passive.
	TRICK = { label = "Trick", color = Color3.fromRGB(255, 216, 79), buff = true, order = 0 },
	-- Nor is this: whom somebody with a `prey` passive hunts.
	PREY = { label = "Prey", color = Color3.fromRGB(255, 214, 92), buff = false, order = 0.5 },
	STUN = { label = "Stun", color = Color3.fromRGB(255, 220, 80), buff = false, order = 1 },
	CHARM = { label = "Charm", color = Color3.fromRGB(255, 130, 176), buff = false, order = 1.5 },
	FREEZE = { label = "Freeze", color = Color3.fromRGB(150, 220, 255), buff = false, order = 1.6 },
	SLEEP = { label = "Sleep", color = Color3.fromRGB(190, 170, 255), buff = false, order = 1.7 },
	SILENCE = { label = "Silence", color = Color3.fromRGB(235, 235, 250), buff = false, order = 2 },
	PROVOKE = { label = "Taunted", color = Color3.fromRGB(255, 120, 110), buff = false, order = 2.5 },
	MARK = { label = "Mark", color = Color3.fromRGB(255, 120, 90), buff = false, order = 2.7 },
	BURN = { label = "Burn", color = Color3.fromRGB(255, 130, 50), buff = false, order = 3 },
	POISON = { label = "Poison", color = Color3.fromRGB(200, 120, 250), buff = false, order = 4 },
	DEFENSE_DOWN = { label = "Defense Down", color = Color3.fromRGB(255, 110, 100), buff = false, order = 5 },
	ATTACK_DOWN = { label = "Attack Down", color = Color3.fromRGB(255, 110, 100), buff = false, order = 6 },
	SHIELD = { label = "Shield", color = Color3.fromRGB(130, 200, 255), buff = true, order = 7 },
	DODGE = { label = "Dodge", color = Color3.fromRGB(130, 200, 255), buff = true, order = 8 },
	COUNTERATTACK = { label = "Counterattack", color = Color3.fromRGB(255, 170, 80), buff = true, order = 9 },
	ATTACK_UP = { label = "Attack Up", color = Color3.fromRGB(120, 235, 130), buff = true, order = 10 },
	DEFENSE_UP = { label = "Defense Up", color = Color3.fromRGB(120, 235, 130), buff = true, order = 11 },
	SPEED_UP = { label = "Speed Up", color = Color3.fromRGB(120, 235, 130), buff = true, order = 11.5 },
	SPEED_DOWN = { label = "Slow", color = Color3.fromRGB(255, 110, 100), buff = false, order = 6.2 },
	REGEN = { label = "Regen", color = Color3.fromRGB(255, 150, 190), buff = true, order = 12 },
	TAUNT = { label = "Taunt", color = Color3.fromRGB(255, 120, 110), buff = true, order = 13 },
	GUARD = { label = "Guard", color = Color3.fromRGB(255, 220, 100), buff = true, order = 14 },
	BRACE = { label = "Brace", color = Color3.fromRGB(205, 214, 235), buff = true, order = 14.5 },
	LIFELINE = { label = "Lifeline", color = Color3.fromRGB(255, 120, 125), buff = true, order = 6.5 },
	TIDE = { label = "Operating Tide", color = Color3.fromRGB(70, 225, 225), buff = true, order = 14.7 },
}

-- Effect colours per unit: templates read these, so one template can look like
-- different characters' powers.
export type Style = { main: Color3, dark: Color3, burst: { Color3 } }
local BLACK_WOLF: Style = {
	main = Color3.fromRGB(255, 92, 48),
	dark = Color3.fromRGB(22, 14, 24),
	burst = { Color3.fromRGB(255, 200, 90), Color3.fromRGB(206, 32, 38), Color3.fromRGB(70, 66, 84) },
}
local YELLOW_FLASH: Style = {
	main = Color3.fromRGB(255, 214, 70),
	dark = Color3.fromRGB(90, 190, 255),
	burst = { Color3.fromRGB(255, 236, 140), Color3.fromRGB(255, 200, 50), Color3.new(1, 1, 1) },
}
local LIGHT_HAWK: Style = {
	main = Color3.fromRGB(255, 214, 92),
	dark = Color3.fromRGB(38, 78, 190),
	burst = { Color3.fromRGB(255, 240, 170), Color3.fromRGB(110, 165, 255), Color3.new(1, 1, 1) },
}
local OATH_KEEPER: Style = {
	main = Color3.fromRGB(176, 132, 255),
	dark = Color3.fromRGB(34, 24, 58),
	burst = { Color3.fromRGB(214, 190, 255), Color3.fromRGB(150, 90, 235), Color3.new(1, 1, 1) },
}
local JADE_EMPRESS: Style = {
	main = Color3.fromRGB(241, 71, 112),
	dark = Color3.fromRGB(86, 9, 29),
	burst = { Color3.fromRGB(255, 143, 169), Color3.fromRGB(244, 185, 41), Color3.new(1, 1, 1) },
}
local STYLES: { [string]: Style } = {
	yellow_flash = YELLOW_FLASH,
	lightning_avenger = {
		main = Color3.fromRGB(110, 170, 255),
		dark = Color3.fromRGB(24, 14, 36),
		burst = { Color3.fromRGB(190, 220, 255), Color3.fromRGB(110, 170, 255), Color3.new(1, 1, 1) },
	},
	orange_fox_ninja = {
		main = Color3.fromRGB(90, 190, 255),
		dark = Color3.fromRGB(255, 140, 40),
		burst = { Color3.fromRGB(150, 220, 255), Color3.new(1, 1, 1), Color3.fromRGB(255, 160, 60) },
	},
	crimson_crow = {
		main = Color3.fromRGB(192, 27, 56),
		dark = Color3.fromRGB(23, 19, 31),
		burst = { Color3.fromRGB(23, 19, 31), Color3.fromRGB(151, 19, 45), Color3.fromRGB(234, 37, 69) },
	},
	limitless_frost = {
		main = Color3.fromRGB(100, 200, 255),
		dark = Color3.fromRGB(110, 50, 200),
		burst = { Color3.fromRGB(190, 235, 255), Color3.fromRGB(80, 160, 255), Color3.new(1, 1, 1) },
	},
	shrine_tyrant = {
		main = Color3.fromRGB(244, 72, 86),
		dark = Color3.fromRGB(95, 16, 37),
		burst = { Color3.fromRGB(255, 197, 52), Color3.fromRGB(195, 36, 69), Color3.fromRGB(255, 240, 220) },
	},
	tidebreaker = {
		main = Color3.fromRGB(64, 184, 182),
		dark = Color3.fromRGB(195, 35, 34),
		burst = { Color3.fromRGB(255, 213, 92), Color3.fromRGB(64, 184, 182), Color3.new(1, 1, 1) },
	},
	black_wolf = BLACK_WOLF,
	awakened_wolf = BLACK_WOLF,
	light_hawk = LIGHT_HAWK,
	awakened_hawk = LIGHT_HAWK,
	oath_keeper = OATH_KEEPER,
	oathbound_keeper = OATH_KEEPER,
	jade_empress = JADE_EMPRESS,
	midnight_regent = {
		main = Color3.fromRGB(226, 38, 84),
		dark = Color3.fromRGB(46, 22, 62),
		burst = { Color3.fromRGB(245, 198, 80), Color3.fromRGB(150, 70, 200), Color3.fromRGB(255, 110, 140) },
	},
	blazing_fist = {
		main = Color3.fromRGB(255, 120, 0),
		dark = Color3.fromRGB(121, 8, 27),
		burst = { Color3.fromRGB(255, 216, 32), Color3.fromRGB(255, 65, 0), Color3.fromRGB(255, 255, 135) },
	},
	venom_sage = {
		main = Color3.fromRGB(165, 70, 235),
		dark = Color3.fromRGB(44, 22, 66),
		burst = { Color3.fromRGB(245, 239, 243), Color3.fromRGB(205, 130, 255), Color3.fromRGB(150, 240, 190) },
	},
	tide_surgeon = {
		main = Color3.fromRGB(45, 220, 225),
		dark = Color3.fromRGB(12, 70, 92),
		burst = { Color3.fromRGB(150, 245, 245), Color3.fromRGB(255, 110, 115), Color3.new(1, 1, 1) },
	},
	cherry_blossom_medic = {
		main = Color3.fromRGB(255, 130, 170),
		dark = Color3.fromRGB(110, 230, 160),
		burst = { Color3.fromRGB(255, 170, 200), Color3.fromRGB(255, 120, 160), Color3.fromRGB(255, 225, 235) },
	},
	spiky_gold_warrior = {
		main = Color3.fromRGB(255, 205, 70),
		dark = Color3.fromRGB(60, 140, 225),
		burst = { Color3.fromRGB(255, 235, 140), Color3.fromRGB(255, 180, 40), Color3.new(1, 1, 1) },
	},
	azure_slime_king = {
		main = Color3.fromRGB(90, 190, 255),
		dark = Color3.fromRGB(30, 50, 120),
		burst = { Color3.fromRGB(170, 230, 255), Color3.fromRGB(90, 190, 255), Color3.fromRGB(255, 225, 110) },
	},
	sand_gourd_guardian = {
		main = Color3.fromRGB(222, 180, 112),
		dark = Color3.fromRGB(120, 50, 40),
		burst = { Color3.fromRGB(245, 215, 160), Color3.fromRGB(200, 150, 85), Color3.fromRGB(150, 70, 50) },
	},
	shield_only_hero = {
		main = Color3.fromRGB(90, 210, 120),
		dark = Color3.fromRGB(200, 60, 30),
		burst = { Color3.fromRGB(255, 150, 60), Color3.fromRGB(90, 210, 120), Color3.fromRGB(255, 230, 150) },
	},
	drowsy_elf_mage = {
		main = Color3.fromRGB(130, 215, 235),
		dark = Color3.fromRGB(225, 195, 110),
		burst = { Color3.new(1, 1, 1), Color3.fromRGB(130, 215, 235), Color3.fromRGB(250, 225, 150) },
	},
	bargain_day_hero = {
		main = Color3.fromRGB(250, 200, 60),
		dark = Color3.fromRGB(215, 50, 45),
		burst = { Color3.fromRGB(255, 240, 190), Color3.fromRGB(250, 200, 60), Color3.new(1, 1, 1) },
	},
	butterfly_physician = {
		main = Color3.fromRGB(180, 110, 235),
		dark = Color3.fromRGB(60, 30, 90),
		burst = { Color3.fromRGB(210, 160, 255), Color3.fromRGB(120, 230, 190), Color3.new(1, 1, 1) },
	},
	copy_eye_sensei = {
		main = Color3.fromRGB(120, 175, 255),
		dark = Color3.fromRGB(45, 60, 95),
		burst = { Color3.fromRGB(200, 225, 255), Color3.fromRGB(120, 175, 255), Color3.fromRGB(235, 70, 70) },
	},
	one_boom_wizard = {
		main = Color3.fromRGB(255, 110, 50),
		dark = Color3.fromRGB(90, 20, 35),
		burst = { Color3.fromRGB(255, 220, 110), Color3.fromRGB(255, 110, 50), Color3.fromRGB(220, 40, 50) },
	},
	gentle_tin_giant = {
		main = Color3.fromRGB(150, 185, 225),
		dark = Color3.fromRGB(70, 80, 110),
		burst = { Color3.fromRGB(215, 230, 250), Color3.fromRGB(255, 190, 90), Color3.fromRGB(150, 185, 225) },
	},
	bamboo_muzzle_demon = {
		main = Color3.fromRGB(255, 110, 175),
		dark = Color3.fromRGB(75, 25, 60),
		burst = { Color3.fromRGB(255, 170, 210), Color3.fromRGB(255, 110, 175), Color3.fromRGB(130, 205, 95) },
	},
	hairpin_healer = {
		main = Color3.fromRGB(255, 170, 70),
		dark = Color3.fromRGB(85, 150, 245),
		burst = { Color3.fromRGB(255, 215, 140), Color3.fromRGB(150, 200, 255), Color3.new(1, 1, 1) },
	},
}

function Theme.style(defId: string, element: string): Style
	local color = ELEMENT_COLOR[element] or Color3.new(1, 1, 1)
	return STYLES[defId]
		or { main = color, dark = color:Lerp(Color3.new(), 0.6), burst = { color, Color3.new(1, 1, 1) } }
end

Theme.STATE_OFFSET = STATE_OFFSET
Theme.STATE_LABEL = STATE_LABEL
Theme.FONT = Lettering.FONT
Theme.ELEMENT_COLOR = ELEMENT_COLOR
Theme.STATUS = STATUS

local rgb = Color3.fromRGB

local function toRgb(color: { number }): Color3
	return rgb(color[1], color[2], color[3])
end
for _, world in Worlds do
	for id, style in world.styles or {} do
		local main, dark = toRgb(style.main), toRgb(style.dark)
		STYLES[id] = { main = main, dark = dark, burst = { main, main:Lerp(Color3.new(1, 1, 1), 0.6), dark } }
	end
end

Theme.TEXT = rgb(255, 255, 255)
Theme.OUTLINE = rgb(21, 10, 30)
Theme.DAMAGE = rgb(255, 255, 255)
Theme.CRIT = rgb(255, 216, 79)
Theme.GLANCE = rgb(183, 166, 200)
Theme.HEAL = rgb(127, 240, 140)
Theme.BURN = rgb(255, 150, 70)
Theme.POISON = rgb(200, 130, 250)
Theme.HP = rgb(79, 200, 95)
Theme.HP_ENEMY = rgb(238, 74, 85)
Theme.HP_MID = rgb(240, 180, 60)
Theme.HP_LOW = rgb(255, 80, 70)
Theme.SHIELD = rgb(86, 182, 255)
Theme.EMPTY = rgb(58, 20, 40)
Theme.TURN = rgb(240, 180, 70) -- turn bars, and a full one
Theme.TURN_FULL = rgb(255, 246, 170)
Theme.PANEL = rgb(47, 39, 88)
Theme.PANEL_LOW = rgb(37, 30, 72)
Theme.EDGE = rgb(138, 98, 216)
Theme.GOLD = rgb(255, 216, 79)
Theme.BUFF = rgb(22, 98, 104)
Theme.DEBUFF = rgb(130, 28, 58)
Theme.PINK = rgb(255, 80, 110)
Theme.MINT = rgb(74, 220, 192)
Theme.AURA = rgb(143, 240, 255) -- outline of the fighter whose turn it is

-- The colours of a panel: its rim, the lit edge of the rim, and a two-tone fill.
export type Skin = { rim: Color3, light: Color3, fill: Color3, low: Color3 }

local function skin(rim: Color3, light: Color3, fill: Color3, low: Color3): Skin
	return { rim = rim, light = light, fill = fill, low = low }
end

Theme.SKIN = {
	GOLD = skin(rgb(232, 168, 60), rgb(255, 228, 154), rgb(47, 42, 102), rgb(38, 33, 84)),
	PURPLE = skin(rgb(138, 98, 216), rgb(201, 173, 255), rgb(106, 69, 184), rgb(86, 54, 156)),
	BLUE = skin(rgb(74, 155, 232), rgb(168, 220, 255), rgb(53, 120, 196), rgb(42, 98, 166)),
	GREEN = skin(rgb(79, 192, 106), rgb(164, 242, 154), rgb(54, 154, 82), rgb(42, 126, 68)),
	ORANGE = skin(rgb(216, 118, 60), rgb(255, 192, 138), rgb(184, 90, 42), rgb(154, 70, 34)),
	RED = skin(rgb(216, 74, 82), rgb(255, 159, 149), rgb(176, 50, 63), rgb(142, 38, 54)),
	OFF = skin(rgb(104, 94, 130), rgb(160, 150, 188), rgb(70, 62, 96), rgb(56, 49, 80)),
}

-- A dark panel with a coloured rim, for move cards and tooltips.
function Theme.panelSkin(color: Color3): Skin
	return skin(color:Lerp(Color3.new(), 0.28), color, Theme.PANEL, Theme.PANEL_LOW)
end

function Theme.selectedSkin(color: Color3): Skin
	return skin(color:Lerp(Color3.new(), 0.15), color, rgb(90, 36, 80), rgb(70, 28, 66))
end

-- The colour of each part of a kit.
Theme.MOVE = {
	ATTACK = rgb(255, 119, 105),
	SKILL = rgb(98, 204, 255),
	ULT = Theme.GOLD,
	CHASE = Theme.MINT,
	PASSIVE = rgb(199, 155, 255),
} :: { [string]: Color3 }

-- A name as the battle calls it out: "BEHIND ME!". Some names end with their own mark.
function Theme.shout(name: string): string
	return string.upper(name) .. (if string.find(name, "[!?.]$") then "" else "!")
end

-- `TextSize` picks a whole number of steps (see Lettering): up to 22 is 1, up to 37 is 2.
function Theme.label(parent: Instance, props: { [string]: any }): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.TextColor3 = Theme.TEXT
	label.TextStrokeTransparency = 0
	label.TextSize = 15
	label.TextScaled = false
	for k, v in props do
		(label :: any)[k] = v
	end
	label.Parent = parent
	Lettering.attach(label)
	return label
end

function Theme.frame(parent: Instance, props: { [string]: any }): Frame
	local frame = Instance.new("Frame")
	frame.BorderSizePixel = 0
	for k, v in props do
		(frame :: any)[k] = v
	end
	frame.Parent = parent
	return frame
end

-- A frame that covers the whole screen from inside the canvas, whatever the screen's shape.
function Theme.cover(parent: Instance, props: { [string]: any }): Frame
	local frame = Theme.frame(parent, props)
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromScale(9, 9)
	return frame
end

export type Plaque = {
	root: Frame,
	glow: Frame, -- bright outer edge, shown on the selected card
	rim: Frame,
	lights: { Frame },
	fill: Frame,
	low: Frame,
}

-- A chunky pixel panel: dark outline with cut corners, coloured rim, two-tone fill.
function Theme.plaque(parent: Instance, props: { [string]: any }, colors: Skin): Plaque
	local root = Theme.frame(parent, props)
	root.BackgroundTransparency = 1
	local function part(x: number, y: number, w: number, h: number, color: Color3): Frame
		return Theme.frame(root, {
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.new(1, -w, 1, -h),
			BackgroundColor3 = color,
			ZIndex = 0,
		})
	end
	local glow = part(-2, -2, -4, -4, rgb(255, 228, 154))
	glow.Visible = false
	part(2, 0, 4, 0, Theme.OUTLINE)
	part(0, 2, 0, 4, Theme.OUTLINE)
	local rim = part(2, 2, 4, 6, colors.rim)
	local top = part(2, 2, 4, 0, colors.light)
	top.Size = UDim2.new(1, -4, 0, 2)
	local left = part(2, 2, 0, 6, colors.light)
	left.Size = UDim2.new(0, 2, 1, -6)
	local fill = part(4, 4, 8, 10, colors.fill)
	local low = part(4, 0, 8, 0, colors.low)
	low.Position = UDim2.new(0, 4, 0.5, 0)
	low.Size = UDim2.new(1, -8, 0.5, -6)
	return { root = root, glow = glow, rim = rim, lights = { top, left }, fill = fill, low = low }
end

function Theme.paint(plaque: Plaque, colors: Skin)
	plaque.rim.BackgroundColor3 = colors.rim
	for _, light in plaque.lights do
		light.BackgroundColor3 = colors.light
	end
	plaque.fill.BackgroundColor3 = colors.fill
	plaque.low.BackgroundColor3 = colors.low
end

-- A small framed square for portraits and icons: dark outline, coloured edge, fill.
-- Returns the inside, the edge and the whole tile.
function Theme.tile(parent: Instance, props: { [string]: any }, edge: Color3, fill: Color3): (Frame, Frame, Frame)
	local outside = Theme.frame(parent, props)
	outside.BackgroundColor3 = Theme.OUTLINE
	local rim = Theme.frame(outside, {
		Position = UDim2.fromOffset(2, 2),
		Size = UDim2.new(1, -4, 1, -4),
		BackgroundColor3 = edge,
	})
	local inside = Theme.frame(rim, {
		Position = UDim2.fromOffset(2, 2),
		Size = UDim2.new(1, -4, 1, -4),
		BackgroundColor3 = fill,
	})
	return inside, rim, outside
end

export type Button = { hit: TextButton, plaque: Plaque, label: TextLabel }

-- A panel to press. `reach` adds invisible height below it, so fingers don't miss.
function Theme.button(parent: Instance, text: string, props: { [string]: any }, colors: Skin, reach: number?): Button
	local hit = Instance.new("TextButton")
	hit.BackgroundTransparency = 1
	hit.AutoButtonColor = false
	hit.Text = ""
	for k, v in props do
		(hit :: any)[k] = v
	end
	hit.Size += UDim2.fromOffset(0, reach or 0)
	local plaque = Theme.plaque(hit, { Name = "Face", Size = UDim2.new(1, 0, 1, -(reach or 0)) }, colors)
	local label = Theme.label(plaque.root, { Size = UDim2.new(1, 0, 1, -2), Text = text })
	-- Sinks a pixel while held.
	local function press(down: boolean)
		plaque.root.Position = UDim2.fromOffset(0, if down then 2 else 0)
	end
	hit.MouseButton1Down:Connect(function()
		press(true)
	end)
	hit.MouseButton1Up:Connect(function()
		press(false)
	end)
	hit.MouseLeave:Connect(function()
		press(false)
	end)
	hit.Parent = parent
	return { hit = hit, plaque = plaque, label = label }
end

return Theme
