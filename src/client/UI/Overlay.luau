--!strict
-- Things that appear over a screen: windows, questions, reward popups, toasts
-- and tooltips. App/Shell gives this module its layer. `back()` closes the top
-- window, so one back button works everywhere.

local Button = require("./Button")
local Icon = require("./Icon")
local Keywords = require("../Battle/Keywords")
local Label = require("./Label")
local Motion = require("./Motion")
local Press = require("./Press")
local Scope = require("./Scope")
local Shapes = require("./Shapes")
local Sound = require("./Sound")
local Theme = require("./Theme")

local Overlay = {}

export type Window = {
	root: Frame, -- the whole screen, shade included
	body: Frame, -- put content here
	size: Vector2, -- of `body`
	scope: Scope.Scope,
	close: () -> (),
	closed: boolean,
	sticky: boolean,
}

local layer: Frame? = nil
local windows: { Window } = {}
local toasts: { Frame } = {}
local tip: { root: Frame, owner: Instance, pinned: boolean }? = nil

local TITLE_BAR = 52

function Overlay.setLayer(frame: Frame)
	layer = frame
	table.clear(windows)
	table.clear(toasts)
	tip = nil
end

local function surface(): Frame
	return assert(layer, "Overlay.setLayer has not been called") :: Frame
end

export type WindowOptions = {
	title: string?,
	tone: string?, -- colour of the title plate, for a rarity or danger; default snow
	size: Vector2,
	sticky: boolean?, -- tapping outside or going back doesn't close it
	onClose: (() -> ())?,
}

-- Opens a window on top of everything. Fill `window.body`.
function Overlay.window(options: WindowOptions): Window
	Overlay.hideTip()
	local scope = Scope.new()
	local root = Instance.new("Frame")
	root.Name = "Window"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = 10 + #windows

	-- Bigger than the canvas, so it also covers the sides of wide phones.
	local shade = Press.button("Shade")
	shade.AnchorPoint = Vector2.new(0.5, 0.5)
	shade.Position = UDim2.fromScale(0.5, 0.5)
	shade.Size = UDim2.fromScale(3, 3)
	shade.BackgroundColor3 = Color3.fromRGB(6, 12, 24)
	shade.BackgroundTransparency = 0.3
	shade.Selectable = false
	shade.Parent = root

	local size = options.size
	local top = if options.title then TITLE_BAR else 0
	local box = Instance.new("Frame")
	box.Name = "Box"
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.5)
	box.Size = UDim2.fromOffset(size.X, size.Y)
	box.BackgroundTransparency = 1
	box.Active = true
	box.ZIndex = 2
	box.SelectionGroup = true
	box.Parent = root
	Shapes.box(box, { tone = "panel" })

	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.Position = UDim2.fromOffset(20, top + 12)
	body.Size = UDim2.fromOffset(size.X - 40, size.Y - top - 32)
	body.Parent = box

	local window: Window
	window = {
		root = root,
		body = body,
		size = Vector2.new(size.X - 40, size.Y - top - 32),
		scope = scope,
		closed = false,
		sticky = options.sticky == true,
		close = function()
			if window.closed then
				return
			end
			window.closed = true
			local at = table.find(windows, window)
			if at then
				table.remove(windows, at)
			end
			scope:clean()
			root:Destroy()
			if options.onClose then
				options.onClose()
			end
		end,
	}
	if options.title then
		local tone = options.tone or "snow"
		local width = math.min(size.X - 100, #options.title * 17 + 90)
		local plate = Shapes.slant(box, {
			tone = tone,
			width = width,
			height = 44,
			lip = 2,
		}, { Name = "TitlePlate", Position = UDim2.fromOffset(-10, -10) })
		Label.heading(plate, options.title, {
			Name = "Title",
			Size = UDim2.new(1, -56, 1, -4),
			Position = UDim2.fromOffset(28, 0),
			TextSize = Theme.HEADING,
			TextColor3 = Theme.inkOn(tone),
			fit = true,
			title = true,
		})
	end
	if not options.sticky then
		Press.bind(shade, {
			quiet = true,
			press = function()
				Sound.back()
				window.close()
			end,
		})
		Button.icon(box, "CLOSE", {
			Name = "Close",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 10, 0, -10),
			ZIndex = 3,
			quietPress = true,
			onPress = function()
				Sound.back()
				window.close()
			end,
		})
	end
	root.Parent = surface()
	table.insert(windows, window)
	Motion.pop(box, 0.86)
	return window
