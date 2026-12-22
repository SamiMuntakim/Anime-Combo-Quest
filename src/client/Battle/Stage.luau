--!strict
-- The battle ScreenGui: an 852×480 reference canvas scaled to fit any screen, with
-- layers for the world, effects, overhead widgets and HUD. Fights always happen
-- inside the canvas; the backdrop reaches past it to the screen edges.
--
-- All art is drawn at two canvas pixels per art pixel. The canvas is scaled so that
-- one art pixel covers a whole number of screen pixels, which keeps them all even.
--
-- It makes its own ScreenGuis, or lives in a host's frame, whose scale it undoes.

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")

local ArenaData = require("./ArenaData")
local Clock = require("./Clock")
local Icons = require("./Icons")
local Sprites = require("./Sprites")
local Theme = require("./Theme")

-- `center` is the canvas point in the middle of the shot.
type View = { center: Vector2, zoom: number }

local REST: View = { center = Vector2.new(426, 240), zoom = 1 }
-- Where that point sits on screen when zoomed in: a bit high, clear of the move bar.
local AIM = Vector2.new(426, 210)
local CAMERA_SPEED = 9

-- Where the arena's deck begins. Units stand below this line on every screen.
local FLOOR_Y = 236
-- How much of each mirrored side copy can show before a second moon comes into view.
local SIDE_ART = 350
-- Spare art past the screen edges, so shaking never uncovers them.
local BLEED = 24
-- The canvas may lose this much of its height to get a larger whole-number scale.
-- The HUD hangs from the screen edges, so nothing is cut off.
local SQUEEZE = 1.05
-- Below this many screen pixels per art pixel, rounding down would waste too much
-- of the screen. Those are phones, whose real pixels are far smaller anyway.
local SMALLEST_WHOLE = 3
-- The outermost units stay this far from the screen edge, and never spread out more than this.
local EDGE = 64
local MAX_SPREAD = 1.35

-- Somewhere else to draw: `frame` fills `canvas`, which `scale` sizes. The two
-- ScreenGuis give the size of the screen with and without its notches.
export type Host = { frame: Frame, canvas: Frame, scale: UIScale, full: ScreenGui, safe: ScreenGui }

local Stage = {}
Stage.__index = Stage

export type Stage = typeof(setmetatable(
	{} :: {
		host: Host?,
		gui: ScreenGui, -- the host's, if there is one
		screen: ScreenGui, -- covers the whole device; fills behind the battle and measures the edges
		canvas: Frame,
		scale: UIScale,
		pixel: number, -- screen pixels per art pixel
		origin: Vector2, -- the canvas corner inside whatever it is drawn on
		-- Both in canvas pixels, so they start below zero when the screen is wider or taller.
		full: Rect, -- the whole screen
		safe: Rect, -- the part clear of notches
		onFit: { () -> () },
		backdrop: Frame,
		camera: Frame,
		cameraScale: UIScale,
		view: View,
		viewGoal: View,
		world: Frame,
		fx: Frame,
		overlays: Frame,
		callouts: Frame, -- on the screen, not in the scene
		hud: Frame,
		dim: Frame,
		clock: Clock.Clock,
		shakeAmount: number,
		calm: boolean, -- reduced motion: no shaking and no camera moves
	},
	Stage
))

local function layer(parent: Instance, name: string, z: number): Frame
	return Theme.frame(parent, {
		Name = name,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = z,
	})
end

local function makeGuis(): (ScreenGui, ScreenGui)
	local gui = Instance.new("ScreenGui")
	gui.Name = "Battle"
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets -- nothing sits under Roblox's buttons, top left
	gui.ResetOnSpawn = false
	gui.ClipToDeviceSafeArea = false -- the backdrop runs under notches
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local screen = Instance.new("ScreenGui")
	screen.Name = "BattleScreen"
	screen.ScreenInsets = Enum.ScreenInsets.None
	screen.ClipToDeviceSafeArea = false
	screen.ResetOnSpawn = false
	screen.DisplayOrder = -1
	Theme.frame(screen, { Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.OUTLINE })
	return gui, screen
end

