--!strict
-- Short-lived effects: damage numbers, impact sparks, shockwave rings,
-- projectiles, and cut-in banners. Placeholder shapes for now; the
-- pixel VFX library replaces the visuals later, not the calls.

local Clock = require("./Clock")
local Icons = require("./Icons")
local Lettering = require("./Lettering")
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
		numbers: Frame?, -- holds the damage numbers
		front: Frame?, -- where that goes, if it isn't among the effects
		labels: number,
		stack: number,
		screenWidth: () -> number, -- the whole screen, in canvas pixels
	},
	Fx
))

local MAX_LABELS = 12 -- low-end cap on simultaneous floating numbers

function Fx.new(clock: Clock.Clock, layer: Frame, hud: Frame, screenWidth: () -> number): Fx
	return setmetatable({
		clock = clock,
		layer = layer,
		hud = hud,
		numbers = nil :: Frame?,
		front = nil :: Frame?,
		labels = 0,
		stack = 0,
		screenWidth = screenWidth,
	}, Fx)
end

-- Made again when the stage was cleared.
function Fx.numberLayer(self: Fx): Frame
	local known = self.numbers
	if known and known.Parent then
		return known
	end
	local frame = Theme.frame(self.front or self.layer, {
		Name = "Numbers",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 6,
	})
	self.numbers = frame
	return frame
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
			local icon = inst:FindFirstChildOfClass("ImageLabel")
			if icon then
				icon.ImageTransparency = inst.TextTransparency
			end
		else
			inst.BackgroundTransparency = 0.2 + 0.8 * a
		end
		if a >= 1 then
			inst:Destroy()
		end
	end)
end

-- Puts an icon just left of a centred label's text: full size beside big text, small beside small.
function Fx.iconBefore(label: TextLabel, glyph: string)
	local big = label.TextSize > 22
	local props = {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(0.5, -Lettering.measure(label.Text, label.TextSize) / 2 - 4, 0.5, 0),
		ZIndex = label.ZIndex,
	}
	if big then
		Icons.glyph(label, glyph, props).Size = Icons.GLYPH
	else
		Icons.mini(label, glyph, props)
	end
end

local FINISH_TEXT = 45 -- as big as the hit counter, so that size is loaded already
local NUMBER_GLYPH: { [string]: string } = { heal = "REGEN", burn = "BURN", poison = "POISON" }

-- "finish": of the hit that ends a team combo; tallies only
export type NumberKind = "damage" | "crit" | "glance" | "heal" | "burn" | "poison" | "finish"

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
		finish = Theme.GOLD,
	})[kind]
	-- Consecutive numbers fan out in a zig-zag so rapid hits stay readable.
	self.stack = (self.stack + 1) % 5
	local jitter = (if self.stack % 2 == 0 then -1 else 1) * (14 + self.stack * 9)
	local lift = self.stack * 15
	local label = Theme.label(self:numberLayer(), {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromOffset(pos.X + jitter, pos.Y - lift),
		Size = UDim2.fromOffset(120, 30),
		Text = (if kind == "heal" then "+" else "") .. tostring(amount) .. (if kind == "crit" then "!" else ""),
		TextSize = if kind == "glance" then 15 else 30,
		TextColor3 = color,
		ZIndex = 5,
	})
	if NUMBER_GLYPH[kind] then
		Fx.iconBefore(label, NUMBER_GLYPH[kind])
	end
	fadeOut(self.clock, label, 0.7, 50)
	self.clock:animate(0.7, "linear", function(a)
		if a >= 1 then
			self.labels -= 1
		end
	end)
end

-- One number per target per move that counts up with every hit, so multi-hit
-- moves stay readable. Call add() per hit and close() when the move ends.
export type Tally = {
	add: (self: Tally, pos: Vector2, amount: number, kind: NumberKind) -> (),
	close: (self: Tally) -> (),
}

