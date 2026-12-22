--!strict
-- A health bar: segments every 100 HP, the shield stacked after the health, a
-- pale trail that shows what the last hit took, and the number on top.

local Clock = require("./Clock")
local Theme = require("./Theme")

local HealthBar = {}
HealthBar.__index = HealthBar

local TRAIL_HOLD = 0.35 -- seconds the lost chunk stays before it drains
local TRAIL_DRAIN = 0.35

export type HealthBar = typeof(setmetatable(
	{} :: {
		clock: Clock.Clock,
		root: Frame,
		fill: Frame,
		trail: Frame,
		shieldFill: Frame,
		ticks: Frame,
		label: TextLabel,
		edge: UIStroke,
		enemy: boolean,
		showMax: boolean,
		hp: number,
		shield: number,
		maxHp: number,
		span: number, -- HP the full width stands for: max HP, or more under a big shield
		trailHp: number,
		motion: Clock.Anim?,
	},
	HealthBar
))

local function gloss(frame: Frame)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.45, Color3.fromRGB(235, 235, 235)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(190, 190, 190)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 150, 150)),
	})
	gradient.Parent = frame
end

function HealthBar.new(
	clock: Clock.Clock,
	parent: Instance,
	enemy: boolean,
	showMax: boolean,
	props: { [string]: any }
): HealthBar
	local root = Theme.frame(parent, props)
	root.BackgroundColor3 = Color3.fromRGB(52, 20, 34)
	local edge = Theme.edge(root, Theme.OUTLINE, 2)
	local function layer(name: string, color: Color3, z: number): Frame
		return Theme.frame(root, { Name = name, Size = UDim2.fromScale(0, 1), BackgroundColor3 = color, ZIndex = z })
	end
	local trail = layer("Trail", Color3.fromRGB(255, 236, 190), 1)
	local fill = layer("Fill", Theme.HP, 2)
	local shieldFill = layer("Shield", Theme.SHIELD, 2)
	gloss(fill)
	gloss(shieldFill)
	local ticks =
		Theme.frame(root, { Name = "Ticks", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3 })
	local label = Theme.label(root, {
		Name = "Number",
		Size = UDim2.fromScale(1, 1),
		TextSize = 14,
		TextScaled = showMax,
		Text = "",
		ZIndex = 4,
	})
	if showMax then
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = 15
		limit.Parent = label
	end
	return setmetatable({
		clock = clock,
		root = root,
		fill = fill,
		trail = trail,
		shieldFill = shieldFill,
		ticks = ticks,
		label = label,
		edge = edge,
		enemy = enemy,
		showMax = showMax,
		hp = 0,
		shield = 0,
		maxHp = 0,
		span = 0,
		trailHp = 0,
		motion = nil :: Clock.Anim?,
	}, HealthBar)
end

local function color(self: HealthBar): Color3
	if self.enemy then
		return Theme.HP_ENEMY
	end
	local share = self.hp / self.maxHp
	return if share > 0.5 then Theme.HP elseif share > 0.25 then Theme.HP_MID else Theme.HP_LOW
end

local function drawTicks(self: HealthBar)
	self.ticks:ClearAllChildren()
	local step = 100
	for hp = step, math.ceil(self.span) - 1, step do
		Theme.frame(self.ticks, {
			Position = UDim2.fromScale(hp / self.span, 0),
			Size = UDim2.new(0, 1, 0.5, 0),
			BackgroundColor3 = Theme.OUTLINE,
			BackgroundTransparency = 0.35,
		})
	end
end

local function layout(self: HealthBar)
	local span = self.span
	self.fill.Size = UDim2.fromScale(self.hp / span, 1)
	self.trail.Size = UDim2.fromScale(math.min(self.trailHp / span, 1), 1)
	self.shieldFill.Position = UDim2.fromScale(self.hp / span, 0)
	self.shieldFill.Size = UDim2.fromScale(self.shield / span, 1)
end

-- Shows new values. `snap` skips the draining trail.
function HealthBar.set(self: HealthBar, hp: number, shield: number, maxHp: number, snap: boolean?)
	hp = math.clamp(hp, 0, maxHp)
	if hp == self.hp and shield == self.shield and maxHp == self.maxHp then
		return
	end
	local span = math.max(maxHp, hp + shield)
	local resized = span ~= self.span
	local before = if self.maxHp == 0 or snap then hp + shield else self.trailHp
	self.hp, self.shield, self.maxHp, self.span = hp, shield, maxHp, span
	if resized then
		drawTicks(self)
	end
	self.fill.BackgroundColor3 = color(self)
	self.label.Text = if self.showMax then `{hp} / {maxHp}{if shield > 0 then ` +{shield}` else ""}` else tostring(hp)
	self.edge.Color = if shield > 0 then Theme.SHIELD else Theme.OUTLINE

	local after = hp + shield
	if self.motion then
		self.motion.cancelled = true
		self.motion = nil
	end
	self.trailHp = math.max(before, after)
	layout(self)
	if before > after then
		local total = TRAIL_HOLD + TRAIL_DRAIN
		self.motion = self.clock:animate(total, "linear", function(a)
			local drained = math.clamp((a * total - TRAIL_HOLD) / TRAIL_DRAIN, 0, 1)
			self.trailHp = before + (after - before) * drained
			layout(self)
		end)
	end
end

return HealthBar
