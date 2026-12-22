--!strict
-- Controls a player changes: switch, slider and text box.

local UserInputService = game:GetService("UserInputService")

local Label = require("./Label")
local Motion = require("./Motion")
local Press = require("./Press")
local Props = require("./Props")
local Shapes = require("./Shapes")
local Sound = require("./Sound")
local Theme = require("./Theme")

local Inputs = {}

export type Toggle = { root: TextButton, set: (on: boolean) -> () }

-- An on/off switch. Options: on, onChange(on).
function Inputs.toggle(parent: Instance, props: Props.Props): Toggle
	local root = Press.button("Toggle")
	root.Size = UDim2.fromOffset(92, 44)
	Props.apply(root, props, { "on", "onChange" })
	local on = props.on == true
	local track = Shapes.box(root, { tone = "panel" })
	local word = Label.heading(root, "", { Size = UDim2.new(1, -44, 1, 0), TextSize = Theme.SMALL })
	local knob = Instance.new("Frame")
	knob.Name = "Knob"
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.BackgroundTransparency = 1
	knob.Size = UDim2.fromOffset(38, 40)
	knob.ZIndex = 2
	knob.Parent = root
	local face = Shapes.box(knob, { tone = "quiet", lip = 2 })

	local function draw()
		Shapes.setBox(track, { tone = if on then "green" else "panel" })
		Shapes.setBox(face, { tone = if on then "gold" else "quiet", lip = 2 })
		word.Text = if on then "ON" else "OFF"
		word.Position = UDim2.fromOffset(if on then 6 else 40, 0)
		word.TextColor3 = if on then Theme.TEXT else Theme.MUTED
		local goal = if on then 71 else 21
		local from = knob.Position.X.Offset
		Motion.run(knob, "position", if from == 0 then 0 else 0.14, "outBack", function(a)
			knob.Position = UDim2.new(0, from + (goal - from) * a, 0.5, 0)
		end)
	end
	draw()
	Press.bind(root, {
		press = function()
			on = not on
			draw()
			Props.call(props.onChange, on)
		end,
	})
	root.Parent = parent
	return {
		root = root,
		set = function(value)
			on = value
			draw()
		end,
	}
end

export type Slider = { root: TextButton, set: (value: number) -> () }

-- Picks 0..1 by dragging, tapping, or left and right on a gamepad.
-- Options: value, steps (default 10), onChange(value) while moving,
-- onDone(value) when let go: save there, not in onChange.
function Inputs.slider(parent: Instance, props: Props.Props): Slider
	local steps = props.steps or 10
	local value = props.value or 0
	local root = Press.button("Slider")
	root.Size = UDim2.fromOffset(280, 44)
	Props.apply(root, props, { "value", "steps", "onChange", "onDone" })
	local track = Instance.new("Frame")
	track.Name = "Track"
	track.BackgroundTransparency = 1
	track.Position = UDim2.new(0, 0, 0.5, -10)
	track.Size = UDim2.new(1, 0, 0, 20)
	track.Parent = root
	Shapes.box(track, { tone = "panel" })
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = Theme.tone("gold").base
	fill.Position = UDim2.fromOffset(4, 4)
	fill.Parent = track
	local knob = Instance.new("Frame")
	knob.Name = "Knob"
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.BackgroundTransparency = 1
	knob.Size = UDim2.fromOffset(28, 42)
	knob.ZIndex = 2
	knob.Parent = root
	Shapes.box(knob, { tone = "gold", lip = 2 })

	local function draw()
		knob.Position = UDim2.new(value, 14 - 28 * value, 0.5, 0)
		fill.Size = UDim2.new(value, -8 * value, 1, -8)
	end
	local function change(to: number)
		local snapped = math.clamp(math.round(to * steps) / steps, 0, 1)
		if snapped ~= value then
			value = snapped
			draw()
			Sound.play("tap", 0.8 + value * 0.6)
			Props.call(props.onChange, value)
		end
	end
	local function follow(input: InputObject)
		change((input.Position.X - root.AbsolutePosition.X) / math.max(root.AbsoluteSize.X, 1))
	end
	local dragging = false
	local function done()
		Props.call(props.onDone, value)
	end
	root.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			dragging = true
			follow(input)
		elseif input.KeyCode == Enum.KeyCode.DPadLeft or input.KeyCode == Enum.KeyCode.Left then
			change(value - 1 / steps)
			done()
		elseif input.KeyCode == Enum.KeyCode.DPadRight or input.KeyCode == Enum.KeyCode.Right then
			change(value + 1 / steps)
			done()
		end
	end)
	local moved = UserInputService.InputChanged:Connect(function(input)
		local kind = input.UserInputType
		if dragging and (kind == Enum.UserInputType.MouseMovement or kind == Enum.UserInputType.Touch) then
			follow(input)
		end
	end)
	local ended = UserInputService.InputEnded:Connect(function(input)
		local kind = input.UserInputType
		if dragging and (kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch) then
			dragging = false
			done()
		end
	end)
	root.Destroying:Once(function()
		moved:Disconnect()
		ended:Disconnect()
	end)
	draw()
	root.Parent = parent
	return {
		root = root,
		set = function(to)
			value = math.clamp(to, 0, 1)
			draw()
		end,
	}
end

export type Input = { root: Frame, box: TextBox, text: () -> string, clear: () -> () }

-- One line of typing. Options: placeholder, text, limit (letters), upper
-- (capitals only), onSubmit(text) on Enter.
function Inputs.text(parent: Instance, props: Props.Props): Input
	local root = Instance.new("Frame")
	root.Name = "TextInput"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromOffset(280, 48)
	Props.apply(root, props, { "placeholder", "text", "limit", "upper", "onSubmit" })
	local frame = Shapes.box(root, { tone = "panel" })
	local box = Instance.new("TextBox")
	box.Name = "Entry"
	box.BackgroundTransparency = 1
	box.ClearTextOnFocus = false
	box.Font = Theme.FONT_BODY
	box.PlaceholderColor3 = Theme.tone("quiet").shine
	box.PlaceholderText = props.placeholder or ""
	box.Position = UDim2.fromOffset(16, 0)
	box.Size = UDim2.new(1, -32, 1, 0)
	box.Text = props.text or ""
	box.TextColor3 = Theme.TEXT
	box.TextSize = 22
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.TextTruncate = Enum.TextTruncate.AtEnd
	box.Parent = root
	local limit = props.limit or 30
	box:GetPropertyChangedSignal("Text"):Connect(function()
		local text = if props.upper then string.upper(box.Text) else box.Text
		local cut = utf8.offset(text, limit + 1)
		if cut then
			text = string.sub(text, 1, cut - 1)
		end
		if text ~= box.Text then
			box.Text = text
		end
	end)
	box.Focused:Connect(function()
		Shapes.setBox(frame, { tone = "panel", edge = Theme.GOLD })
	end)
	box.FocusLost:Connect(function(entered)
		Shapes.setBox(frame, { tone = "panel" })
		if entered then
			Props.call(props.onSubmit, box.Text)
		end
	end)
	root.Parent = parent
	return {
		root = root,
		box = box,
		text = function()
			return box.Text
		end,
		clear = function()
			box.Text = ""
		end,
	}
end

return Inputs
