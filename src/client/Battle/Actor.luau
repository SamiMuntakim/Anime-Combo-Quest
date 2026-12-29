--!strict
-- One unit on the battlefield. Units with a sprite sheet (see Sprites) are
-- animated ImageLabels; the rest fall back to a placeholder built from Frames.
-- Everything else (position, poses, HP bar, statuses) is the same for both.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Mobs = require(ReplicatedStorage.Shared.Data.Mobs)

local Clock = require("./Clock")
local HealthBar = require("./HealthBar")
local Icons = require("./Icons")
local Idle = require("./Idle")
local Manifests = require("./Manifests")
local MoveClip = require("./MoveClip")
local Sprites = require("./Sprites")
local StatusChips = require("./StatusChips")
local StatusFx = require("./StatusFx")
local Theme = require("./Theme")

export type Pose =
	"IDLE"
	| "DASH"
	| "ATTACK"
	| "WINDUP"
	| "CHASE"
	| "CAST"
	| "HURT"
	| "AIR"
	| "KNOCKDOWN"
	| "KNOCKBACK"
	| "KO"
	| "MOVE" -- playing one of the unit's own move clips

local Actor = {}
Actor.__index = Actor

export type Info = {
	id: string,
	defId: string,
	side: string,
	slot: number,
	name: string,
	element: string,
	hp: number,
	maxHp: number,
	skin: Sprites.Skin?,
}

export type Actor = typeof(setmetatable(
	{} :: {
		info: Info,
		clock: Clock.Clock,
		facing: number, -- side direction: +1 for side A, -1 for side B
		look: number, -- which way the sprite looks right now (usually = facing)
		style: Theme.Style,
		sprite: Sprites.Sheet?,
		whites: { any }, -- every page of its silhouettes
		formId: string?, -- the other form it is in
		image: ImageLabel?,
		white: ImageLabel?,
		poseAt: number,
		idle: Idle.Rhythm?,
		shownCell: number, -- what the labels show now
		shownLook: number,
		shownSheet: Sprites.Sheet?,
		shownSize: Vector2?, -- the size of the piece it shows: only a turn or another shape changes it
		shownAnchor: Vector2?,
		shownPage: number,
		seen: boolean, -- false in the frames of a clip without a body
		painted: number, -- lit and active, as in the colours the labels have now; -1 to paint again
		paintedFade: number,
		tinted: boolean,
		clip: MoveClip.Clip?, -- set while pose is "MOVE"
		depth: number?, -- during a clip: at least as far in front as someone standing at this height
		spotlit: boolean,
		shown: boolean,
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
		statuses: { [string]: StatusChips.Status },
		statusFx: StatusFx.StatusFx,
		color: Color3,
		root: Frame,
		body: Frame,
		head: Frame,
		arm: Frame,
		shadow: Frame,
		overlay: Frame,
		bar: HealthBar.HealthBar,
		turnFill: Frame, -- of the thin turn bar under it
		turnShare: number,
		turnMotion: Clock.Anim?,
		chips: Frame,
		chipsHeight: number,
		close: boolean, -- it stands in front of the one it hits
		lowered: number, -- the bar hangs this much lower, clear of the buttons
		statusVersion: number, -- goes up on every status change
		stateLabel: TextLabel,
		marker: Frame,
		outlines: { ImageLabel }, -- a one-pixel edge round the sprite
		aura: ImageLabel?, -- what its form keeps behind it
		auraShown: number, -- the picture it has now, negative when mirrored; 0 for none yet
		takeOff: (boolean?) -> (), -- see Sprites.wear
		active: boolean,
	},
	Actor
))

local WIDTH, HEIGHT = 64, 104
local BAR_WIDTH = 118 -- element icon and health bar; units in a row stand 128 apart
local BAR_HEIGHT = 34
local TURN_SECONDS = 0.25 -- a turn bar takes to fill up to where it is
local CHIPS_PER_ROW = 3

