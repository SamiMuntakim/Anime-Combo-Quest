--!strict
-- Short-lived effects: damage numbers, impact sparks, shockwave rings,
-- projectiles, cut-in banners and callouts. Placeholder shapes for now; the
-- pixel VFX library replaces the visuals later, not the calls.

local Clock = require("./Clock")
local MoveClip = require("./MoveClip")
local MoveStaging = require("./MoveStaging")
local Sprites = require("./Sprites")
local Theme = require("./Theme")

local Fx = {}
Fx.__index = Fx

export type Fx = typeof(setmetatable(
	{} :: {
		clock: Clock.Clock,
		layer: Frame,
		hud: Frame,
		labels: number,
		stack: number,
	},
	Fx
))

local MAX_LABELS = 12 -- low-end cap on simultaneous floating numbers

function Fx.new(clock: Clock.Clock, layer: Frame, hud: Frame): Fx
	return setmetatable({ clock = clock, layer = layer, hud = hud, labels = 0, stack = 0 }, Fx)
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
	-- Consecutive numbers fan out in a zig-zag so rapid hits stay readable.
	self.stack = (self.stack + 1) % 5
	local jitter = (if self.stack % 2 == 0 then -1 else 1) * (14 + self.stack * 9)
	local lift = self.stack * 15
	local label = Theme.label(self.layer, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromOffset(pos.X + jitter, pos.Y - lift),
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

-- Plays a clip's effect sprites, attached to the unit. Looping effects follow
-- the hand or blade frame by frame; one-shots stay where they started. Effects
-- placed on TARGETS play on the ground under each target. Everything stops if
-- the unit's clip is interrupted.
function Fx.attach(
	self: Fx,
	actor: any,
	clip: MoveClip.Clip,
	targets: { any },
	placements: { [string]: MoveStaging.EffectPlacement }
)
	local sheet: Sprites.Sheet = actor.sprite
	local scale = sheet.displaySize / sheet.cell
	for _, event in clip.events do
		local anim = sheet.effects[event.effect]
		local placement: MoveStaging.EffectPlacement = placements[event.effect] or {}
		local offset = placement.offset or Vector2.zero
		local onTargets = placement.at == "TARGETS"
		local from = MoveClip.frameStart(clip, event.first)
		local to = MoveClip.frameStart(clip, event.last + 1)

		local labels: { ImageLabel } = {}
		for i = 1, if onTargets then #targets else 1 do
			local label = Instance.new("ImageLabel")
			label.Name = event.effect
			label.AnchorPoint = Vector2.new(0.5, 0.5)
			label.BackgroundTransparency = 1
			label.ImageContent = sheet.effectContent
			label.ResampleMode = Enum.ResamplerMode.Pixelated
			label.Size = UDim2.fromOffset(sheet.displaySize, sheet.displaySize)
			label.Visible = false
			label.ZIndex = 5
			label.Parent = self.layer
			labels[i] = label
		end

		local began = self.clock.now
		self.clock:animate(to, "linear", function(a)
			local now = self.clock.now - began
			local index = math.floor((now - from) * 1000 / anim.ms)
			if anim.loop then
				index %= anim.count
			end
			local visible = now >= from and index < anim.count and actor.clip == clip
			local frame = clip.frames[if anim.loop then MoveClip.frameAt(clip, now) else event.first]
			local pin = event.pin
			local point = (if type(pin) == "string" then (frame :: any)[pin] else pin) :: MoveClip.Point
			local angle = if pin == "blade" then frame.angle or 0 else event.angle
			for i, label in labels do
				label.Visible = visible
				if visible then
					local pos = if onTargets
						then Vector2.new(targets[i].pos.X, targets[i].home.Y)
						else actor.pos + Vector2.new(
							(point[1] - sheet.cell / 2) * actor.look,
							point[2] - sheet.feetY
						) * scale
					label.Position = UDim2.fromOffset(pos.X + offset.X * actor.look, pos.Y + offset.Y)
					label.Rotation = angle * actor.look
					Sprites.show(label, anim.start + index, sheet.cell, sheet.effectColumns, actor.look)
				end
				if a >= 1 then
					label:Destroy()
				end
			end
		end)
	end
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

---------------------------------------------------------------------------
-- Signature-move toolkit (all drawn from Frames, no assets)
---------------------------------------------------------------------------

local rng = Random.new() -- visual only; never used for outcomes

local function round(frame: GuiObject)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = frame
end

-- A straight line between two canvas points.
function Fx.line(self: Fx, a: Vector2, b: Vector2, thickness: number, color: Color3, z: number?): Frame
	local delta = b - a
	local mid = (a + b) / 2
	return Theme.frame(self.layer, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(mid.X, mid.Y),
		Size = UDim2.fromOffset(math.max(1, delta.Magnitude), thickness),
		Rotation = math.deg(math.atan2(delta.Y, delta.X)),
		BackgroundColor3 = color,
		ZIndex = z or 3,
	})
