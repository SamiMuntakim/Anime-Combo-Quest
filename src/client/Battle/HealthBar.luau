--!strict
-- A health bar: the shield stacked after the health, a pale trail that shows what
-- the last hit took, and the number on top. Lengths snap to whole art pixels.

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
		width: number, -- of the inside, in canvas pixels
		label: TextLabel,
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

-- A lit top line and a darker foot, in tints of whatever colour the bar has.
local function shade(bar: Frame)
	local function row(y: UDim, height: number, color: Color3, transparency: number)
		Theme.frame(bar, {
			Position = UDim2.new(UDim.new(0, 0), y),
			Size = UDim2.new(1, 0, 0, height),
			BackgroundColor3 = color,
			BackgroundTransparency = transparency,
		})
	end
	row(UDim.new(0, 0), 2, Color3.new(1, 1, 1), 0.5)
	row(UDim.new(1, -4), 4, Color3.new(), 0.72)
end

function HealthBar.new(
	clock: Clock.Clock,
	parent: Instance,
	enemy: boolean,
	showMax: boolean,
	props: { [string]: any }
): HealthBar
	-- The root is the dark outline; it turns blue while a shield is up.
	local root = Theme.frame(parent, props)
	root.BackgroundColor3 = Theme.OUTLINE
	local inside = Theme.frame(root, {
		Position = UDim2.fromOffset(2, 2),
		Size = UDim2.new(1, -4, 1, -4),
		BackgroundColor3 = Theme.EMPTY,
	})
	local function layer(name: string, color: Color3, z: number): Frame
		return Theme.frame(inside, { Name = name, Size = UDim2.fromScale(0, 1), BackgroundColor3 = color, ZIndex = z })
	end
	local trail = layer("Trail", Color3.fromRGB(255, 240, 200), 1)
	local fill = layer("Fill", Theme.HP, 2)
	local shieldFill = layer("Shield", Theme.SHIELD, 2)
	shade(fill)
	shade(shieldFill)
	local label = Theme.label(inside, {
		Name = "Number",
		Size = UDim2.fromScale(1, 1),
		Text = "",
		ZIndex = 4,
	})
	return setmetatable({
		clock = clock,
		root = root,
		fill = fill,
		trail = trail,
		shieldFill = shieldFill,
		width = root.Size.X.Offset - 4,
		label = label,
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

local function layout(self: HealthBar)
	local function length(amount: number): number
		return math.floor(math.min(amount / self.span, 1) * self.width / 2 + 0.5) * 2
	end
	-- Never looks empty while the unit is standing.
	local health = if self.hp > 0 then math.max(2, length(self.hp)) else 0
	self.fill.Size = UDim2.new(0, health, 1, 0)
	self.fill.Visible = health > 0
	self.trail.Size = UDim2.new(0, length(self.trailHp), 1, 0)
	self.shieldFill.Position = UDim2.fromOffset(health, 0)
	self.shieldFill.Size = UDim2.new(0, length(self.shield), 1, 0)
	self.shieldFill.Visible = self.shield > 0
end

-- Shows new values. `snap` skips the draining trail.
function HealthBar.set(self: HealthBar, hp: number, shield: number, maxHp: number, snap: boolean?)
	hp = math.clamp(hp, 0, maxHp)
	if hp == self.hp and shield == self.shield and maxHp == self.maxHp then
		return
	end
	local span = math.max(maxHp, hp + shield)
	local before = if self.maxHp == 0 or snap then hp + shield else self.trailHp
	self.hp, self.shield, self.maxHp, self.span = hp, shield, maxHp, span
	self.fill.BackgroundColor3 = color(self)
	self.label.Text = if not self.showMax then tostring(hp) elseif shield > 0 then `{hp} +{shield}` else `{hp}/{maxHp}`
	self.root.BackgroundColor3 = if shield > 0 then Theme.SHIELD else Theme.OUTLINE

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