function Stage.new(clock: Clock.Clock, host: Host?): Stage
	local gui: ScreenGui, screen: ScreenGui
	if host then
		gui, screen = host.safe, host.full
	else
		gui, screen = makeGuis()
	end

	local canvas = Theme.frame((if host then host.frame else gui) :: Instance, {
		Name = "Canvas",
		Size = UDim2.fromOffset(Theme.CANVAS.X, Theme.CANVAS.Y),
		BackgroundTransparency = 1,
		ZIndex = 2,
	})
	local scale = Instance.new("UIScale")
	scale.Parent = canvas

	-- Everything the camera moves: backdrop, units, effects. The HUD stays put.
	local camera = layer(canvas, "Camera", 1)
	local zoom = Instance.new("UIScale")
	zoom.Parent = camera

	-- The arena art, with a mirrored copy on each side for very wide screens.
	local backdrop = Theme.frame(camera, { Name = "LanternQuarter", BackgroundTransparency = 1 })
	local art = Sprites.image(ArenaData)
	for side = -1, 1 do
		local mirrored = side ~= 0
		Icons.image(backdrop, {
			Name = if mirrored then "Mirror" else "Art",
			-- Tucked one pixel under the middle copy, so rounding never leaves a seam.
			Position = UDim2.new(side, -side, 0, 0),
			Size = UDim2.fromScale(1, 1),
			ImageContent = art,
			ImageRectOffset = Vector2.new(if mirrored then ArenaData.width else 0, 0),
			ImageRectSize = Vector2.new(if mirrored then -ArenaData.width else ArenaData.width, ArenaData.height),
			ZIndex = if mirrored then 1 else 2,
		})
	end

	local world = layer(camera, "World", 10)
	local dim = Theme.cover(camera, {
		Name = "Dim",
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		ZIndex = 9,
	})
	local fx = layer(camera, "Fx", 20)
	local overlays = layer(camera, "Overlays", 30)
	local callouts = layer(canvas, "Callouts", 35)
	local hud = layer(canvas, "Hud", 40)

	local self = setmetatable({
		host = host,
		gui = gui,
		screen = screen,
		canvas = canvas,
		scale = scale,
		pixel = Theme.PIXEL :: number,
		origin = Vector2.zero,
		full = Rect.new(Vector2.zero, Theme.CANVAS),
		safe = Rect.new(Vector2.zero, Theme.CANVAS),
		onFit = {},
		backdrop = backdrop,
		camera = camera,
		cameraScale = zoom,
		view = REST,
		viewGoal = REST,
		world = world,
		fx = fx,
		overlays = overlays,
		callouts = callouts,
		hud = hud,
		dim = dim,
		clock = clock,
		shakeAmount = 0 :: number,
		calm = false,
	}, Stage)

	for _, each in { gui, screen } do
		for _, property in { "AbsoluteSize", "AbsolutePosition" } do
			each:GetPropertyChangedSignal(property):Connect(function()
				self:fit()
			end)
		end
	end
	if not host then
		local playerGui = (Players.LocalPlayer :: Player):WaitForChild("PlayerGui")
		-- Roblox's player list would sit on top of the buttons at the top right.
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
		screen.Parent = playerGui
		gui.Parent = playerGui
	end
	self:fit()

	-- The camera glides to its goal. It runs on real time, so it keeps moving
	-- through hitstop and slow motion.
	local last = clock.real
	table.insert(clock.onStep, function(c: Clock.Clock)
		local dt = c.real - last
		last = c.real
		local goal, view = self.viewGoal, self.view
		if view ~= goal then
			local a = 1 - math.exp(-CAMERA_SPEED * c.timeScale * dt)
			local center = view.center:Lerp(goal.center, a)
			local z = view.zoom + (goal.zoom - view.zoom) * a
			local arrived = math.abs(z - goal.zoom) < 0.002 and (center - goal.center).Magnitude < 0.5
			self:setView(if arrived then goal else { center = center, zoom = z })
		end
	end)

	-- Screen shake decays every frame.
	table.insert(clock.onStep, function(c: Clock.Clock)
		if self.shakeAmount > 0.1 then
			local t = c.real * 60
			self.canvas.Position = UDim2.fromOffset(
				self.origin.X + math.sin(t * 1.7) * self.shakeAmount,
				self.origin.Y + math.cos(t * 2.3) * self.shakeAmount
			)
			self.shakeAmount *= 0.85
		else
			self.shakeAmount = 0
			self.canvas.Position = UDim2.fromOffset(self.origin.X, self.origin.Y)
		end
	end)
	return self
end