function Actor.new(clock: Clock.Clock, world: Frame, overlays: Frame, info: Info, home: Vector2): Actor
	local color = Theme.ELEMENT_COLOR[info.element] or Color3.new(0.8, 0.8, 0.8)
	local facing = if info.side == "A" then 1 else -1

	local sheet = Sprites.grown(Sprites.get(info.defId, info.skin), Manifests.scaleOf(info.defId))
	local giant = sheet ~= nil and (sheet.bodyHeight or 0) > 1.5 * HEIGHT

	-- An ellipse in whole art pixels.
	local shadow = Theme.frame(world, {
		Name = info.id .. "_Shadow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(if giant then 136 else 68, 14),
		BackgroundTransparency = 1,
		ZIndex = 1,
	})
	for i, inset in { 20, 8, 2, 0, 2, 8, 20 } do
		Theme.frame(shadow, {
			Position = UDim2.fromOffset(inset, (i - 1) * 2),
			Size = UDim2.new(1, -2 * inset, 0, 2),
			BackgroundColor3 = Theme.OUTLINE,
			BackgroundTransparency = 0.5,
		})
	end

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

	-- Overhead, from the bottom up: turn bar, health bar with the element, status chips.
	local overlay = Theme.frame(overlays, {
		Name = info.id .. "_Overlay",
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(BAR_WIDTH, BAR_HEIGHT),
		BackgroundTransparency = 1,
	})
	local bar = HealthBar.new(clock, overlay, info.side == "B", false, {
		Name = "Hp",
		Position = UDim2.fromOffset(26, 6),
		Size = UDim2.fromOffset(BAR_WIDTH - 26, 22),
	})
	-- Shares its upper edge with the health bar.
	local turnBar = Theme.frame(overlay, {
		Name = "TurnBar",
		Position = UDim2.fromOffset(26, 26),
		Size = UDim2.fromOffset(BAR_WIDTH - 26, 8),
		BackgroundColor3 = Theme.OUTLINE,
	})
	local turnInside = Theme.frame(turnBar, {
		Position = UDim2.fromOffset(2, 2),
		Size = UDim2.new(1, -4, 1, -4),
		BackgroundColor3 = Theme.EMPTY,
	})
	local turnFill = Theme.frame(turnInside, {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Theme.TURN,
	})
	Icons.glyph(overlay, info.element, { Name = "Element", Size = Icons.GLYPH, ZIndex = 5 })
	local chips = Theme.frame(overlay, {
		Name = "Statuses",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromOffset(0, 2),
		Size = UDim2.fromOffset(BAR_WIDTH, 24),
		BackgroundTransparency = 1,
	})
	local stateLabel = Theme.label(overlays, {
		Name = info.id .. "_State",
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.fromOffset(120, 14),
		Text = "",
		TextColor3 = Color3.fromRGB(120, 230, 255),
	})
	local marker = Theme.frame(overlays, {
		Name = info.id .. "_Marker",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(72, 8),
		BackgroundColor3 = Theme.OUTLINE,
		Visible = false,
	})
	Theme.frame(marker, {
		Position = UDim2.fromOffset(2, 2),
		Size = UDim2.new(1, -4, 1, -4),
		BackgroundColor3 = Theme.GOLD,
	})
	local image: ImageLabel?, white: ImageLabel? = nil, nil
	local whites: { any } = {}
	local outlines: { ImageLabel } = {}
	if sheet then
		body.Visible, head.Visible = false, false
		whites = Sprites.whites(sheet) -- kept here, so no hit ever waits for them
		local silhouette = whites[1]
		local function layer(content: any, z: number): ImageLabel
			local label = Instance.new("ImageLabel")
			label.BackgroundTransparency = 1
			label.AnchorPoint = Vector2.new(0.5, sheet.feetY / sheet.cell)
			label.Position = UDim2.fromScale(0.5, 1)
			label.Size = UDim2.fromOffset(sheet.displaySize, sheet.displaySize)
			Sprites.setResample(label, sheet)
			label.ImageContent = content
			label.ZIndex = z
			label.Parent = root
			return label
		end
		for i, offset in { Vector2.new(-2, 0), Vector2.new(2, 0), Vector2.new(0, -2), Vector2.new(0, 2) } do
			local outline = layer(silhouette, 1)
			outline.Position += UDim2.fromOffset(offset.X, offset.Y)
			outline.ImageColor3 = Theme.OUTLINE
			outlines[i] = outline
		end
		image = layer(sheet.content, 2)
		white = layer(silhouette, 3);
		(white :: ImageLabel).Visible = false

		local formId = Manifests.otherForm(info.defId)
		local other = if formId then Sprites.get(formId, info.skin) else nil
		if other then -- drawn now, so the change doesn't stutter
			Sprites.whites(other)
			Sprites.spare(other)
		end
	end

	local self = setmetatable({
		info = info,
		clock = clock,
		facing = facing,
		look = facing,
		style = Theme.style(Manifests.artOf(info.defId), info.element),
		sprite = sheet,
		whites = whites,
		formId = nil :: string?,
		image = image,
		white = white,
		poseAt = clock.now,
		idle = if sheet then Idle.rhythm(info.defId, sheet.poses.IDLE) else nil,
		shownCell = -1,
		shownLook = 0,
		shownSheet = nil :: Sprites.Sheet?,
		shownSize = nil :: Vector2?,
		shownAnchor = nil :: Vector2?,
		shownPage = 1,
		seen = true,
		painted = -1,
		paintedFade = 0,
		tinted = false,
		clip = nil :: MoveClip.Clip?,
		depth = nil :: number?,
		spotlit = true,
		shown = true,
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
		statusFx = StatusFx.new(root),
		color = color,
		root = root,
		body = body,
		head = head,
		arm = arm,
		shadow = shadow,
		overlay = overlay,
		bar = bar,
		turnFill = turnFill,
		turnShare = 0,
		turnMotion = nil :: Clock.Anim?,
		chips = chips,
		chipsHeight = 0,
		close = false,
		lowered = 0,
		statusVersion = 0,
		stateLabel = stateLabel,
		marker = marker,
		outlines = outlines,
		aura = nil :: ImageLabel?,
		auraShown = 0,
		takeOff = if sheet then Sprites.wear(sheet) else function(_: boolean?) end,
		active = false,
	}, Actor)
	self:setPose("IDLE")
	self:setPos(home)
	self:setHp(info.hp)
	self:showTrick()
	root.Destroying:Once(function()
		self.takeOff()
	end)
	return self
