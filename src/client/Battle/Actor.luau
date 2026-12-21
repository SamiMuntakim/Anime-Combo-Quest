--!strict
-- One unit on the battlefield. For now the body is a placeholder built from
-- Frames (element-coloured body, head, eye, striking arm); later it becomes an
-- ImageLabel sprite sheet driven by the unit's VisualManifest. Everything else
-- (position, poses, HP bar, statuses, combo-state tag) stays the same.

local Clock = require("./Clock")
local Theme = require("./Theme")

export type Pose = "IDLE" | "DASH" | "ATTACK" | "CAST" | "HURT" | "AIR" | "KNOCKDOWN" | "KNOCKBACK" | "KO"

local Actor = {}
Actor.__index = Actor

export type Info = {
	id: string,
	side: string,
	slot: number,
	name: string,
	element: string,
	hp: number,
	maxHp: number,
}

export type Actor = typeof(setmetatable(
	{} :: {
		info: Info,
		clock: Clock.Clock,
		facing: number, -- +1 faces right (side A), -1 faces left (side B)
		home: Vector2,
		pos: Vector2,
		pose: Pose,
		hp: number,
		maxHp: number,
		shield: number,
		comboState: string?,
		airborne: boolean,
		motion: Clock.Anim?,
		alive: boolean,
		statuses: { [string]: boolean },
		color: Color3,
		root: Frame,
		body: Frame,
		head: Frame,
		arm: Frame,
		shadow: Frame,
		overlay: Frame,
		hpFill: Frame,
		shieldFill: Frame,
		statusLabel: TextLabel,
		stateLabel: TextLabel,
		marker: Frame,
	},
	Actor
))

local WIDTH, HEIGHT = 64, 104