function Stage.fit(self: Stage)
	local size, fullSize = self.gui.AbsoluteSize, self.screen.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 or fullSize.X <= 0 or fullSize.Y <= 0 then
		return
	end
	local canvas = Theme.CANVAS
	local across, down = size.X / canvas.X * Theme.PIXEL, size.Y / canvas.Y * Theme.PIXEL
	local pixel = math.floor(math.min(across, down * SQUEEZE))
	if pixel < SMALLEST_WHOLE then
		pixel = math.min(across, down)
	end
	self.pixel = pixel
	local scale = pixel / Theme.PIXEL
	-- Spare room is split evenly left and right, and above and below the floor line.
	local spare = size / scale - canvas
	local corner = Vector2.new(-spare.X / 2, -spare.Y * FLOOR_Y / canvas.Y)
	local safe = Rect.new(corner, corner + size / scale)
	local fullCorner = corner + (self.screen.AbsolutePosition - self.gui.AbsolutePosition) / scale
	local fullEnd = fullCorner + fullSize / scale
	local host = self.host
	-- A host has a place and a scale of its own. Its frame may be sliding in, so ask the canvas.
	local outer = if host then host.scale.Scale else 1
	local shift = if host then self.gui.AbsolutePosition - host.canvas.AbsolutePosition else Vector2.zero
	self.scale.Scale = scale / outer
	self.origin = (shift - corner * scale) / outer
	self.canvas.Position = UDim2.fromOffset(self.origin.X, self.origin.Y)
	self.safe = safe
	self.full = Rect.new(fullCorner:Min(safe.Min), fullEnd:Max(safe.Max))

	-- Enlarge the art only when it and its mirrored sides can't cover the arena.
	local middle, view = canvas.X / 2, self.full
	local half, above = ArenaData.width / 2 * Theme.PIXEL, ArenaData.floor * Theme.PIXEL
	local below = ArenaData.height * Theme.PIXEL - above
	local art = math.max(
		1,
		(math.max(middle - view.Min.X, view.Max.X - middle) + BLEED) / (half + SIDE_ART),
		(FLOOR_Y - view.Min.Y + BLEED) / above,
		(view.Max.Y - FLOOR_Y + BLEED) / below
	)
	self.backdrop.Position = UDim2.fromOffset(middle - half * art, FLOOR_Y - above * art)
	self.backdrop.Size = UDim2.fromOffset(2 * half * art, (above + below) * art)

	self:setView(self.view)
	for _, callback in self.onFit do
		callback()
	end
end

-- Runs now and again whenever the screen changes size.
function Stage.whenFit(self: Stage, callback: () -> ())
	table.insert(self.onFit, callback)
	callback()
end

-- Colours the scenery, e.g. Data/Stages `tint`. White is the normal look.
function Stage.setTint(self: Stage, tint: Color3)
	for _, piece in self.backdrop:GetChildren() do
		if piece:IsA("ImageLabel") then
			piece.ImageColor3 = tint
		end
	end
end

function Stage.setView(self: Stage, view: View)
	self.view = view
	self.cameraScale.Scale = view.zoom
	local corner = self:toScreen(Vector2.zero)
	self.camera.Position = UDim2.fromOffset(corner.X, corner.Y)
end

-- Where a world point is on the HUD layer, right now or from another view.
function Stage.toScreen(self: Stage, point: Vector2, from: View?): Vector2
	local view = from or self.view
	local zoom, arena = view.zoom, self.full
	local corner = AIM - view.center * zoom
	-- Never show past the edge of the backdrop.
	return Vector2.new(
		math.clamp(corner.X, arena.Max.X * (1 - zoom), arena.Min.X * (1 - zoom)),
		math.clamp(corner.Y, arena.Max.Y * (1 - zoom), arena.Min.Y * (1 - zoom))
	) + point * zoom
end

-- Glides to a shot; no arguments means back to the whole arena.
function Stage.look(self: Stage, center: Vector2?, zoom: number?)
	-- Come to rest where art pixels are whole again.
	local rest = if zoom and self.pixel >= SMALLEST_WHOLE then math.floor(zoom * self.pixel) / self.pixel else zoom
	self.viewGoal = if center and rest and rest > 1 and not self.calm then { center = center, zoom = rest } else REST
end

function Stage.shake(self: Stage, amount: number)
	if not self.calm then
		self.shakeAmount = math.max(self.shakeAmount, amount)
	end
end

-- Home position (feet) of a unit by side and slot. Wider screens spread the teams out.
function Stage.home(self: Stage, side: string, slot: number): Vector2
	local middle = Theme.CANVAS.X / 2
	local room = math.min(middle - self.safe.Min.X, self.safe.Max.X - middle) - EDGE
	local spread = math.clamp(room / Theme.SLOT_X[4], 1, MAX_SPREAD)
	local x = math.floor(Theme.SLOT_X[slot] * spread / 2) * 2
	return Vector2.new(if side == "B" then middle + x else middle - x, Theme.GROUND_Y + Theme.SLOT_DEPTH[slot])
end

function Stage.clearWorld(self: Stage)
	for _, layerFrame in { self.world, self.fx, self.overlays } do
		layerFrame:ClearAllChildren()
	end
	self.dim.BackgroundTransparency = 1
	self:look()
	self:setView(REST)
end

function Stage.destroy(self: Stage)
	if self.host then
		self.canvas:Destroy()
	else
		self.gui:Destroy()
		self.screen:Destroy()
	end
end

return Stage