end

-- Draws every sheet `new` will ask for, and calls `rest` after each: a big one takes a
-- phone several frames, so the battle screen spreads them out behind its loading text.
-- Not the effects: they come and go with each move (Player.prepare).
function Actor.load(defId: string, skin: Sprites.Skin?, rest: () -> ())
	local sheet = Sprites.get(defId, skin)
	rest()
	if not sheet then
		return
	end
	Sprites.whites(sheet, rest)
	local formId = Manifests.otherForm(defId)
	local other = if formId then Sprites.get(formId, skin) else nil
	if other then
		rest()
		Sprites.whites(other, rest)
	end
end

-- An enemy with a passive keeps a chip that explains it (StatusTips).
function Actor.showTrick(self: Actor)
	local mob = Mobs.byId[self.info.defId]
	if mob and mob.passive then
		self:setStatus("TRICK", true)
	end
end

-- Standing height on the canvas.
function Actor.height(self: Actor): number
	return if self.sprite then self.sprite.bodyHeight or HEIGHT else HEIGHT
end

-- Just above the health bar and status chips, where callouts go.
function Actor.labelTop(self: Actor): Vector2
	return self.pos - Vector2.new(0, self:height() + 8 + BAR_HEIGHT + self.chipsHeight - self.lowered)
end

-- From the feet to the foot of the health bar.
local function barFoot(self: Actor): number
	local lying = self.pose == "KNOCKDOWN" or self.pose == "KO"
	return if lying then math.max(50, self:height() * 0.36) else self:height() + 4
end

-- The top of the health bar and its chips, where they belong.
function Actor.barTop(self: Actor): Vector2
	return self.pos - Vector2.new(0, barFoot(self) + BAR_HEIGHT + self.chipsHeight)