function Fx.tally(self: Fx): Tally
	local label = Theme.label(self:numberLayer(), {
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(160, 34),
		Text = "",
		TextSize = 30, -- fixed; size changes go through UIScale so no new font size loads
		ZIndex = 6,
	})
	local scale = Instance.new("UIScale")
	scale.Parent = label
	local total, hits, crit, allGlance = 0, 0, false, true
	local tally = {}
	function tally.add(_: Tally, pos: Vector2, amount: number, kind: NumberKind)
		total += amount
		hits += 1
		crit = crit or kind == "crit"
		if kind == "finish" then
			label.TextSize, label.Size = FINISH_TEXT, UDim2.fromOffset(220, 48)
		end
		allGlance = allGlance and kind == "glance"
		label.Position = UDim2.fromOffset(pos.X, pos.Y)
		label.Text = tostring(total) .. (if crit then "!" else "")
		label.TextColor3 = if kind == "finish"
			then Theme.GOLD
			elseif crit then Theme.CRIT
			elseif allGlance then Theme.GLANCE
			else Theme.DAMAGE
		-- Pop on every hit, then settle at a size where pixels are whole.
		self.clock:animate(0.12, "outQuad", function(a)
			local pop = if kind == "finish" then 1 elseif kind == "crit" then 0.8 else 0.35
			scale.Scale = 1 + pop * (1 - a)
		end)
	end
	function tally.close(_: Tally)
		if hits == 0 then
			label:Destroy()
		else
			fadeOut(self.clock, label, 0.8, 40)
		end
	end
	return tally :: any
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

-- Keeps the picture of an effect for as long as the label exists.
local function hold(label: ImageLabel, sheet: Sprites.Sheet, effect: string)
	label.Destroying:Once(Sprites.holdEffects(sheet, { effect }))
end

-- Stretches a beam effect from the caster's hand through the farthest target.
local BEAM_LEFT, BEAM_WIDTH = 12 / 128, 103 / 128 -- where the beam art sits in its cell
local BEAM_OVERSHOOT = 70

-- Returns the size of the whole cell.
local function placeBeam(label: ImageLabel, actor: any, hand: Vector2, targets: { any }, height: number): Vector2
	local reach = 0
	local goal = hand
	for _, target in targets do
		local at = target.pos - Vector2.new(0, 52)
		if math.abs(at.X - hand.X) >= reach then
			reach, goal = math.abs(at.X - hand.X), at
		end
	end
	local length = (goal - hand).Magnitude + BEAM_OVERSHOOT
	local direction = if goal == hand then Vector2.new(actor.look, 0) else (goal - hand).Unit
	local middle = hand + direction * (length * (0.5 - BEAM_LEFT) / BEAM_WIDTH)
	label.Position = UDim2.fromOffset(middle.X, middle.Y)
	label.Rotation = math.deg(math.atan2(direction.Y, math.abs(direction.X))) * actor.look
	return Vector2.new(length / BEAM_WIDTH, height)
end

