--!strict
-- Short-lived effects: damage numbers, impact sparks, shockwave rings,
-- projectiles, cut-in banners and callouts. Placeholder shapes for now; the
-- pixel VFX library replaces the visuals later, not the calls.

local Clock = require("./Clock")
local Theme = require("./Theme")

local Fx = {}
Fx.__index = Fx

export type Fx = typeof(setmetatable(
	{} :: {
		clock: Clock.Clock,
		layer: Frame,
		hud: Frame,
		labels: number,
	},
	Fx
))

local MAX_LABELS = 12 -- low-end cap on simultaneous floating numbers

function Fx.new(clock: Clock.Clock, layer: Frame, hud: Frame): Fx
	return setmetatable({ clock = clock, layer = layer, hud = hud, labels = 0 }, Fx)
end

local function fadeOut(clock: Clock.Clock, inst: GuiObject, duration: number, rise: number?)
	local start = inst.Position
	clock:animate(duration, "outQuad", function(a)
		if rise then
			inst.Position = start + UDim2.fromOffset(0, -rise * a)
		end
		if inst:IsA("TextLabel") then
			inst.TextTransparency = math.max(0, (a - 0.6) / 0.4)
			inst.TextStrokeTransparency = inst.TextTransparency
		else
			inst.BackgroundTransparency = 0.2 + 0.8 * a
		end
		if a >= 1 then
			inst:Destroy()
		end
	end)
end

export type NumberKind = "damage" | "crit" | "glance" | "heal" | "burn" | "poison"

function Fx.number(self: Fx, pos: Vector2, amount: number, kind: NumberKind)
	if self.labels >= MAX_LABELS then
		return
	end
	self.labels += 1
	local color = ({
		damage = Theme.DAMAGE,
		crit = Theme.CRIT,
		glance = Theme.GLANCE,
		heal = Theme.HEAL,
		burn = Theme.BURN,
		poison = Theme.POISON,
	})[kind]
	local jitter = (amount * 7919) % 30 - 15 -- deterministic spread so stacked numbers don't overlap
	local label = Theme.label(self.layer, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromOffset(pos.X + jitter, pos.Y),
		Size = UDim2.fromOffset(120, 30),
		Text = (if kind == "heal" then "+" else "") .. tostring(amount) .. (if kind == "crit" then "!" else ""),
		TextSize = if kind == "crit" then 30 else 22,
		TextColor3 = color,
		ZIndex = 5,
	})
	fadeOut(self.clock, label, 0.7, 50)
	self.clock:animate(0.7, "linear", function(a)
		if a >= 1 then
			self.labels -= 1
		end
	end)
end

function Fx.spark(self: Fx, pos: Vector2, color: Color3, size: number?)
	local s = size or 26
	local spark = Theme.frame(self.layer, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(pos.X, pos.Y),
		Size = UDim2.fromOffset(s, s),
		Rotation = 45,
		BackgroundColor3 = color,
	})
	self.clock:animate(0.14, "outQuad", function(a)
		spark.Size = UDim2.fromOffset(s * (1 + a), s * (1 + a))
		spark.BackgroundTransparency = a
		if a >= 1 then
			spark:Destroy()
		end
	end)
end

function Fx.ring(self: Fx, pos: Vector2, color: Color3, radius: number, duration: number)
	local ring = Theme.frame(self.layer, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(pos.X, pos.Y),
		BackgroundTransparency = 1,
	})
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = ring
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 5
	stroke.Color = color
	stroke.Parent = ring
	self.clock:animate(duration, "outQuad", function(a)
		local r = radius * a
		ring.Size = UDim2.fromOffset(r * 2, r * 0.7)
		stroke.Transparency = a
		if a >= 1 then
			ring:Destroy()
		end
	end)
end

function Fx.projectile(self: Fx, from: Vector2, to: Vector2, color: Color3, duration: number): Clock.Anim
	local bolt = Theme.frame(self.layer, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(18, 8),
		BackgroundColor3 = color,
	})
	return self.clock:animate(duration, "linear", function(a)
		local p = from:Lerp(to, a)
		bolt.Position = UDim2.fromOffset(p.X, p.Y)
		if a >= 1 then
			bolt:Destroy()
		end
	end)
end

-- A short ghost of the unit's colour left behind when dashing.
function Fx.afterimage(self: Fx, pos: Vector2, color: Color3)
	local ghost = Theme.frame(self.layer, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromOffset(pos.X, pos.Y),
		Size = UDim2.fromOffset(44, 96),
		BackgroundColor3 = color,
		BackgroundTransparency = 0.5,
	})
	self.clock:animate(0.18, "linear", function(a)
		ghost.BackgroundTransparency = 0.5 + 0.5 * a
		if a >= 1 then
			ghost:Destroy()
		end
	end)
end

function Fx.callout(self: Fx, pos: Vector2, text: string, color: Color3?)
	local label = Theme.label(self.layer, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromOffset(pos.X, pos.Y),
		Size = UDim2.fromOffset(220, 20),
		Text = text,
		TextSize = 16,
		TextColor3 = color or Theme.TEXT,
		ZIndex = 6,
	})
	fadeOut(self.clock, label, 0.9, 20)
end

-- Ult cut-in: a coloured band sweeping across the screen with the move name.
function Fx.cutIn(self: Fx, text: string, color: Color3, duration: number): Clock.Anim
	local band = Theme.frame(self.hud, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(480, 250),
		Size = UDim2.fromOffset(960, 70),
		BackgroundColor3 = color,
		ZIndex = 50,
	})
	local label = Theme.label(band, {
		Size = UDim2.fromScale(1, 1),
		Text = text,
		TextSize = 40,
		ZIndex = 51,
	})
	return self.clock:animate(duration, "linear", function(a)
		local slide = if a < 0.2 then (1 - a / 0.2) else if a > 0.8 then -((a - 0.8) / 0.2) else 0
		band.Position = UDim2.fromOffset(480 + slide * 960, 250)
		label.Position = UDim2.fromOffset(-slide * 80, 0)
		if a >= 1 then
			band:Destroy()
		end
	end)
end

return Fx
