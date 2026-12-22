--!strict
-- Shared touch, mouse, keyboard and gamepad handling for everything tappable.

local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Shapes = require("./Shapes")
local Sound = require("./Sound")
local Theme = require("./Theme")

local Press = {}

export type Handlers = {
	down: ((boolean) -> ())?, -- finger or key is on it
	hover: ((boolean) -> ())?, -- mouse over it, or selected with a gamepad
	press: () -> (), -- may yield
	enabled: (() -> boolean)?,
	denied: (() -> ())?, -- pressed while not enabled
	quiet: boolean?, -- plays its own sound
}

local selection: GuiObject? = nil

-- Drawn by Roblox around whatever is selected with a gamepad or arrow keys.
local function selectionFrame(): GuiObject
	local frame = selection
	if not frame then
		frame = Shapes.brackets(nil :: any, Theme.GOLD, { Name = "Selection" })
		selection = frame
	end
	return frame :: GuiObject
end

local function isTap(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
		or input.KeyCode == Enum.KeyCode.ButtonA
		or input.KeyCode == Enum.KeyCode.Return
end

-- An invisible button that fills `Size`; draw on top of it.
function Press.button(name: string): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundTransparency = 1
	button.BorderSizePixel = 0
	button.SelectionImageObject = selectionFrame()
	return button
end

function Press.bind(button: GuiButton, handlers: Handlers)
	local held = false
	local function setHeld(on: boolean)
		if held ~= on then
			held = on
			if handlers.down then
				handlers.down(on)
			end
		end
	end
	local function setHover(on: boolean)
		if handlers.hover then
			handlers.hover(on)
		end
	end
	button.InputBegan:Connect(function(input)
		if isTap(input) and (not handlers.enabled or handlers.enabled()) then
			setHeld(true)
		end
	end)
	button.InputEnded:Connect(function(input)
		if isTap(input) then
			setHeld(false)
		end
	end)
	button.MouseEnter:Connect(function()
		setHover(true)
	end)
	button.MouseLeave:Connect(function()
		setHeld(false)
		setHover(false)
	end)
	button.SelectionGained:Connect(function()
		setHover(true)
	end)
	button.SelectionLost:Connect(function()
		setHeld(false)
		setHover(false)
	end)
	button.Activated:Connect(function()
		if handlers.enabled and not handlers.enabled() then
			Sound.deny()
			if handlers.denied then
				handlers.denied()
			end
			return
		end
		if not handlers.quiet then
			Sound.tap()
		end
		handlers.press()
	end)
end

-- Puts the gamepad cursor on a button. Does nothing for touch and mouse.
function Press.focus(button: GuiObject)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = button
	end
end

return Press