function Actor.new(clock: Clock.Clock, world: Frame, overlays: Frame, info: Info, home: Vector2): Actor
	local color = Theme.ELEMENT_COLOR[info.element] or Color3.new(0.8, 0.8, 0.8)
	local facing = if info.side == "A" then 1 else -1

	local shadow = Theme.frame(world, {
		Name = info.id .. "_Shadow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(56, 12),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.6,
		ZIndex = 1,
	})
	local shadowCorner = Instance.new("UICorner")
	shadowCorner.CornerRadius = UDim.new(1, 0)
	shadowCorner.Parent = shadow

	local root = Theme.frame(world, {
		Name = info.id,
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(WIDTH, HEIGHT),
		BackgroundTransparency = 1,
	})
	local function outlined(frame: Frame)
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 3
		stroke.Color = Theme.OUTLINE
		stroke.Parent = frame
	end
	local body = Theme.frame(root, {
		Name = "Body",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(44, 62),
		BackgroundColor3 = color,
	})
	outlined(body)
	Theme.frame(body, {
		Name = "Belt",
		Position = UDim2.fromScale(0, 0.55),
		Size = UDim2.new(1, 0, 0, 8),
		BackgroundColor3 = color:Lerp(Theme.OUTLINE, 0.5),
	})
	local head = Theme.frame(root, {
		Name = "Head",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -62),
		Size = UDim2.fromOffset(38, 36),
		BackgroundColor3 = Color3.fromRGB(250, 220, 190),
	})
	outlined(head)
	Theme.frame(head, { -- hair
		Name = "Hair",
		Size = UDim2.new(1, 0, 0, 12),
		BackgroundColor3 = color:Lerp(Theme.OUTLINE, 0.25),
	})
	Theme.frame(head, { -- eye shows which way the unit faces
		Name = "Eye",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5 + facing * 0.25, 0.6),
		Size = UDim2.fromOffset(6, 8),
		BackgroundColor3 = Theme.OUTLINE,
	})
	local arm = Theme.frame(root, {
		Name = "Arm",
		AnchorPoint = Vector2.new(if facing > 0 then 0 else 1, 0.5),
		Position = UDim2.new(0.5, 0, 1, -42),
		Size = UDim2.fromOffset(40, 12),
		BackgroundColor3 = Color3.fromRGB(250, 220, 190),
		Visible = false,
	})
	outlined(arm)

	local overlay = Theme.frame(overlays, {
		Name = info.id .. "_Overlay",
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(84, 40),
		BackgroundTransparency = 1,
	})
	Theme.label(overlay, {
		Name = "Name",
		Size = UDim2.new(1, 0, 0, 12),
		Text = info.name,
		TextSize = 12,
	})
	local hpBack = Theme.frame(overlay, {
		Name = "HpBack",
		Position = UDim2.fromOffset(4, 14),
		Size = UDim2.new(1, -8, 0, 8),
		BackgroundColor3 = Theme.OUTLINE,
	})
	local hpFill = Theme.frame(hpBack, {
		Name = "Fill",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = if info.side == "A" then Theme.HP else Theme.HP_ENEMY,
	})
	local shieldFill = Theme.frame(hpBack, {
		Name = "Shield",
		Size = UDim2.fromScale(0, 0.4),
		BackgroundColor3 = Theme.SHIELD,
	})
	local statusLabel = Theme.label(overlay, {
		Name = "Statuses",
		Position = UDim2.fromOffset(0, 24),
		Size = UDim2.new(1, 0, 0, 12),
		Text = "",
		TextSize = 10,
		TextColor3 = Color3.fromRGB(255, 230, 150),
	})
	local stateLabel = Theme.label(overlays, {
		Name = info.id .. "_State",
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.fromOffset(120, 14),
		Text = "",
		TextSize = 12,
		TextColor3 = Color3.fromRGB(120, 230, 255),
	})
	local marker = Theme.frame(overlays, {
		Name = info.id .. "_Marker",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(70, 6),
		BackgroundColor3 = Color3.fromRGB(255, 240, 120),
		Visible = false,
	})

	local self = setmetatable({
		info = info,
		clock = clock,
		facing = facing,
		home = home,
		pos = home,
		pose = "IDLE" :: Pose,
		hp = info.hp,
		maxHp = info.maxHp,
		shield = 0,
		comboState = nil :: string?,
		airborne = false,
		motion = nil :: Clock.Anim?,
		alive = true,
		statuses = {},
		color = color,
		root = root,
		body = body,
		head = head,
		arm = arm,
		shadow = shadow,
		overlay = overlay,
		hpFill = hpFill,
		shieldFill = shieldFill,
		statusLabel = statusLabel,
		stateLabel = stateLabel,
		marker = marker,
	}, Actor)
	self:setPose("IDLE")
	self:setPos(home)
	self:setHp(info.hp)
	return self
end

function Actor.setPos(self: Actor, pos: Vector2)
	self.pos = pos
	local lying = self.pose == "KNOCKDOWN" or self.pose == "KO"
	self.root.Position = UDim2.fromOffset(pos.X, pos.Y + (if lying then 22 else 0))
	self.root.ZIndex = 10 + math.floor(pos.Y / 8)
	self.shadow.Position = UDim2.fromOffset(pos.X, self.home.Y)
	local overlayY = if lying then pos.Y - 50 else pos.Y - HEIGHT - 4
	self.overlay.Position = UDim2.fromOffset(pos.X, overlayY)
	-- Names only while standing at home, so units mid-chain don't pile up labels.
	local nameLabel = self.overlay:FindFirstChild("Name") :: TextLabel?
	if nameLabel then
		nameLabel.Visible = (pos - self.home).Magnitude < 4
	end
	self.stateLabel.Position = UDim2.fromOffset(pos.X, pos.Y + 6)
	self.marker.Position = UDim2.fromOffset(self.home.X, self.home.Y + 10)
end

local POSE_ROTATION: { [Pose]: number } = {
	IDLE = 0,
	DASH = 14,
	ATTACK = -6,
	CAST = 0,
	HURT = -10,
	AIR = -30,
	KNOCKDOWN = -90,
	KNOCKBACK = -22,
	KO = -90,
}