end

function Fx.fade(self: Fx, frames: { Frame }, duration: number, thin: boolean?)
	local heights = {}
	for i, f in frames do
		heights[i] = f.Size.Y.Offset
	end
	self.clock:animate(duration, "inQuad", function(a)
		for i, f in frames do
			f.BackgroundTransparency = a
			if thin then
				f.Size = UDim2.new(f.Size.X, UDim.new(0, math.max(1, heights[i] * (1 - a))))
			end
			if a >= 1 then
				f:Destroy()
			end
		end
	end)
end

-- Straight streak left behind by a dash or a blink.
function Fx.trail(self: Fx, from: Vector2, to: Vector2, color: Color3, thickness: number, duration: number?)
	self:fade({
		self:line(from, to, thickness, color, 2),
		self:line(from, to, math.max(2, thickness * 0.35), Color3.new(1, 1, 1), 3),
	}, duration or 0.2, true)
end

-- One jagged lightning bolt.
function Fx.lightning(self: Fx, from: Vector2, to: Vector2, color: Color3, thickness: number, duration: number?)
	local segments = math.clamp(math.floor((to - from).Magnitude / 22), 2, 9)
	local dir = to - from
	local normal = if dir.Magnitude > 0 then Vector2.new(-dir.Y, dir.X).Unit else Vector2.new(0, 1)
	local frames = {}
	local prev = from
	for i = 1, segments do
		local p = from + dir * (i / segments)
		if i < segments then
			p += normal * rng:NextNumber(-14, 14)
		end
		table.insert(frames, self:line(prev, p, thickness + 4, color, 3))
		table.insert(frames, self:line(prev, p, math.max(2, thickness * 0.5), Color3.new(1, 1, 1), 4))
		prev = p
	end
	self:fade(frames, duration or 0.12)
end

-- Electricity crawling around a moving point.
function Fx.crackle(self: Fx, getPos: () -> Vector2, radius: number, color: Color3, duration: number)
	local nextAt = 0
	local start = self.clock.now
	self.clock:animate(duration, "linear", function()
		local t = self.clock.now - start
		if t >= nextAt then
			nextAt = t + 0.035
			local center = getPos()
			for _ = 1, 2 do
				local angle = rng:NextNumber(0, math.pi * 2)
				local tip = center
					+ Vector2.new(math.cos(angle), math.sin(angle)) * rng:NextNumber(radius * 0.5, radius)
				self:lightning(center, tip, color, 3, 0.08)
			end
		end
	end)
end

-- Spinning energy sphere that follows a point and grows from r0 to r1.
function Fx.orb(self: Fx, getPos: () -> Vector2, r0: number, r1: number, color: Color3, duration: number): Clock.Anim
	local holder = Theme.frame(self.layer, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		ZIndex = 4,
	})
	local glow = Theme.frame(holder, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1.5, 1.5),
		BackgroundColor3 = color,
		BackgroundTransparency = 0.65,
	})
	round(glow)
	local ball = Theme.frame(holder, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, ZIndex = 2 })
	round(ball)
	local swirls = {}
	for i = 1, 3 do
		swirls[i] = Theme.frame(holder, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.95, 0.14),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.25,
			ZIndex = 3,
		})
		round(swirls[i])
	end
	local core = Theme.frame(holder, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.45, 0.45),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 4,
	})
	round(core)
	return self.clock:animate(duration, "linear", function(a)
		local p = getPos()
		local r = r0 + (r1 - r0) * math.min(1, a * 2.5)
		holder.Position = UDim2.fromOffset(p.X, p.Y)
		holder.Size = UDim2.fromOffset(r * 2, r * 2)
		for i, s in swirls do
			s.Rotation = i * 60 + self.clock.now * 1400
		end
		if a >= 1 then
			holder:Destroy()
		end
	end)
end

export type BurstOptions = {
	count: number,
	speed: number,
	life: number,
	size: number,
	gravity: number?,
	angle: number?, -- centre direction in degrees (-90 = up)
	spread: number?, -- total cone in degrees (360 = all around)
}

