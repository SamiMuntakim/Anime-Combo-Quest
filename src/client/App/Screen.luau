--!strict
-- The device screen: a 960×540 canvas, scaled to fit inside the notch and home
-- bar, with backdrops free to run past its edges.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")

local Label = require("../UI/Label")
local Signal = require("./Signal")
local Theme = require("../UI/Theme")

local Screen = {}

local CORNER_GAP = 8

local corner = 0
local cornerChanged = Signal.new()

export type Mounted = {
	gui: ScreenGui,
	safe: ScreenGui, -- empty; the part of the screen without notches
	canvas: Frame,
	scale: UIScale, -- of the canvas
	layer: (name: string, z: number) -> Frame,
}

-- The one on screen, for anything that needs the device's real size.
Screen.current = nil :: Mounted?

-- Canvas pixels on the left of the top row that Roblox's own menu button
-- covers. Runs fn now and whenever it changes; returns a function that stops it.
function Screen.watchCorner(fn: (number) -> ()): () -> ()
	fn(corner)
	return cornerChanged:connect(fn)
end

local function makeGui(name: string, insets: Enum.ScreenInsets, order: number): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.DisplayOrder = order
	gui.ResetOnSpawn = false
	gui.ScreenInsets = insets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	return gui
end

function Screen.mount(): Mounted
	local playerGui = (Players.LocalPlayer :: Player):WaitForChild("PlayerGui")
	local gui = makeGui("App", Enum.ScreenInsets.None, 1)
	-- Empty; only its size matters. It is the part of the screen without the
	-- notch, rounded corners and home bar.
	local safe = makeGui("AppSafeArea", Enum.ScreenInsets.DeviceSafeInsets, 0)

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = Theme.INK
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(1, 1)
	fill.ZIndex = 0
	fill.Parent = gui

	local canvas = Instance.new("Frame")
	canvas.Name = "Canvas"
	canvas.AnchorPoint = Vector2.new(0.5, 0.5)
	canvas.BackgroundTransparency = 1
	canvas.Position = UDim2.fromScale(0.5, 0.5)
	canvas.Size = UDim2.fromOffset(Theme.CANVAS.X, Theme.CANVAS.Y)
	canvas.Parent = gui
	local scaler = Instance.new("UIScale")
	scaler.Parent = canvas

	local function fit()
		local full, room = gui.AbsoluteSize, safe.AbsoluteSize
		if full.X <= 0 or room.X <= 0 then
			return
		end
		local scale = math.min(room.X / Theme.CANVAS.X, room.Y / Theme.CANVAS.Y)
		local origin = safe.AbsolutePosition - gui.AbsolutePosition
		local center = origin + room / 2
		scaler.Scale = scale
		canvas.Position = UDim2.fromOffset(math.round(center.X), math.round(center.Y))
		Label.setCanvasScale(scale, gui)

		-- Where Roblox's buttons end, if the canvas reaches up to them.
		local left, top = center.X - Theme.CANVAS.X / 2 * scale, center.Y - Theme.CANVAS.Y / 2 * scale
		local free = GuiService.TopbarInset
		local reach = 0
		if top < free.Max.Y then
			reach = math.max(0, (free.Min.X - left) / scale + CORNER_GAP - 12)
		end
		if reach ~= corner then
			corner = reach
			cornerChanged:fire(corner)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	safe:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fit)
	safe.Parent = playerGui
	gui.Parent = playerGui
	fit()

	local mounted: Mounted = {
		gui = gui,
		safe = safe,
		canvas = canvas,
		scale = scaler,
		layer = function(name: string, z: number): Frame
			local frame = Instance.new("Frame")
			frame.Name = name
			frame.BackgroundTransparency = 1
			frame.Size = UDim2.fromScale(1, 1)
			frame.ZIndex = z
			frame.Parent = canvas
			return frame
		end,
	}
	Screen.current = mounted
	return mounted
end

return Screen