end

-- An attacker in front of its target drops its own bar, which would cover the other.
function Actor.setClose(self: Actor, close: boolean)
	if close ~= self.close then
		self.close = close
		self:refreshOverlay()
	end
end

-- Moves the bar down over the body, but never past the middle of it.
function Actor.lowerBar(self: Actor, by: number)
	by = math.clamp(math.round(by), 0, self:height() * 0.7)
	if by ~= self.lowered then
		self.lowered = by
		self:placeBar()
	end
end

function Actor.placeBar(self: Actor)
	self.overlay.Position = UDim2.fromOffset(self.pos.X, self.pos.Y - barFoot(self) + self.lowered)
end

function Actor.setPos(self: Actor, pos: Vector2)
	self.pos = pos
	local lying = self.pose == "KNOCKDOWN" or self.pose == "KO"
	self.root.Position = UDim2.fromOffset(pos.X, pos.Y + (if lying and not self.sprite then 22 else 0))
	-- A unit playing its move stands in front of its row, with room behind it
	-- for clones and held effects (Fx.attach).
	self.root.ZIndex = 10
		+ math.floor(math.max(pos.Y, self.depth or 0) / 8)
		+ (if self.spotlit then 100 else 0)
		+ (if self.pose == "MOVE" then 3 else 0)
	self.shadow.Position = UDim2.fromOffset(pos.X, self.home.Y)
	self:placeBar()
	self.stateLabel.Position = UDim2.fromOffset(pos.X, pos.Y + 6)
	self.marker.Position = UDim2.fromOffset(self.home.X, self.home.Y + 10)
end

local POSE_ROTATION: { [Pose]: number } = {
	IDLE = 0,
	DASH = 14,
	ATTACK = -6,
	WINDUP = -16,
	CHASE = 10,
	CAST = 0,
	HURT = -10,
	AIR = -30,
	KNOCKDOWN = -90,
	KNOCKBACK = -22,
	KO = -90,
	MOVE = 0,
}

function Actor.setPose(self: Actor, pose: Pose)
	self.pose = pose
	self.clip = nil
	self.depth = nil
	self.poseAt = self.clock.now
	if self.sprite then
		self:updateFrame()
		self:setPos(self.pos)
		return
	end
	self.root.Rotation = POSE_ROTATION[pose] * self.look
	self.arm.Visible = pose == "ATTACK" or pose == "CAST" or pose == "CHASE"
	self.arm.Size = if pose == "CAST" then UDim2.fromOffset(26, 26) else UDim2.fromOffset(40, 12)
	self:setPos(self.pos)
end

-- Plays one of the unit's own move clips. Any later setPose ends it.
function Actor.playClip(self: Actor, clip: MoveClip.Clip)
	self:setPose("MOVE")
	self.clip = clip
	self:updateFrame()
end

-- The effect that belongs to the form or the status it is in now, or none.
local function changeAura(self: Actor)
	if self.aura then
		self.aura:Destroy()
		self.aura = nil
	end
	local sheet = self.sprite
	local aura = if sheet then sheet.aura else nil
	if not sheet or not aura or (aura.status and not self.statuses[aura.status]) then
		return
	end
	local label = Instance.new("ImageLabel")
	label.Name = "Aura"
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.BackgroundTransparency = 1
	local size = sheet.effects[aura.effect].display * (aura.scale or 1)
	label.Size = UDim2.fromOffset(size, size)
	label.Visible = false
	label.ZIndex = 0
	label.Destroying:Once(Sprites.holdEffects(sheet, { aura.effect }))
	label.Parent = self.root
	self.aura, self.auraShown = label, 0
end