end

function Overlay.top(): Window?
	return windows[#windows]
end

-- Closes the top window, unless it is sticky. False if there was none.
function Overlay.back(): boolean
	local window = windows[#windows]
	if not window then
		return false
	end
	if not window.sticky then
		window.close()
	end
	return true
end

function Overlay.closeAll()
	while #windows > 0 do
		windows[#windows].close()
	end
	Overlay.hideTip()
end

export type Question = {
	title: string,
	text: string,
	yes: string?, -- button words; say what happens ("SALVAGE"), not "OK"
	no: string?,
	danger: boolean?, -- can't be undone
	icon: string?,
}

-- Asks and yields until answered. Closing it means no.
function Overlay.confirm(question: Question): boolean
	local thread = coroutine.running()
	local answer = false
	local window = Overlay.window({
		title = question.title,
		tone = if question.danger then "danger" else nil,
		size = Vector2.new(460, 250),
		onClose = function()
			task.defer(thread, answer)
		end,
	})
	local left = 0
	if question.icon then
		left = 76
		Icon.new(window.body, question.icon, { Size = UDim2.fromOffset(64, 64), Position = UDim2.fromOffset(0, 14) })
	end
	Label.body(window.body, question.text, {
		Position = UDim2.fromOffset(left, 0),
		Size = UDim2.fromOffset(window.size.X - left, 96),
		TextSize = 20,
	})
	Button.new(window.body, {
		Name = "No",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromOffset(200, 52),
		text = question.no or "GO BACK",
		kind = "quiet",
		onPress = window.close,
	})
	local yes = Button.new(window.body, {
		Name = "Yes",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromScale(1, 1),
		Size = UDim2.fromOffset(200, 52),
		text = question.yes or "YES",
		kind = if question.danger then "danger" else "primary",
		onPress = function()
			answer = true
			window.close()
		end,
	})
	Press.focus(yes.root)
	return coroutine.yield()
end

local TOAST: { [string]: { tone: string, icon: string } } = {
	info = { tone = "blue", icon = "INFO" },
	good = { tone = "green", icon = "CHECK" },
	bad = { tone = "red", icon = "CLOSE" },
}

-- A short message at the top that leaves by itself. `kind` is info, good or bad.
function Overlay.toast(text: string, kind: ("info" | "good" | "bad")?)
	local style = TOAST[kind or "info"]
	-- Two at most: a new one pushes the oldest out.
	while #toasts >= 2 do
		(table.remove(toasts, 1) :: Frame):Destroy()
	end
	local width = math.clamp(#text * 9 + 90, 260, 620)
	local root = Instance.new("Frame")
	root.Name = "Toast"
	root.AnchorPoint = Vector2.new(0.5, 0)
	root.BackgroundTransparency = 1
	root.Position = UDim2.new(0.5, 0, 0, 70 + #toasts * 54)
	root.Size = UDim2.fromOffset(width, 48)
	root.ZIndex = 100
	Shapes.box(root, { tone = style.tone })
	Icon.new(root, style.icon, { Position = UDim2.fromOffset(12, 8) })
	Label.body(root, text, {
		Position = UDim2.fromOffset(54, 4),
		Size = UDim2.new(1, -66, 1, -8),
		TextSize = 18,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	root.Parent = surface()
	table.insert(toasts, root)
	Motion.slide(root, 0, -40, 0.18)
	if kind == "bad" then
		Sound.deny()
	end
	task.delay(2.6 + #text * 0.03, function()
		local at = table.find(toasts, root)
		if at then
			table.remove(toasts, at)
			root:Destroy()
		end
	end)
end

function Overlay.hideTip()
	if tip then
		tip.root:Destroy()
		tip = nil
	end
end

-- Draws the box beside `target`. `pinned` ones stay until the next tap.
local function show(target: GuiObject, title: string, text: string, explain: boolean, pinned: boolean)
	Overlay.hideTip()
	local canvas = surface()
	local scale = canvas.AbsoluteSize.X / Theme.CANVAS.X
	local at = (target.AbsolutePosition - canvas.AbsolutePosition) / scale
	local size = target.AbsoluteSize / scale
	if explain then
		local about = Keywords.lines(text)
		if #about > 0 then
			text = `{text}\n\n{table.concat(about, "\n")}`
		end
	end
	local width = if explain and #text > 260 then 400 else 280
	local lines = 0
	for _, line in string.split(text, "\n") do
		lines += math.max(1, math.ceil(#line * 8.4 / (width - 28)))
	end
	local height = 44 + lines * 18

	local root = Instance.new("Frame")
	root.Name = "Tip"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = 90
	if pinned then
		local catcher = Press.button("Catcher")
		catcher.Size = UDim2.fromScale(3, 3)
		catcher.Position = UDim2.fromScale(-1, -1)
		catcher.Selectable = false
		catcher.Parent = root
		Press.bind(catcher, { quiet = true, press = Overlay.hideTip })
	end

	local below = at.Y + size.Y + 8 + height < Theme.CANVAS.Y
	local x = math.clamp(at.X + size.X / 2 - width / 2, 8, Theme.CANVAS.X - width - 8)
	local box = Instance.new("Frame")
	box.Name = "Box"
	box.BackgroundTransparency = 1
	box.Position = UDim2.fromOffset(x, if below then at.Y + size.Y + 8 else math.max(8, at.Y - height - 8))
	box.Size = UDim2.fromOffset(width, height)
	box.Parent = root
	Shapes.box(box, { tone = "raised", edge = Theme.GOLD })
	Label.heading(box, title, {
		Position = UDim2.fromOffset(14, 10),
		Size = UDim2.new(1, -28, 0, 18),
		TextSize = Theme.SMALL,
		TextColor3 = Theme.GOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	-- Its keywords are coloured; what they do stands below, or in the menu the text is from.
	local rich = Keywords.rich(text, if explain then Keywords.find(text) else {}, function(word, id)
		return Keywords.colored(word, Keywords.info(id).color)
	end, function(part)
		return if explain then (string.gsub(string.gsub(part, "&", "&amp;"), "<", "&lt;")) else part
	end)
	Label.body(box, rich, {
		RichText = explain,
		Position = UDim2.fromOffset(14, 32),
		Size = UDim2.new(1, -28, 1, -40),
		TextSize = Theme.NOTE,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
	root.Parent = canvas
	tip = { root = root, owner = target, pinned = pinned }
	target.Destroying:Once(function()
		if tip and tip.root == root then
			Overlay.hideTip()
		end
	end)
	Motion.slide(box, 0, if below then -8 else 8, 0.12)
end

-- Explains something in a small box beside `target`. Tapping the same thing
-- again, or anywhere else, hides it. `explain`: the text is about a move or an item, so
-- its keywords are coloured and what they do is added.
function Overlay.tip(target: GuiObject, title: string, text: string, explain: boolean?)
	if tip and tip.owner == target then
		Overlay.hideTip()
		return
	end
	show(target, title, text, explain == true, true)
end

-- The same box while the mouse is over `target`. A tip that was tapped open stays.
function Overlay.hint(target: GuiObject, title: string, text: string)
	if tip and tip.pinned then
		return
	end
	show(target, title, text, false, false)
end

function Overlay.unhint(target: GuiObject)
	if tip and tip.owner == target and not tip.pinned then
		Overlay.hideTip()
	end
end

return Overlay
