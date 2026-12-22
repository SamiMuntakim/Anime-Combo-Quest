--!strict
-- The battle ScreenGui: a 960×540 reference canvas scaled to fit any screen, with
-- layers for the world, effects, overhead widgets and HUD. Fights always happen
-- inside the canvas; the backdrop and HUD bars reach past it to the screen edges.

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")

local ArenaData = require("./ArenaData")
local Clock = require("./Clock")
local Icons = require("./Icons")
local Sprites = require("./Sprites")
local Theme = require("./Theme")

-- `center` is the canvas point in the middle of the shot.
type View = { center: Vector2, zoom: number }

local REST: View = { center = Vector2.new(480, 270), zoom = 1 }
-- Where that point sits on screen when zoomed in: a bit high, clear of the move bar.
local AIM = Vector2.new(480, 235)
local CAMERA_SPEED = 9

-- Backdrop scaling keeps this line in place, so units always stand on the terrace.
local FLOOR_Y = 350
-- How much of each mirrored side copy can show before a second sun comes into view.
local SIDE_ART = 380
-- Spare art and HUD bar past the screen edges, so shaking never uncovers them.
local BLEED = 24

local Stage = {}
Stage.__index = Stage

export type Stage = typeof(setmetatable(
	{} :: {
		gui: ScreenGui,
		screen: ScreenGui, -- covers the whole device; fills behind the battle and measures the edges
		canvas: Frame,
		scale: UIScale,
		origin: Vector2, -- the canvas corner inside `gui`, in screen pixels
		-- Both in canvas pixels, so they start below zero when the screen is wider or taller.
		full: Rect, -- the whole screen
		safe: Rect, -- the part clear of notches and Roblox's own buttons
		onFit: { () -> () },
		backdrop: Frame,
		camera: Frame,
		cameraScale: UIScale,
		view: View,
		viewGoal: View,
		world: Frame,
		fx: Frame,
		overlays: Frame,
		hud: Frame,
		dim: Frame,
		clock: Clock.Clock,
		shakeAmount: number,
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

function Stage.new(clock: Clock.Clock): Stage
	local gui = Instance.new("ScreenGui")
	gui.Name = "Battle"
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ResetOnSpawn = false
	gui.ClipToDeviceSafeArea = false -- the backdrop and bars run under notches
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local screen = Instance.new("ScreenGui")
	screen.Name = "BattleScreen"
	screen.ScreenInsets = Enum.ScreenInsets.None
	screen.ClipToDeviceSafeArea = false
	screen.ResetOnSpawn = false
	screen.DisplayOrder = -1
	Theme.frame(screen, { Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.OUTLINE })

	local canvas = Theme.frame(gui, {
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

	-- The arena art, with a mirrored copy on each side for screens wider than 16:9.
	local backdrop = Theme.frame(camera, { Name = "SunsetTerrace", BackgroundTransparency = 1 })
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
	local hud = layer(canvas, "Hud", 40)

	local self = setmetatable({
		gui = gui,
		screen = screen,
		canvas = canvas,
		scale = scale,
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
		hud = hud,
		dim = dim,
		clock = clock,
		shakeAmount = 0 :: number,
	}, Stage)

	for _, each in { gui, screen } do
		for _, property in { "AbsoluteSize", "AbsolutePosition" } do
			each:GetPropertyChangedSignal(property):Connect(function()
				self:fit()
			end)
		end
	end
	local playerGui = (Players.LocalPlayer :: Player):WaitForChild("PlayerGui")
	-- Roblox's player list would sit on top of the buttons at the top right.
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
	screen.Parent = playerGui
	gui.Parent = playerGui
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
	local scale = math.min(size.X / canvas.X, size.Y / canvas.Y)
	-- Spare room is split evenly left and right, and above and below the floor line.
	local spare = size / scale - canvas
	local corner = Vector2.new(-spare.X / 2, -spare.Y * FLOOR_Y / canvas.Y)
	local safe = Rect.new(corner, corner + size / scale)
	local fullCorner = corner + (self.screen.AbsolutePosition - self.gui.AbsolutePosition) / scale
	local fullEnd = fullCorner + fullSize / scale
	self.scale.Scale = scale
	self.origin = -corner * scale
	self.canvas.Position = UDim2.fromOffset(self.origin.X, self.origin.Y)
	self.safe = safe
	self.full = Rect.new(fullCorner:Min(safe.Min), fullEnd:Max(safe.Max))

	-- Enlarge the art only when it and its mirrored sides can't cover the arena.
	local half, view = canvas.X / 2, self:arena()
	local art = math.max(
		1,
		(math.max(half - view.Min.X, view.Max.X - half) + BLEED) / (half + SIDE_ART),
		(FLOOR_Y - view.Min.Y) / FLOOR_Y,
		(view.Max.Y - FLOOR_Y) / (canvas.Y - FLOOR_Y)
	)
	self.backdrop.Position = UDim2.fromOffset(half - half * art, FLOOR_Y - FLOOR_Y * art)
	self.backdrop.Size = UDim2.fromOffset(canvas.X * art, canvas.Y * art)

	self:setView(self.view)
	for _, callback in self.onFit do
		callback()
	end
end

-- What the backdrop has to cover: everything below the top bar.
function Stage.arena(self: Stage): Rect
	return Rect.new(self.full.Min.X, self.safe.Min.Y, self.full.Max.X, self.full.Max.Y)
end

-- Runs now and again whenever the screen changes size.
function Stage.whenFit(self: Stage, callback: () -> ())
	table.insert(self.onFit, callback)
	callback()
end

-- Stretches a HUD bar across the whole screen, from canvas height `top` to `bottom`.
-- Bars that touch the top or bottom of the safe area also cover what lies beyond it.
function Stage.spanBar(self: Stage, bar: Frame, top: number, bottom: number)
	local low = if top <= self.safe.Min.Y then self.full.Min.Y - BLEED else top
	local high = if bottom >= self.safe.Max.Y then self.full.Max.Y + BLEED else bottom
	bar.Position = UDim2.fromOffset(self.full.Min.X - BLEED, low)
	bar.Size = UDim2.fromOffset(self.full.Width + 2 * BLEED, high - low)
end

function Stage.setView(self: Stage, view: View)
	self.view = view
	self.cameraScale.Scale = view.zoom
	local corner = self:toScreen(Vector2.zero)
	self.camera.Position = UDim2.fromOffset(corner.X, corner.Y)
end

-- Where a world point is on the HUD layer right now.
function Stage.toScreen(self: Stage, point: Vector2): Vector2
	local zoom, arena = self.view.zoom, self:arena()
	local corner = AIM - self.view.center * zoom
	-- Never show past the edge of the backdrop.
	return Vector2.new(
		math.clamp(corner.X, arena.Max.X * (1 - zoom), arena.Min.X * (1 - zoom)),
		math.clamp(corner.Y, arena.Max.Y * (1 - zoom), arena.Min.Y * (1 - zoom))
	) + point * zoom
end

-- Glides to a shot; no arguments means back to the whole arena.
function Stage.look(self: Stage, center: Vector2?, zoom: number?)
	self.viewGoal = if center and zoom and zoom > 1 then { center = center, zoom = zoom } else REST
end

function Stage.shake(self: Stage, amount: number)
	self.shakeAmount = math.max(self.shakeAmount, amount)
end

-- Home position (feet) of a unit by side and slot.
function Stage.home(side: string, slot: number): Vector2
	local x = Theme.SLOT_X[slot] or Theme.SLOT_X[4]
	if side == "B" then
		x = Theme.CANVAS.X - x
	end
	return Vector2.new(x, Theme.GROUND_Y + (Theme.SLOT_DEPTH[slot] or 0))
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
	self.gui:Destroy()
	self.screen:Destroy()
end

return Stage
