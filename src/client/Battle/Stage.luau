--!strict
-- The battle's 960×540 reference canvas, with layers for the world, effects,
-- overhead widgets and HUD. It makes its own ScreenGui, letterboxed and scaled
-- to any screen, or goes inside a frame that is already scaled.

local Players = game:GetService("Players")

local Clock = require("./Clock")
local Theme = require("./Theme")

-- `center` is the canvas point in the middle of the shot.
type View = { center: Vector2, zoom: number }

local REST: View = { center = Vector2.new(480, 270), zoom = 1 }
-- Where that point sits on screen when zoomed in: a bit high, clear of the move bar.
local AIM = Vector2.new(480, 235)
local CAMERA_SPEED = 9

local Stage = {}
Stage.__index = Stage

export type Stage = typeof(setmetatable(
	{} :: {
		gui: ScreenGui?, -- nil inside a frame
		canvas: Frame,
		scale: UIScale,
		camera: Frame,
		cameraScale: UIScale,
		view: View,
		viewGoal: View,
		world: Frame,
		fx: Frame,
		overlays: Frame,
		hud: Frame,
		dim: Frame,
		scenery: { [Frame]: Color3 }, -- colours before `setTint`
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

local function makeGui(): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = "Battle"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	Theme.frame(gui, { Name = "Letterbox", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0) })
	return gui
end

function Stage.new(clock: Clock.Clock, parent: Frame?): Stage
	local gui = if parent then nil else makeGui()
	-- Inside a frame there is no letterbox: the scenery runs past the canvas.
	local bleed = if parent then Vector2.new(160, 90) else Vector2.zero

	local canvas = Theme.frame((parent or gui) :: Instance, {
		Name = "Canvas",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(Theme.CANVAS.X, Theme.CANVAS.Y),
		BackgroundColor3 = Color3.fromRGB(40, 50, 90),
		ClipsDescendants = parent == nil,
		ZIndex = 2,
	})
	local scale = Instance.new("UIScale")
	scale.Parent = canvas

	-- Everything the camera moves: backdrop, units, effects. The HUD stays put.
	local camera = layer(canvas, "Camera", 1)
	local zoom = Instance.new("UIScale")
	zoom.Parent = camera

	-- Backdrop: sky gradient, distant hills, ground.
	local sky = Theme.frame(camera, {
		Name = "Sky",
		Position = UDim2.fromOffset(-bleed.X, -bleed.Y),
		Size = UDim2.new(1, bleed.X * 2, 1, bleed.Y * 2),
		BackgroundColor3 = Color3.new(1, 1, 1),
	})
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(Color3.fromRGB(56, 70, 130), Color3.fromRGB(210, 140, 120))
	gradient.Parent = sky
	for i, x in { 80, 300, 560, 820 } do
		Theme.frame(camera, {
			Name = "Hill",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromOffset(x, Theme.GROUND_Y - 30),
			Size = UDim2.fromOffset(260 + i * 20, 70 + (i % 2) * 30),
			BackgroundColor3 = Color3.fromRGB(70, 60, 100),
		})
	end
	Theme.frame(camera, {
		Name = "Ground",
		Position = UDim2.fromOffset(-bleed.X, Theme.GROUND_Y - 50),
		Size = UDim2.new(1, bleed.X * 2, 0, Theme.CANVAS.Y - Theme.GROUND_Y + 50 + bleed.Y),
		BackgroundColor3 = Color3.fromRGB(92, 78, 70),
	})
	Theme.frame(camera, {
		Name = "GroundEdge",
		Position = UDim2.fromOffset(-bleed.X, Theme.GROUND_Y - 50),
		Size = UDim2.new(1, bleed.X * 2, 0, 4),
		BackgroundColor3 = Color3.fromRGB(120, 104, 90),
	})
	local scenery: { [Frame]: Color3 } = {}
	for _, piece in camera:GetChildren() do
		if piece:IsA("Frame") then
			scenery[piece] = piece.BackgroundColor3
		end
	end

	local world = layer(camera, "World", 10)
	local dim = Theme.frame(camera, {
		Name = "Dim",
		Position = UDim2.fromOffset(-bleed.X, -bleed.Y),
		Size = UDim2.new(1, bleed.X * 2, 1, bleed.Y * 2),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		ZIndex = 9,
	})
	local fx = layer(camera, "Fx", 20)
	local overlays = layer(camera, "Overlays", 30)
	local hud = layer(canvas, "Hud", 40)

	local self = setmetatable({
		gui = gui,
		canvas = canvas,
		scale = scale,
		camera = camera,
		cameraScale = zoom,
		view = REST,
		viewGoal = REST,
		world = world,
		fx = fx,
		overlays = overlays,
		hud = hud,
		dim = dim,
		scenery = scenery,
		clock = clock,
		shakeAmount = 0 :: number,
		calm = false,
	}, Stage)

	if gui then
		gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			self:fit()
		end)
		gui.Parent = (Players.LocalPlayer :: Player):WaitForChild("PlayerGui")
		self:fit()
	end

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
			self.canvas.Position =
				UDim2.new(0.5, math.sin(t * 1.7) * self.shakeAmount, 0.5, math.cos(t * 2.3) * self.shakeAmount)
			self.shakeAmount *= 0.85
		else
			self.shakeAmount = 0
			self.canvas.Position = UDim2.fromScale(0.5, 0.5)
		end
	end)
	return self
end

-- Colours the scenery, e.g. Data/Stages `tint`. White is the normal look.
function Stage.setTint(self: Stage, tint: Color3)
	for piece, color in self.scenery do
		piece.BackgroundColor3 = Color3.new(color.R * tint.R, color.G * tint.G, color.B * tint.B)
	end
end

function Stage.fit(self: Stage)
	local size = if self.gui then self.gui.AbsoluteSize else Vector2.zero
	if size.X > 0 and size.Y > 0 then
		self.scale.Scale = math.min(size.X / Theme.CANVAS.X, size.Y / Theme.CANVAS.Y)
	end
end

function Stage.setView(self: Stage, view: View)
	self.view = view
	self.cameraScale.Scale = view.zoom
	local corner = self:toScreen(Vector2.zero)
	self.camera.Position = UDim2.fromOffset(corner.X, corner.Y)
end

-- Where a world point is on the HUD layer right now.
function Stage.toScreen(self: Stage, point: Vector2): Vector2
	local zoom, size = self.view.zoom, Theme.CANVAS
	local corner = AIM - self.view.center * zoom
	-- Never show past the edge of the backdrop.
	return Vector2.new(math.clamp(corner.X, size.X * (1 - zoom), 0), math.clamp(corner.Y, size.Y * (1 - zoom), 0))
		+ point * zoom
end

-- Glides to a shot; no arguments means back to the whole arena.
function Stage.look(self: Stage, center: Vector2?, zoom: number?)
	self.viewGoal = if center and zoom and zoom > 1 and not self.calm then { center = center, zoom = zoom } else REST
end

function Stage.shake(self: Stage, amount: number)
	if not self.calm then
		self.shakeAmount = math.max(self.shakeAmount, amount)
	end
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
	(self.gui or self.canvas :: Instance):Destroy()
end

return Stage