-- Square pixel particles: sparks, petals, rocks, embers.
function Fx.burst(self: Fx, pos: Vector2, colors: { Color3 }, o: BurstOptions)
	local parts = {}
	local spread = o.spread or 360
	for i = 1, o.count do
		local angle = math.rad((o.angle or 0) + rng:NextNumber(-spread / 2, spread / 2))
		local size = math.floor(o.size * rng:NextNumber(0.5, 1.2) / 2) * 2 + 2
		parts[i] = {
			frame = Theme.frame(self.layer, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(pos.X, pos.Y),
				Size = UDim2.fromOffset(size, size),
				BackgroundColor3 = colors[(i - 1) % #colors + 1],
				ZIndex = 4,
			}),
			velocity = Vector2.new(math.cos(angle), math.sin(angle)) * o.speed * rng:NextNumber(0.4, 1),
		}
	end
	self.clock:animate(o.life, "linear", function(a)
		local t = a * o.life
		for _, p in parts do
			local q = pos + p.velocity * t + Vector2.new(0, 0.5 * (o.gravity or 0) * t * t)
			p.frame.Position = UDim2.fromOffset(math.floor(q.X), math.floor(q.Y))
			p.frame.BackgroundTransparency = math.max(0, (a - 0.6) / 0.4)
			if a >= 1 then
				p.frame:Destroy()
			end
		end
	end)
end

-- Smoke cloud for clones appearing and vanishing.
function Fx.poof(self: Fx, pos: Vector2)
	for i = 1, 6 do
		local angle = i / 6 * math.pi * 2
		local puff = Theme.frame(self.layer, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = if i % 2 == 0 then Color3.fromRGB(235, 235, 245) else Color3.fromRGB(200, 200, 220),
			ZIndex = 4,
		})
		round(puff)
		self.clock:animate(0.3, "outQuad", function(a)
			local p = pos + Vector2.new(math.cos(angle) * 34 * a, math.sin(angle) * 34 * a - 12 * a)
			local size = 44 - 18 * a
			puff.Position = UDim2.fromOffset(p.X, p.Y)
			puff.Size = UDim2.fromOffset(size, size)
			puff.BackgroundTransparency = a * a
			if a >= 1 then
				puff:Destroy()
			end
		end)
	end
end

-- Blade streak through a point.
function Fx.slash(self: Fx, pos: Vector2, degrees: number, length: number, color: Color3)
	local half = Vector2.new(math.cos(math.rad(degrees)), math.sin(math.rad(degrees))) * length / 2
	self:trail(pos - half, pos + half, color, 14, 0.18)
end

-- Cracked ground and flying rocks.
function Fx.cracks(self: Fx, pos: Vector2, width: number)
	local frames = {}
	for i = 1, 7 do
		local x = (i - 4) / 3 * width / 2
		local from = pos + Vector2.new(x * 0.25, 0)
		local to = pos + Vector2.new(x, rng:NextNumber(-6, 14))
		table.insert(frames, self:line(from, to, 5, Color3.fromRGB(38, 28, 30), 1))
	end
	self:burst(
		pos,
		{ Color3.fromRGB(120, 104, 90), Color3.fromRGB(80, 66, 60) },
		{ count = 14, speed = 380, life = 0.5, size = 10, gravity = 1300, angle = -90, spread = 110 }
	)
	self:fade(frames, 0.7)
end

-- Column of fire licking upward from the ground.
function Fx.flames(self: Fx, pos: Vector2, dark: Color3, edge: Color3, duration: number)
	local nextAt = 0
	local start = self.clock.now
	self.clock:animate(duration, "linear", function()
		local t = self.clock.now - start
		if t >= nextAt then
			nextAt = t + 0.03
			for layer = 1, 5 do
				local size = if layer <= 2 then rng:NextInteger(20, 30) else rng:NextInteger(14, 26)
				local from = pos + Vector2.new(rng:NextNumber(-26, 26), 0)
				local tongue = Theme.frame(self.layer, {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Rotation = 45,
					BackgroundColor3 = if layer <= 2 then edge else dark,
					ZIndex = if layer <= 2 then 3 else 4,
				})
				self.clock:animate(0.38, "outQuad", function(a)
					tongue.Position = UDim2.fromOffset(from.X, from.Y - 120 * a)
					tongue.Size = UDim2.fromOffset(size * (1 - a) + 2, size * (1 - a) + 2)
					if a >= 1 then
						tongue:Destroy()
					end
				end)
			end
		end
	end)
end

function Fx.screenFlash(self: Fx, color: Color3, strength: number, duration: number)
	local flash = Theme.frame(self.layer, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, ZIndex = 10 })
	self.clock:animate(duration, "outQuad", function(a)
		flash.BackgroundTransparency = 1 - math.min(strength, 0.35) * (1 - a) -- capped for photosensitivity
		if a >= 1 then
			flash:Destroy()
		end
	end)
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
