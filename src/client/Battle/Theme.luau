--!strict
-- Battle screen layout constants (960×540 reference canvas) and colors.

local Theme = {}

Theme.CANVAS = Vector2.new(960, 540)
Theme.GROUND_Y = 430
Theme.FONT = Enum.Font.Arcade

-- Slot 1 stands closest to the centre. Back slots sit a little higher for depth.
Theme.SLOT_X = { 400, 315, 230, 145 }
Theme.SLOT_DEPTH = { 0, -14, -28, -42 }

-- Combo-state positions relative to the target's home (x is away from attacker).
local STATE_OFFSET: { [string]: Vector2 } = {
	HIGH_FLOAT = Vector2.new(0, -170),
	LOW_FLOAT = Vector2.new(0, -70),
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

local STATUS_SHORT: { [string]: string } = {
	BURN = "BRN",
	POISON = "PSN",
	STUN = "STN",
	SILENCE = "SIL",
	ATTACK_DOWN = "ATK-",
	DEFENSE_DOWN = "DEF-",
	SHIELD = "SHD",
	ATTACK_UP = "ATK+",
	DEFENSE_UP = "DEF+",
	REGEN = "RGN",
	COUNTERATTACK = "CTR",
	TAUNT = "TNT",
	GUARD = "GRD",
}

Theme.STATE_OFFSET = STATE_OFFSET
Theme.STATE_LABEL = STATE_LABEL
Theme.ELEMENT_COLOR = ELEMENT_COLOR
Theme.STATUS_SHORT = STATUS_SHORT

Theme.TEXT = Color3.fromRGB(255, 255, 255)
Theme.OUTLINE = Color3.fromRGB(20, 16, 30)
Theme.DAMAGE = Color3.fromRGB(255, 255, 255)
Theme.CRIT = Color3.fromRGB(255, 214, 64)
Theme.GLANCE = Color3.fromRGB(170, 170, 170)
Theme.HEAL = Color3.fromRGB(110, 240, 130)
Theme.BURN = Color3.fromRGB(255, 140, 60)
Theme.POISON = Color3.fromRGB(170, 110, 230)
Theme.HP = Color3.fromRGB(90, 220, 110)
Theme.HP_ENEMY = Color3.fromRGB(235, 80, 80)
Theme.SHIELD = Color3.fromRGB(150, 210, 255)

function Theme.label(parent: Instance, props: { [string]: any }): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = Theme.FONT
	label.TextColor3 = Theme.TEXT
	label.TextStrokeColor3 = Theme.OUTLINE
	label.TextStrokeTransparency = 0
	label.TextScaled = false
	for k, v in props do
		(label :: any)[k] = v
	end
	label.Parent = parent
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

return Theme
