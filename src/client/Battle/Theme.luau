--!strict
-- Battle screen layout constants (960×540 reference canvas) and colors.

local Theme = {}

Theme.CANVAS = Vector2.new(960, 540)
Theme.GROUND_Y = 400 -- leaves room for the move bar
Theme.FONT = Enum.Font.Arcade -- callouts, numbers, short words
Theme.FONT_BODY = Enum.Font.BuilderSansBold -- names and sentences

-- Slot 1 stands closest to the centre. Back slots sit a little higher for depth.
Theme.SLOT_X = { 400, 315, 230, 145 }
Theme.SLOT_DEPTH = { 0, -14, -28, -42 }

-- Combo-state positions relative to the target's home (x is away from attacker).
local STATE_OFFSET: { [string]: Vector2 } = {
	HIGH_FLOAT = Vector2.new(0, -140),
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

-- How each status looks and reads everywhere: chips, callouts, move text.
-- `buff` decides the chip colour. `order` keeps the scariest ones first.
export type StatusInfo = { label: string, color: Color3, buff: boolean, order: number }
local STATUS: { [string]: StatusInfo } = {
	STUN = { label = "Stun", color = Color3.fromRGB(255, 220, 80), buff = false, order = 1 },
	SILENCE = { label = "Silence", color = Color3.fromRGB(235, 235, 250), buff = false, order = 2 },
	BURN = { label = "Burn", color = Color3.fromRGB(255, 130, 50), buff = false, order = 3 },
	POISON = { label = "Poison", color = Color3.fromRGB(200, 120, 250), buff = false, order = 4 },
	DEFENSE_DOWN = { label = "Defense Down", color = Color3.fromRGB(255, 110, 100), buff = false, order = 5 },
	ATTACK_DOWN = { label = "Attack Down", color = Color3.fromRGB(255, 110, 100), buff = false, order = 6 },
	SHIELD = { label = "Shield", color = Color3.fromRGB(130, 200, 255), buff = true, order = 7 },
	DODGE = { label = "Dodge", color = Color3.fromRGB(130, 200, 255), buff = true, order = 8 },
	COUNTERATTACK = { label = "Counterattack", color = Color3.fromRGB(255, 170, 80), buff = true, order = 9 },
	ATTACK_UP = { label = "Attack Up", color = Color3.fromRGB(120, 235, 130), buff = true, order = 10 },
	DEFENSE_UP = { label = "Defense Up", color = Color3.fromRGB(120, 235, 130), buff = true, order = 11 },
	REGEN = { label = "Regen", color = Color3.fromRGB(255, 150, 190), buff = true, order = 12 },
	TAUNT = { label = "Taunt", color = Color3.fromRGB(255, 120, 110), buff = true, order = 13 },
	GUARD = { label = "Guard", color = Color3.fromRGB(255, 220, 100), buff = true, order = 14 },
}

-- Effect colours per unit: templates read these, so one template can look like
-- different characters' powers.
export type Style = { main: Color3, dark: Color3, burst: { Color3 } }
local STYLES: { [string]: Style } = {
	yellow_flash = {
		main = Color3.fromRGB(255, 214, 70),
		dark = Color3.fromRGB(90, 190, 255),
		burst = { Color3.fromRGB(255, 236, 140), Color3.fromRGB(255, 200, 50), Color3.new(1, 1, 1) },
	},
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
	cherry_blossom_medic = {
		main = Color3.fromRGB(255, 130, 170),
		dark = Color3.fromRGB(110, 230, 160),
		burst = { Color3.fromRGB(255, 170, 200), Color3.fromRGB(255, 120, 160), Color3.fromRGB(255, 225, 235) },
	},
}

function Theme.style(defId: string, element: string): Style
	local color = ELEMENT_COLOR[element] or Color3.new(1, 1, 1)
	return STYLES[defId]
		or { main = color, dark = color:Lerp(Color3.new(), 0.6), burst = { color, Color3.new(1, 1, 1) } }
end

Theme.STATE_OFFSET = STATE_OFFSET
Theme.STATE_LABEL = STATE_LABEL
Theme.ELEMENT_COLOR = ELEMENT_COLOR
Theme.STATUS = STATUS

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
Theme.HP_MID = Color3.fromRGB(245, 200, 60)
Theme.HP_LOW = Color3.fromRGB(255, 110, 50)
Theme.SHIELD = Color3.fromRGB(150, 210, 255)
Theme.PANEL = Color3.fromRGB(28, 24, 44)
Theme.PANEL_LIGHT = Color3.fromRGB(50, 44, 76)
Theme.EDGE = Color3.fromRGB(92, 82, 130)
Theme.GOLD = Color3.fromRGB(255, 214, 110)
Theme.BUFF = Color3.fromRGB(28, 92, 100)
Theme.DEBUFF = Color3.fromRGB(122, 30, 48)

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

-- A hard-edged border drawn outside `parent`.
function Theme.edge(parent: Instance, color: Color3, thickness: number): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.LineJoinMode = Enum.LineJoinMode.Miter
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Parent = parent
	return stroke
end

-- Text that shrinks (and wraps) to fit its box, never above TextSize `max`.
function Theme.fitLabel(parent: Instance, max: number, props: { [string]: any }): TextLabel
	local label = Theme.label(parent, props)
	label.Font = Theme.FONT_BODY
	label.TextWrapped = true
	label.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = max
	limit.MinTextSize = 6
	limit.Parent = label
	return label
end

return Theme