-- Hidden while it lies down, is gone for a moment, or plays a move that draws its own.
local function updateAura(self: Actor, sheet: Sprites.Sheet, lying: boolean)
	local label, aura = self.aura, sheet.aura
	if not label or not aura then
		return
	end
	local visible = self.alive and self.seen and not lying and self.pose ~= "KNOCKBACK"
	if visible and self.clip then
		for _, event in self.clip.events do
			-- "bride_slam" is the "bride" doing something
			visible = visible and string.sub(event.effect, 1, #aura.effect) ~= aura.effect
		end
	end
	if label.Visible ~= visible then
		label.Visible = visible
	end
	if not visible then
		return
	end
	local anim = sheet.effects[aura.effect]
	local index = aura.cell or math.floor(self.clock.now * 1000 / aura.ms) % anim.count
	local shown = (index + 1) * self.look
	if shown ~= self.auraShown then
		self.auraShown = shown
		label.Position = UDim2.new(
			0.5,
			(aura.x - sheet.motionCell / 2) * sheet.motionScale * self.look,
			1,
			(aura.y - sheet.motionFeet) * sheet.motionScale
		)
		local size = anim.display * (aura.scale or 1)
		Sprites.showEffect(label, anim, index, self.look, sheet, Vector2.new(size, size))
		if not label:GetAttribute("FxPage") then
			self.auraShown = 0 -- no memory: again with the next frame
		end
	end
	local image = self.image :: ImageLabel
	if label.ImageColor3 ~= image.ImageColor3 then
		label.ImageColor3 = image.ImageColor3
	end
	if label.ImageTransparency ~= image.ImageTransparency then
		label.ImageTransparency = image.ImageTransparency
	end
end

-- Takes on the looks of another form, or its own again. The clip that is playing goes
-- on: the forms of a unit share their timing and the order of their cells.
function Actor.setForm(self: Actor, formId: string?)
	local artId = Manifests.formOf(self.info.defId, formId)
	local sheet = if self.sprite
		then Sprites.grown(Sprites.get(artId, self.info.skin), Manifests.scaleOf(self.info.defId))
		else nil
	self.formId = formId
	if not sheet then
		return -- no room for the picture: it fights on as it looks now
	end
	local takeOff = self.takeOff
	self.takeOff = Sprites.wear(sheet)
	takeOff(true)
	self.sprite = sheet
	self.whites = Sprites.whites(sheet)
	self.shownPage = 1
	self.style = Theme.style(artId, self.info.element)
	local silhouette = self.whites[1]
	for _, outline in self.outlines do
		outline.ImageContent = silhouette
	end
	local image, white = self.image, self.white
	if image and white then
		image.ImageContent = sheet.content
		white.ImageContent = silhouette
	end
	changeAura(self)
	self:updateFrame()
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

-- Appear somewhere at once. Drops any motion, which would drag the unit back.
function Actor.teleport(self: Actor, to: Vector2)
	if self.motion then
		self.motion.cancelled = true
	end
	self:setPos(to)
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

-- Shows the sprite frame for the current pose and time. Called every frame.
function Actor.updateFrame(self: Actor)
	local lying = self.pose == "KNOCKDOWN" or self.pose == "KO"
	self.statusFx:update(self.clock.now, self:height(), lying)
	local sheet = self.sprite
	if not sheet then
		return
	end
	local image = self.image :: ImageLabel
	if self.alive then
		-- Most frames change none of this, so ask nothing of Roblox then.
		local painted = (if self.spotlit then 1 else 0) + (if self.active then 2 else 0)
		local fresh = painted ~= self.painted
		local tinted = next(self.statusFx.pieces) ~= nil
		if fresh or tinted or self.tinted then
			local shade = if self.spotlit then 1 else 0.38
			image.ImageColor3 = Color3.new():Lerp(self.statusFx:tint(self.clock.now), shade)
		end
		-- Half there while a dodge is ready.
		local faded = if self.statuses.DODGE then 0.25 + 0.12 * math.sin(self.clock.now * 5) else 0
		if fresh or faded ~= self.paintedFade then
			image.ImageTransparency = faded
			for _, outline in self.outlines do
				outline.ImageColor3 = if self.active and self.spotlit then Theme.AURA else Theme.OUTLINE
				outline.ImageTransparency = faded
			end
		end
		self.painted, self.paintedFade, self.tinted = painted, faded, tinted
	end
	local clip = self.clip or sheet.poses[self.pose] or sheet.poses.IDLE
	local elapsed = self.clock.now - self.poseAt
	if self.pose == "IDLE" and self.idle then
		-- Keep each unit's rhythm across pose changes, even when a whole group recovers together.
		elapsed = Idle.at(self.idle, self.clock.now)
	end
	if self.pose == "IDLE" and self.statuses.FREEZE then
		elapsed = 0 -- frozen stiff
	end
	local seen = not (self.clip and MoveClip.vanished(clip, elapsed))
	if seen ~= self.seen then
		self.seen = seen
		image.Visible = seen
		for _, outline in self.outlines do
			outline.Visible = seen
		end
	end
	updateAura(self, sheet, lying)
	local cellIndex = clip.start + MoveClip.frameAt(clip, elapsed) - 1
	-- Most frames show the same cell as the last.
	if cellIndex == self.shownCell and self.look == self.shownLook and sheet == self.shownSheet then
		return
	end
	local offset, size, anchor, shape, page = Sprites.bodyCell(cellIndex, sheet, self.look, sheet.displaySize)
	local reshaped = sheet ~= self.shownSheet or size ~= self.shownSize or anchor ~= self.shownAnchor
	local turned = page ~= self.shownPage
	self.shownCell, self.shownLook, self.shownSheet, self.shownSize = cellIndex, self.look, sheet, size
	self.shownAnchor, self.shownPage = anchor, page
	local function show(label: ImageLabel, content: any)
		label.ImageRectOffset = offset
		if reshaped then
			label.ImageRectSize, label.AnchorPoint, label.Size = size, anchor, shape
		end
		if turned then
			label.ImageContent = content
		end
	end
	local silhouette = self.whites[page]
	show(image, Sprites.page(sheet, page))
	if sheet.rects then -- the silhouettes are smaller pictures
		offset, size, anchor, shape = Sprites.bodyCell(cellIndex, sheet, self.look, sheet.displaySize, true)
	end
	show(self.white :: ImageLabel, silhouette)
	for _, outline in self.outlines do
		show(outline, silhouette)
	end
end

function Actor.setLook(self: Actor, look: number)
	self.look = if look >= 0 then 1 else -1
	self:setPose(self.pose)
end

function Actor.destroy(self: Actor)
	if self.motion then
		self.motion.cancelled = true
	end
	for _, inst in { self.root, self.shadow, self.overlay, self.stateLabel, self.marker } :: { Instance } do
		inst:Destroy()
	end
end

function Actor.refreshOverlay(self: Actor)
	local visible = self.shown and self.alive and self.spotlit
	self.overlay.Visible = visible and not self.close
	self.stateLabel.Visible = visible
end

-- Units outside the current action darken and drop their labels, so the eye
-- stays on the fighters.
function Actor.setSpotlit(self: Actor, spotlit: boolean)
	if self.spotlit == spotlit then
		return
	end
	self.spotlit = spotlit
	if not self.image then -- sprites are tinted in updateFrame
		local shade = if spotlit then 1 else 0.38
		self.body.BackgroundColor3 = Color3.new():Lerp(self.color, shade)
		self.head.BackgroundColor3 = Color3.new():Lerp(Color3.fromRGB(250, 220, 190), shade)
	end
	self:refreshOverlay()
	self:setPos(self.pos)
end

function Actor.setVisible(self: Actor, visible: boolean)
	self.shown = visible
	self.root.Visible = visible
	self:refreshOverlay()
end

function Actor.flash(self: Actor)
	local white = self.white
	if white then
		white.Visible = true
		self.clock:animate(0.07, "linear", function(a)
			white.Visible = a < 1
		end)
		return
	end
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
	self.bar:set(hp, self.shield, self.maxHp)
end

function Actor.setShield(self: Actor, value: number)
	self.shield = value
	self.bar:set(self.hp, value, self.maxHp)
end

-- How full the turn bar is, 0 to 1. A turn that was taken empties it at once.
function Actor.setTurn(self: Actor, share: number)
	local from = self.turnShare
	self.turnShare = share
	if self.turnMotion then
		self.turnMotion.cancelled = true
		self.turnMotion = nil
	end
	local function show(value: number)
		self.turnFill.Size = UDim2.new(0, math.floor(value * (BAR_WIDTH - 30) / 2 + 0.5) * 2, 1, 0)
		self.turnFill.BackgroundColor3 = if value >= 1 then Theme.TURN_FULL else Theme.TURN
	end
	if share <= from then
		show(share)
		return
	end
	self.turnMotion = self.clock:animate(TURN_SECONDS, "linear", function(a)
		show(from + (share - from) * a)
	end)
end

function Actor.drawStatuses(self: Actor)
	self.statusVersion += 1
	self.chipsHeight = StatusChips.draw(self.chips, self.statuses, CHIPS_PER_ROW, true)
end

-- `details` is only needed when a status starts or refreshes.
function Actor.setStatus(self: Actor, status: string, on: boolean, details: StatusChips.Status?)
	if on == false and not self.statuses[status] then
		return
	end
	self.statuses[status] = if on then details or { turns = 0, stacks = 1, value = 0 } else nil
	self.statusFx:set(status, on)
	self:drawStatuses()
	local aura = if self.sprite then self.sprite.aura else nil
	if aura and aura.status == status and on ~= (self.aura ~= nil) then
		changeAura(self)
	end
	if status == "SHIELD" and not on then
		self:setShield(0)
	end
end

-- These wait for the turns they cost instead of counting down. A Lifeline counts rounds.
local WAITS: { [string]: boolean } = { STUN = true, CHARM = true, FREEZE = true, SLEEP = true, LIFELINE = true }

-- The sim counts durations down at the start of the unit's turn and only logs the
-- ones that end, so keep count here.
function Actor.countDownStatuses(self: Actor)
	for id, status in self.statuses do
		if not WAITS[id] then
			status.turns = math.max(0, status.turns - 1)
		end
	end
	self:drawStatuses()
end

-- The same for what counts rounds, as one begins.
function Actor.countDownRounds(self: Actor)
	local line = self.statuses.LIFELINE
	if line then
		line.turns = math.max(0, line.turns - 1)
		self:drawStatuses()
	end
end

function Actor.setComboState(self: Actor, state: string?)
	self.comboState = state
	self.stateLabel.Text = if state then Theme.STATE_LABEL[state] or state else ""
end

function Actor.setActive(self: Actor, active: boolean)
	self.marker.Visible = active
	self.active = active
end

function Actor.kill(self: Actor)
	self.alive = false
	self.painted = -1 -- it fades from here on, and has to come back if it is revived
	for _, outline in self.outlines do
		outline.ImageColor3 = Theme.OUTLINE
	end
	self.airborne = false
	self:setPose("KO")
	-- Units KO'd mid-air fall to the ground.
	self:moveTo(Vector2.new(self.pos.X, self.home.Y), 0.25, "inQuad")
	self:setComboState(nil)
	table.clear(self.statuses)
	self.statusFx:clear()
	local aura = if self.sprite then self.sprite.aura else nil
	if aura and aura.status then
		changeAura(self)
	end
	self:drawStatuses()
	self:refreshOverlay()
	local body, head, image = self.body, self.head, self.image
	self.clock:animate(0.4, "linear", function(a)
		if self.alive then
			return -- already back on its feet
		end
		body.BackgroundTransparency = a * 0.6
		head.BackgroundTransparency = a * 0.6
		if image then
			image.ImageTransparency = a * 0.6
			for _, outline in self.outlines do
				outline.ImageTransparency = a * 0.6
			end
		end
	end)
	self.shadow.Visible = false
end

-- Gets up again with `hp`.
function Actor.revive(self: Actor, hp: number)
	self.alive = true
	self.body.BackgroundTransparency, self.head.BackgroundTransparency = 0, 0
	self.shadow.Visible = true
	self:setPose("IDLE")
	self:teleport(self.home)
	self:setShield(0)
	self:setTurn(0)
	self:setHp(hp)
	self:showTrick()
	self:refreshOverlay()
end

return Actor
