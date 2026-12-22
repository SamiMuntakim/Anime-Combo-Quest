--!strict
-- Battle screen layout constants (960×540 reference canvas) and colors.

local Theme = {}

Theme.CANVAS = Vector2.new(960, 540)
Theme.GROUND_Y = 386 -- leaves room for the move bar
Theme.FONT = Enum.Font.Arcade -- callouts, numbers, short words
Theme.FONT_BODY = Enum.Font.BuilderSansBold -- names and sentences

-- Slot 1 stands closest to the centre. Back slots sit a little higher for depth.
Theme.SLOT_X = { 401, 301, 201, 101 }
Theme.SLOT_DEPTH = { 0, -12, -24, -36 }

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
Theme.OUTLINE = Color3.fromRGB(12, 10, 31)
Theme.DAMAGE = Color3.fromRGB(255, 255, 255)
Theme.CRIT = Color3.fromRGB(255, 214, 64)
Theme.GLANCE = Color3.fromRGB(170, 170, 170)
Theme.HEAL = Color3.fromRGB(110, 240, 130)
Theme.BURN = Color3.fromRGB(255, 140, 60)
Theme.POISON = Color3.fromRGB(170, 110, 230)
Theme.HP = Color3.fromRGB(62, 242, 164)
Theme.HP_ENEMY = Color3.fromRGB(255, 62, 91)
Theme.HP_MID = Color3.fromRGB(245, 200, 60)
Theme.HP_LOW = Color3.fromRGB(255, 58, 74)
Theme.SHIELD = Color3.fromRGB(83, 184, 255)
Theme.PANEL = Color3.fromRGB(24, 21, 49)
Theme.PANEL_LIGHT = Color3.fromRGB(48, 44, 83)
Theme.EDGE = Color3.fromRGB(107, 99, 158)
Theme.GOLD = Color3.fromRGB(255, 222, 76)
Theme.BUFF = Color3.fromRGB(10, 114, 119)
Theme.DEBUFF = Color3.fromRGB(160, 32, 65)

Theme.PINK = Color3.fromRGB(255, 50, 100)
Theme.MINT = Color3.fromRGB(74, 252, 220)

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

-- A frame that covers the whole screen from inside the canvas, whatever the screen's shape.
function Theme.cover(parent: Instance, props: { [string]: any }): Frame
	local frame = Theme.frame(parent, props)
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromScale(9, 9)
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
	label.TextWrapped = props.TextWrapped ~= false
	label.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = max
	limit.MinTextSize = 6
	limit.Parent = label
	return label
end

-- Stepped cut at the end of a solid ribbon. Each row is an integer number of pixels.
function Theme.ribbon(parent: Instance, width: number, height: number, color: Color3): Frame
	local band =
		Theme.frame(parent, { Name = "Ribbon", Size = UDim2.fromOffset(width, height), BackgroundColor3 = color })
	for i = 0, 3 do
		Theme.frame(band, {
			Position = UDim2.fromOffset(width, i * height / 4),
			Size = UDim2.fromOffset((4 - i) * 3, height / 4),
			BackgroundColor3 = color,
		})
	end
	return band
end

-- A hard highlight and deep lower edge, also used on portrait tiles.
function Theme.bevel(parent: Instance)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.48, Color3.fromRGB(240, 239, 255)),
		ColorSequenceKeypoint.new(0.49, Color3.fromRGB(212, 208, 245)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(155, 150, 202)),
	})
	gradient.Parent = parent
end

return Theme