function Actor.setPose(self: Actor, pose: Pose)
	self.pose = pose
	self.root.Rotation = POSE_ROTATION[pose] * self.facing
	self.arm.Visible = pose == "ATTACK" or pose == "CAST"
	self.arm.Size = if pose == "CAST" then UDim2.fromOffset(26, 26) else UDim2.fromOffset(40, 12)
	self:setPos(self.pos)
end

-- Tween to a position over `duration` seconds of battle time.
-- A new motion cancels the previous one, so overlapping moves never fight.
-- `onDone` runs when the motion completes (not if a newer motion cancels it).
function Actor.moveTo(
	self: Actor,
	to: Vector2,
	duration: number,
	easing: Clock.Easing?,
	onDone: (() -> ())?
): Clock.Anim
	if self.motion then
		self.motion.cancelled = true
	end
	local from = self.pos
	local anim = self.clock:animate(duration, easing or "outQuad", function(a)
		self:setPos(from:Lerp(to, a))
		if a >= 1 and onDone then
			onDone()
		end
	end)
	self.motion = anim
	return anim
end

-- Like moveTo, but along an arc (for leaps and launches).
function Actor.arcTo(self: Actor, to: Vector2, duration: number, height: number): Clock.Anim
	if self.motion then
		self.motion.cancelled = true
	end
	local from = self.pos
	local anim = self.clock:animate(duration, "linear", function(a)
		local p = from:Lerp(to, a)
		self:setPos(p - Vector2.new(0, math.sin(a * math.pi) * height))
	end)
	self.motion = anim
	return anim
end

function Actor.setVisible(self: Actor, visible: boolean)
	self.root.Visible = visible
end

function Actor.flash(self: Actor)
	local body, head = self.body, self.head
	body.BackgroundColor3 = Color3.new(1, 1, 1)
	head.BackgroundColor3 = Color3.new(1, 1, 1)
	self.clock:animate(0.08, "linear", function(a)
		if a >= 1 then
			body.BackgroundColor3 = self.color
			head.BackgroundColor3 = Color3.fromRGB(250, 220, 190)
		end
	end)
end

function Actor.setHp(self: Actor, hp: number)
	self.hp = hp
	self.hpFill.Size = UDim2.fromScale(math.clamp(hp / self.maxHp, 0, 1), 1)
end

function Actor.setShield(self: Actor, value: number)
	self.shield = value
	self.shieldFill.Size = UDim2.fromScale(math.clamp(value / self.maxHp, 0, 1), 0.4)
end

function Actor.setStatus(self: Actor, status: string, on: boolean)
	self.statuses[status] = if on then true else nil
	local parts = {}
	for _, id in
		{
			"TAUNT",
			"GUARD",
			"SHIELD",
			"STUN",
			"SILENCE",
			"BURN",
			"POISON",
			"ATTACK_UP",
			"ATTACK_DOWN",
			"DEFENSE_UP",
			"DEFENSE_DOWN",
			"REGEN",
			"COUNTERATTACK",
		}
	do
		if self.statuses[id] then
			table.insert(parts, Theme.STATUS_SHORT[id])
		end
	end
	self.statusLabel.Text = table.concat(parts, " ")
	if status == "SHIELD" and not on then
		self:setShield(0)
	end
end

function Actor.setComboState(self: Actor, state: string?)
	self.comboState = state
	self.stateLabel.Text = if state then Theme.STATE_LABEL[state] or state else ""
end

function Actor.setActive(self: Actor, active: boolean)
	self.marker.Visible = active
end

function Actor.kill(self: Actor)
	self.alive = false
	self.airborne = false
	self:setPose("KO")
	-- Units KO'd mid-air fall to the ground.
	self:moveTo(Vector2.new(self.pos.X, self.home.Y), 0.25, "inQuad")
	self:setComboState(nil)
	self.overlay.Visible = false
	local body, head = self.body, self.head
	self.clock:animate(0.4, "linear", function(a)
		body.BackgroundTransparency = a * 0.6
		head.BackgroundTransparency = a * 0.6
	end)
	self.shadow.Visible = false
end

return Actor