-- Plays a clip's effect sprites, attached to the unit. Looping effects follow
-- the hand or blade frame by frame; one-shots stay where they started. Effects
-- placed on TARGETS or AFFECTED units play on the ground under each (see MoveStaging for
-- the other places). Everything stops if the unit's clip is interrupted.
function Fx.attach(
	self: Fx,
	actor: any,
	clip: MoveClip.Clip,
	targets: { any },
	placements: { [string]: MoveStaging.EffectPlacement },
	title: string?,
	affected: { [string]: { any } } -- who the move gives each status (or "HEAL") to
)
	local sheet: Sprites.Sheet = actor.sprite
	local scale = sheet.motionScale
	local start = actor.pos
	local thrown = 0
	for _, event in clip.events do
		local anim = sheet.effects[event.effect]
		local placement: MoveStaging.EffectPlacement = placements[event.effect] or {}
		local offset = placement.offset or Vector2.zero
		if placement.at == "DODGE" or placement.hidden then
			continue
		end
		local onScreen = placement.at == "SCREEN"
		local grow = placement.scale or 1
		if placement.fill then
			grow *= math.max(1, self.screenWidth() / Theme.CANVAS.X)
		end
		local under: { any }? = if placement.at == "TARGETS"
			then targets
			elseif placement.at == "AFFECTED" then affected[placement.by or ""] or {}
			else nil
		local stages, track = event.stages, event.track
		local held = event.pin == "orb" -- drawn behind the body, so the hand stays visible
		local from = MoveClip.frameStart(clip, event.first)
		local to = MoveClip.frameStart(clip, event.last + 1)
		if event.flight then
			self:throw(actor, clip, event, targets[if placement.each then thrown % #targets + 1 else 1])
			thrown += 1
			continue
		end
		from += (event.delay or 0) / 1000

		local spot: Vector2? = nil -- `still`: where the body was
		local caught: { Vector2 } = {} -- `air`: where each target was hit
		local labels: { ImageLabel } = {}
		for i = 1, if under then #under else 1 do
			local label = Instance.new("ImageLabel")
			label.Name = event.effect
			hold(label, sheet, event.effect)
			label.AnchorPoint = Vector2.new(0.5, 0.5)
			label.BackgroundTransparency = 1
			label.ResampleMode = Enum.ResamplerMode.Pixelated
			label.Size = UDim2.fromOffset(anim.display, anim.display)
			label.Visible = false
			label.ZIndex = if onScreen then 2 else 5
			label.Parent = if held or onScreen or placement.behind then actor.root.Parent else self.layer
			if placement.titled then
				-- The strip at the bottom left of the panel, in parts of the whole cell.
				local rect = anim.rects[1]
				local w, h = (rect[4] or anim.pixels) / anim.pixels, (rect[5] or anim.pixels) / anim.pixels
				Theme.label(label, {
					Position = UDim2.fromScale(0.5 + (0.055 - 0.5) / w, 0.5 + (0.635 - 0.5) / h),
					Size = UDim2.fromScale(0.42 / w, 0.085 / h),
					Text = string.upper(title or ""),
					TextXAlignment = Enum.TextXAlignment.Left,
				})
			end
			labels[i] = label
		end

		-- MEET: the track keeps its shape, but runs from the caster to a point near the target.
		local function meet(steps: { MoveClip.TrackStep }, step: MoveClip.TrackStep): Vector2
			local first, last = steps[1], steps[#steps]
			local hand = start
				+ Vector2.new((first.x - sheet.motionCell / 2) * actor.look, first.y - sheet.motionFeet) * scale
			local goal = Vector2.new(targets[1].pos.X, targets[1].home.Y)
			return hand
				+ (goal + Vector2.new(offset.X * actor.look, offset.Y) - hand)
					* Vector2.new(
						(step.x - first.x) / math.max(last.x - first.x, 1),
						(step.y - first.y) / math.min(last.y - first.y, -1)
					)
		end

		local began = self.clock.now
		self.clock:animate(to, "linear", function(a)
			local now = self.clock.now - began
			local index = math.floor((now - from) * 1000 / anim.ms)
			if anim.loop then
				index %= anim.count
			end
			local step: MoveClip.TrackStep? = nil
			if track then
				local left = (now - from) * 1000
				for _, each in track do
					if left < each.ms then
						step = each
						break
					end
					left -= each.ms
				end
			elseif stages and index >= 0 then
				local left = (now - from) * 1000
				index = 0
				while index < #stages and left >= stages[index + 1].ms do
					left -= stages[index + 1].ms
					index += 1
				end
			end
			-- A slow frame can overshoot `to`, where the body may no longer have this pin.
			local visible = now >= from
				and now < to
				and (if track then step ~= nil else index < anim.count)
				and actor.clip == clip
			local frame =
				clip.frames[if anim.loop and placement.at ~= "START" then MoveClip.frameAt(clip, now) else event.first]
			local pin = if placement.at == "BEAM" then "hand" elseif step then { step.x, step.y } else event.pin
			local point = (if type(pin) == "string" then (frame :: any)[pin] else pin) :: MoveClip.Point
			local angle = if pin == "blade" then frame.angle or 0 else event.angle
			if visible and event.still then
				spot = spot or actor.pos
			end
			for i, label in labels do
				label.Visible = visible
				if visible then
					local look = if onScreen then 1 else actor.look
					local unit: any = (under or {})[i]
					local pos = if onScreen
						then Vector2.zero
						elseif unit and placement.air then caught[i] or unit.pos
						elseif unit then Vector2.new(unit.pos.X, unit.home.Y)
						elseif step and placement.at == "MEET" then meet(track :: any, step)
						else (if placement.at == "START" then start else spot or actor.pos) + Vector2.new(
							(point[1] - sheet.motionCell / 2) * actor.look,
							point[2] - sheet.motionFeet
						) * scale
					if placement.air then
						caught[i] = pos
					end
					local spread = placement.spread
					if spread and unit then
						local apart = (Vector2.new(point[1], point[2]) - spread.center) * scale * spread.amount
						pos += Vector2.new(apart.X * look, apart.Y)
					end
					local shift = if placement.at == "MEET" then Vector2.zero else offset
					label.Position = UDim2.fromOffset(pos.X + shift.X * look, pos.Y + shift.Y)
					label.Rotation = angle * look
					if placement.behind then
						label.ZIndex = (unit or actor).root.ZIndex - 1
					end
					local whole = Vector2.new(anim.display, anim.display)
					if held then
						whole *= frame.orbScale or 1
						label.ZIndex = if onScreen then 2 else actor.root.ZIndex + (if placement.front then 1 else -1)
					elseif stages then
						whole *= stages[index + 1].scale * grow
					elseif step then
						whole *= Vector2.new(step.scale, step.tall or step.scale) * grow
						if onScreen then
							label.ZIndex = 2
						elseif placement.at == "BEAM" then
							whole = placeBeam(label, actor, pos, targets, anim.display * step.scale * grow)
						end
					end
					Sprites.showEffect(label, anim, if step then step.cell else index, look, sheet, whole)
				end
				if a >= 1 then
					label:Destroy()
				end
			end
		end)
	end
end

-- A thrown effect: leaves the unit's hand when its frame begins and reaches the
-- target `flight` ms later, which is when the hit lands.
function Fx.throw(self: Fx, actor: any, clip: MoveClip.Clip, event: MoveClip.EffectEvent, target: any)
	local sheet: Sprites.Sheet = actor.sprite
	local anim = sheet.effects[event.effect]
	local pin = event.pin :: MoveClip.Point
	local flight = (event.flight :: number) / 1000
	local from = MoveClip.frameStart(clip, event.first) + (event.delay or 0) / 1000
	local label = Instance.new("ImageLabel")
	label.Name = event.effect
	hold(label, sheet, event.effect)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.BackgroundTransparency = 1
	label.ResampleMode = Enum.ResamplerMode.Pixelated
	local size = anim.display * (event.scale or 1)
	label.Size = UDim2.fromOffset(size, size)
	label.Visible = false
	label.ZIndex = 5
	label.Parent = self.layer

	local began = self.clock.now
	self.clock:animate(from + flight, "linear", function(a)
		local now = self.clock.now - began
		label.Visible = a < 1 and now >= from and actor.clip == clip
		if label.Visible then
			local start = actor.pos
				+ Vector2.new((pin[1] - sheet.motionCell / 2) * actor.look, pin[2] - sheet.motionFeet)
					* sheet.motionScale
			local lying = target.pose == "KNOCKDOWN" or target.pose == "KO"
			local goal = target.pos - Vector2.new(0, if lying then 18 else 52)
			local pos = start:Lerp(goal, (now - from) / flight)
			label.Position = UDim2.fromOffset(pos.X, pos.Y)
			label.Rotation = math.deg(math.atan2(goal.Y - start.Y, math.abs(goal.X - start.X))) * actor.look
			local index = math.floor((now - from) * 1000 / anim.ms) % anim.count
			Sprites.showEffect(label, anim, index, actor.look, sheet, Vector2.new(size, size))
		end
		if a >= 1 then
			label:Destroy()
		end
	end)
end

-- Plays one of a unit's effects once at a point, outside any clip.
function Fx.once(self: Fx, actor: any, effect: string, pos: Vector2, scale: number?)
	local sheet: Sprites.Sheet = actor.sprite
	local anim = sheet.effects[effect]
	local label = Instance.new("ImageLabel")
	label.Name = effect
	hold(label, sheet, effect)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.BackgroundTransparency = 1
	label.ResampleMode = Enum.ResamplerMode.Pixelated
	local size = anim.display * (scale or 1)
	label.Size = UDim2.fromOffset(size, size)
	label.Position = UDim2.fromOffset(pos.X, pos.Y)
	label.ZIndex = 5
	label.Parent = self.layer
	self.clock:animate(anim.count * anim.ms / 1000, "linear", function(a)
		local index = math.min(math.floor(a * anim.count), anim.count - 1)
		Sprites.showEffect(label, anim, index, 1, sheet, Vector2.new(size, size))
		if a >= 1 then
			label:Destroy()
		end
	end)
end

-- Shows a clip's clones: extra copies of the caster's own frames around it.
function Fx.clones(self: Fx, actor: any, clip: MoveClip.Clip)
	local sheet: Sprites.Sheet = actor.sprite
	local scale = sheet.motionScale
	local began = self.clock.now
	for _, clone in clip.clones or {} do
		local label = Instance.new("ImageLabel")
		label.Name = "Clone"
		label.AnchorPoint = Vector2.new(0.5, sheet.feetY / sheet.cell)
		label.BackgroundTransparency = 1
		label.ImageContent = sheet.content
		label.ResampleMode = Enum.ResamplerMode.Pixelated
		label.Size = UDim2.fromOffset(sheet.displaySize, sheet.displaySize)
		label.Visible = false
		label.Parent = actor.root.Parent

		local from = MoveClip.frameStart(clip, clone.first)
		self.clock:animate(MoveClip.frameStart(clip, clone.last + 1), "linear", function(a)
			label.Visible = a < 1 and self.clock.now - began >= from and actor.clip == clip
			if label.Visible then
				label.Position = UDim2.fromOffset(
					actor.pos.X + clone.offset[1] * scale * actor.look,
					actor.pos.Y + clone.offset[2] * scale
				)
				label.ZIndex = actor.root.ZIndex - 2
				Sprites.showBody(label, clone.cell, sheet, actor.look)
			end
			if a >= 1 then
				label:Destroy()
			end
		end)
	end
end

-- Fading silhouettes of the body in the unit's colour, left behind during the
-- given { first, last } frames.
local GHOST_EVERY, GHOST_LIFE = 0.03, 0.16

function Fx.ghosts(self: Fx, actor: any, clip: MoveClip.Clip, ranges: { { number } })
	local sheet: Sprites.Sheet = actor.sprite
	local began = self.clock.now
	local color = actor.style.main
	local function drop()
		local label = Instance.new("ImageLabel")
		label.Name = "Ghost"
		label.BackgroundTransparency = 1
		label.ImageContent = Sprites.shape(sheet)
		label.ImageColor3 = color
		label.ResampleMode = Enum.ResamplerMode.Pixelated
		label.Size = UDim2.fromOffset(sheet.displaySize, sheet.displaySize)
		label.Position = UDim2.fromOffset(actor.pos.X, actor.pos.Y)
		label.ZIndex = actor.root.ZIndex - 2
		label.Parent = actor.root.Parent
		local frame = MoveClip.frameAt(clip, self.clock.now - began)
		Sprites.showBody(label, clip.start + frame - 1, sheet, actor.look, true)
		self.clock:animate(GHOST_LIFE, "linear", function(a)
			label.ImageTransparency = 0.45 + 0.55 * a
			-- Units further up the screen are drawn first, and the body may have moved up since.
			label.ZIndex = math.min(label.ZIndex, actor.root.ZIndex - 2)
			if a >= 1 then
				label:Destroy()
			end
		end)
	end
	for _, range in ranges do
		local from = MoveClip.frameStart(clip, range[1])
		local dropped = -1
		self.clock:animate(MoveClip.frameStart(clip, range[2] + 1), "linear", function(a)
			local step = math.floor((self.clock.now - began - from) / GHOST_EVERY)
			if a < 1 and step > dropped and actor.clip == clip then
				dropped = step
				drop()
			end
		end)
	end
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

-- A broad line of light behind somebody who dashes from `from` for `seconds`: it grows with
-- them, then thins out.
function Fx.dash(self: Fx, from: Vector2, getPos: () -> Vector2, seconds: number, color: Color3, thickness: number)
	local lines = {
		self:line(from, from, thickness, color, 2),
		self:line(from, from, math.max(2, thickness * 0.35), Color3.new(1, 1, 1), 3),
	}
	self.clock:animate(seconds, "linear", function(a)
		local to = getPos()
		local delta, mid = to - from, (from + to) / 2
		for _, line in lines do
			line.Position = UDim2.fromOffset(mid.X, mid.Y)
			line.Size = UDim2.new(0, math.max(1, delta.Magnitude), line.Size.Y.Scale, line.Size.Y.Offset)
			line.Rotation = math.deg(math.atan2(delta.Y, delta.X))
		end
		if a >= 1 then
			self:fade(lines, 0.24, true)
		end
	end)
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
	local flash = Theme.cover(self.layer, { BackgroundColor3 = color, ZIndex = 10 })
	self.clock:animate(duration, "outQuad", function(a)
		flash.BackgroundTransparency = 1 - math.min(strength, 0.35) * (1 - a) -- capped for photosensitivity
		if a >= 1 then
			flash:Destroy()
		end
	end)
end

return Fx
