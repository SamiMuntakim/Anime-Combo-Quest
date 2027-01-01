--!strict
-- Small display pieces: panels, pills, bars, tabs, countdowns, empty and
-- loading states, and the currency counters.

local Button = require("./Button")
local Icon = require("./Icon")
local Label = require("./Label")
local Motion = require("./Motion")
local Press = require("./Press")
local Props = require("./Props")
local Shapes = require("./Shapes")
local Sound = require("./Sound")
local Text = require("../App/Text")
local Theme = require("./Theme")
local TitleFont = require("./TitleFont")

local Widgets = {}

local function clear(parent: Instance?, name: string, props: Props.Props, options: { string }): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	Props.apply(frame, props, options)
	frame.Parent = parent
	return frame
end

-- An invisible frame for grouping.
function Widgets.group(parent: Instance, props: Props.Props): Frame
	return clear(parent, "Group", props, {})
end

-- A row or column of things. Options: gap, across (a row), alignX ("Left" |
-- "Center" | "Right"), alignY ("Top" | "Center" | "Bottom"), wrap.
function Widgets.stack(parent: Instance, props: Props.Props): Frame
	local frame = clear(nil, "Stack", props, { "gap", "across", "alignX", "alignY", "wrap" })
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.FillDirection = if props.across then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
	list.HorizontalAlignment = (Enum.HorizontalAlignment :: any)[props.alignX or "Left"]
	list.VerticalAlignment = (Enum.VerticalAlignment :: any)[props.alignY or "Top"]
	list.Padding = UDim.new(0, props.gap or 8)
	list.Wraps = props.wrap == true
	list.Parent = frame
	frame.Parent = parent
	return frame
end

-- A bevelled panel. Put things straight into it, but not a UIListLayout (use
-- Widgets.stack inside). Options: tone (default "panel"), edge (Color3), title.
function Widgets.panel(parent: Instance, props: Props.Props): Frame
	local frame = clear(nil, "Panel", props, { "tone", "edge", "title" })
	Shapes.box(frame, { tone = props.tone or "panel", edge = props.edge })
	if props.title then
		Label.heading(frame, props.title, {
			Name = "Title",
			Position = UDim2.fromOffset(16, 12),
			Size = UDim2.new(1, -32, 0, 24),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Theme.GOLD,
			fit = true,
		})
	end
	frame.Parent = parent
	return frame
end

-- A slanted plate with words on it, for section titles and names.
-- Options: text, tone, width, height, textSize, icon.
function Widgets.plate(parent: Instance, props: Props.Props): ImageLabel
	local width, height = props.width or 240, props.height or 40
	local textSize = props.textSize or Theme.LABEL
	local own = {}
	for key, value in props do
		if string.match(key, "^%u") then
			own[key] = value
		end
	end
	local plate = Shapes.slant(parent, {
		tone = props.tone or "blue",
		width = width,
		height = height,
		lip = 2,
	}, own)
	plate.Name = own.Name or "Plate"
	local left = height / 2 + 4
	if props.icon then
		Icon.new(plate, props.icon, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, left - 4, 0.5, -2),
			Size = UDim2.fromOffset(32, 32),
		})
		left += 34
	end
	Label.heading(plate, props.text or "", {
		Name = "Text",
		Position = UDim2.fromOffset(left, 0),
		Size = UDim2.new(1, -left - height / 2 + 4, 1, -4),
		TextSize = textSize,
		TextColor3 = Theme.inkOn(props.tone or "blue"),
		TextXAlignment = if props.icon then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center,
		fit = true,
		title = true,
	})
	return plate
end

-- A small label that grows with its words. Options: text, tone, icon, textColor.
function Widgets.pill(parent: Instance, props: Props.Props): Frame
	local root = clear(nil, "Pill", {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 28),
	}, {})
	Props.apply(root, props, { "text", "tone", "icon", "textColor" })
	Shapes.box(root, { tone = props.tone or "raised" })
	local row = Widgets.stack(root, {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		across = true,
		alignY = "Center",
		gap = 4,
	})
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, if props.icon then 6 else 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.Parent = row
	if props.icon then
		Icon.new(row, props.icon, { Size = UDim2.fromOffset(20, 20), LayoutOrder = 1 })
	end
	Label.heading(row, props.text or "", {
		Name = "Text",
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		TextSize = Theme.SMALL,
		TextColor3 = props.textColor or Theme.TEXT,
		LayoutOrder = 2,
	})
	root.Parent = parent
	return root
end

export type Bar = { root: Frame, set: (value: number, max: number, text: string?) -> () }

-- A progress bar. Options: value, max, tone, text (default "3 / 10"; "" hides it).
function Widgets.bar(parent: Instance, props: Props.Props): Bar
	local root = clear(nil, "Bar", { Size = UDim2.fromOffset(200, 22) }, {})
	Props.apply(root, props, { "value", "max", "tone", "text" })
	local track = Shapes.box(root, { tone = "panel" })
	track.ImageColor3 = Color3.fromRGB(190, 190, 200)
	local tone = Theme.tone(props.tone or "gold")
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = tone.base
	fill.Position = UDim2.fromOffset(4, 4)
	fill.Parent = root
	local shine = Instance.new("Frame")
	shine.BorderSizePixel = 0
	shine.BackgroundColor3 = tone.light
	shine.Size = UDim2.fromScale(1, 0.4)
	shine.Parent = fill
	local label =
		Label.heading(root, "", { Size = UDim2.fromScale(1, 1), TextSize = Theme.SMALL, outline = 1, ZIndex = 3 })
	local shown = -1
	local bar: Bar = {
		root = root,
		set = function(value, max, text)
			local share = if max > 0 then math.clamp(value / max, 0, 1) else 0
			label.Text = text or `{Text.short(value)} / {Text.short(max)}`
			local from = if shown < 0 then share else shown
			shown = share
			Motion.run(fill, "size", if from == share then 0 else 0.35, "outQuad", function(a)
				local now = from + (share - from) * a
				fill.Size = UDim2.new(now, -8 * now, 1, -8)
				fill.Visible = now > 0
			end)
		end,
	}
	bar.set(props.value or 0, props.max or 1, props.text)
	root.Parent = parent
	return bar
end

-- A button that goes through a few choices, one with every tap: for sorting and
-- short filters. Options: options ({ { id, text } }), selected (an id; the first is
-- the usual one), onPick(id), and those of a button.
function Widgets.cycle(parent: Instance, props: Props.Props): Button.Button
	local options: { { id: string, text: string } } = props.options
	local at = 1
	for i, option in options do
		at = if option.id == props.selected then i else at
	end
	local all: Props.Props = {
		kind = if at == 1 then "quiet" else "picked",
		iconSize = 24,
		textSize = Theme.SMALL,
		text = options[at].text,
	}
	for key, value in props do
		if key ~= "options" and key ~= "selected" and key ~= "onPick" then
			all[key] = value
		end
	end
	all.onPress = function(button: Button.Button)
		at = at % #options + 1
		button:setText(options[at].text)
		button:setTone(if at == 1 then "quiet" else "picked")
		Props.call(props.onPick, options[at].id)
	end
	return Button.new(parent, all)
end

-- `width`: for one that needs more or less than the others.
export type Tab = { id: string, text: string, icon: string?, ready: boolean?, width: number? }
export type Tabs = { root: Frame, select: (id: string) -> (), setReady: (id: string, ready: boolean) -> () }

-- A row of tabs. Options: tabs, selected, onSelect(id), tabWidth, height.
function Widgets.tabs(parent: Instance, props: Props.Props): Tabs
	local list: { Tab } = props.tabs
	local height = props.height or 44
	local lean = height / 2
	local widths: { [string]: number } = {}
	local total = lean
	for _, tab in list do
		widths[tab.id] = tab.width or props.tabWidth or 150
		total += widths[tab.id] - lean + 6
	end
	local root = clear(nil, "Tabs", { Size = UDim2.fromOffset(total, height) }, {})
	Props.apply(root, props, { "tabs", "selected", "onSelect", "tabWidth", "height" })
	local buttons: { [string]: { button: TextButton, plate: ImageLabel, label: TextLabel, dot: Frame? } } = {}
	local selected = props.selected or list[1].id

	local function look(id: string): Shapes.SlantStyle
		local on = id == selected
		return {
			tone = if on then "snow" else "quiet",
			width = widths[id],
			height = height,
			lip = 2,
			flat = not on,
		}
	end
	local function redraw()
		for id, tab in buttons do
			local picture = Shapes.slantPicture(look(id))
			if picture.content then
				tab.plate.ImageContent = picture.content
			end
			tab.label.TextColor3 = if id == selected then Theme.inkOn("snow") else Theme.MUTED
			tab.button.ZIndex = if id == selected then 2 else 1
		end
	end
	-- All tabs of a row are as small as the tightest one needs.
	local textSize = Theme.LABEL
	for _, tab in list do
		if TitleFont.suits(tab.text, true) then
			local room = widths[tab.id] - 2 * lean - (if tab.icon then 28 else 0)
			textSize = math.min(textSize, math.floor(textSize * room / TitleFont.width(tab.text, textSize)))
		end
	end
	textSize = math.max(textSize, 12)
	local x = 0
	for i, tab in list do
		local button = Press.button(tab.id)
		button:SetAttribute("Slanted", true) -- for tools/ui/collisions
		button.Position = UDim2.fromOffset(x, 0)
		button.Size = UDim2.fromOffset(widths[tab.id], height)
		x += widths[tab.id] - lean + 6
		button.LayoutOrder = i
		button.Parent = root
		local plate = Shapes.slant(button, look(tab.id), { ZIndex = 0 })
		local left = lean
		if tab.icon then
			Icon.new(button, tab.icon, {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, lean, 0.5, -2),
				Size = UDim2.fromOffset(28, 28),
			})
			left += 28
		end
		local label = Label.heading(button, tab.text, {
			Position = UDim2.fromOffset(left, 0),
			Size = UDim2.new(1, -left - lean, 1, -4),
			TextSize = textSize,
			fit = true,
			title = true,
		})
		buttons[tab.id] = { button = button, plate = plate, label = label }
		Press.bind(button, {
			quiet = true,
			press = function()
				if selected ~= tab.id then
					Sound.tab()
					selected = tab.id
					redraw()
					Props.call(props.onSelect, tab.id)
				end
			end,
		})
	end
	local tabs: Tabs = {
		root = root,
		select = function(id)
			selected = id
			redraw()
		end,
		setReady = function(id, ready)
			local tab = buttons[id]
			if ready and not tab.dot then
				tab.dot = Button.dot(tab.button, { Position = UDim2.new(1, -lean / 2, 0, 6) })
			elseif tab.dot then
				tab.dot.Visible = ready
			end
		end,
	}
	for _, tab in list do
		if tab.ready then
			tabs.setReady(tab.id, true)
		end
	end
	redraw()
	root.Parent = parent
	return tabs
end

-- Time left, kept up to date. Options: endsAt (UTC seconds), now (function that
-- returns the server time: Store.now), prefix, doneText, onDone(), plus any
-- text property.
function Widgets.countdown(parent: Instance, props: Props.Props): TextLabel
	local own: Props.Props = { TextSize = Theme.SMALL }
	for key, value in props do
		if string.match(key, "^%u") then
			own[key] = value
		end
	end
	local label = Label.heading(parent, "", own)
	local last, finished = -1, false
	Motion.loop(label, function()
		local left = math.max(0, math.ceil(props.endsAt - props.now()))
		if left == last then
			return
		end
		last = left
		if left > 0 then
			label.Text = (props.prefix or "") .. Text.countdown(left)
		else
			label.Text = props.doneText or "NOW"
			if not finished then
				finished = true
				Props.call(props.onDone)
			end
		end
	end, true)
	return label
end

-- What to show where there is nothing yet, with one thing to do about it.
-- Options: icon, title, text, button, onPress.
function Widgets.empty(parent: Instance, props: Props.Props): Frame
	local root = clear(nil, "Empty", { Size = UDim2.fromScale(1, 1) }, {})
	Props.apply(root, props, { "icon", "title", "text", "button", "onPress" })
	local stack = Widgets.stack(root, {
		Size = UDim2.fromScale(1, 1),
		alignX = "Center",
		alignY = "Center",
		gap = 10,
	})
	Icon.new(stack, props.icon or "INFO", { Size = UDim2.fromOffset(64, 64), LayoutOrder = 1 })
	Label.heading(
		stack,
		props.title or "NOTHING HERE YET",
		{ Size = UDim2.new(1, -20, 0, 26), LayoutOrder = 2, fit = true }
	)
	if props.text then
		Label.body(stack, props.text, {
			Size = UDim2.new(1, -40, 0, 44),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextColor3 = Theme.MUTED,
			LayoutOrder = 3,
		})
	end
	if props.button then
		Button.new(stack, {
			text = props.button,
			kind = "primary",
			Size = UDim2.fromOffset(220, 52),
			LayoutOrder = 4,
			onPress = props.onPress,
		})
	end
	root.Parent = parent
	return root
end

-- Shown while something is on its way. Options: text.
function Widgets.loading(parent: Instance, props: Props.Props): Frame
	local root = clear(nil, "Loading", { Size = UDim2.fromScale(1, 1) }, {})
	Props.apply(root, props, { "text" })
	local cubes = {}
	for i = 1, 4 do
		local cube = Instance.new("Frame")
		cube.Name = "Cube" .. i
		cube.AnchorPoint = Vector2.new(0.5, 0.5)
		cube.BorderSizePixel = 0
		cube.BackgroundColor3 = Theme.tone(({ "gold", "red", "violet", "blue" })[i]).light
		cube.Size = UDim2.fromOffset(16, 16)
		cube.Parent = root
		cubes[i] = cube
	end
	Label.heading(root, props.text or "LOADING", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.5, 26),
		Size = UDim2.new(1, 0, 0, 24),
	})
	Motion.loop(root, function(t)
		for i, cube in cubes do
			local hop = math.max(0, math.sin(t * 6 - i * 0.7))
			cube.Position = UDim2.new(0.5, (i - 2.5) * 28, 0.5, -hop * 18)
		end
	end)
	root.Parent = parent
	return root
end

export type Strip = { root: Frame, set: (wallet: { [string]: number }) -> () }

-- Currency counters. The "+" opens the guide on how to earn more; it never
-- opens the shop. Options: resources (default Gold and Gems), onPlus(id).
function Widgets.currencies(parent: Instance, props: Props.Props): Strip
	local list: { string } = props.resources or { "GOLD", "FREE_GEMS" }
	local root = clear(nil, "Currencies", { AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 44) }, {})
	Props.apply(root, props, { "resources", "onPlus" })
	local row = Widgets.stack(root, {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		across = true,
		gap = 10,
	})
	local labels: { [string]: TextLabel } = {}
	local shown: { [string]: number } = {}
	for i, id in list do
		local counter = clear(row, id, { Size = UDim2.fromOffset(158, 44), LayoutOrder = i }, {})
		local well = clear(counter, "Well", { Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 1, -8) }, {})
		Shapes.box(well, { tone = "panel" })
		Icon.new(counter, id, { Position = UDim2.fromOffset(4, 6), ZIndex = 2 })
		labels[id] = Label.heading(counter, "0", {
			Name = "Amount",
			Position = UDim2.fromOffset(38, 0),
			Size = UDim2.new(1, -84, 1, 0),
			TextXAlignment = Enum.TextXAlignment.Right,
			fit = true,
		})
		Button.icon(counter, "PLUS", {
			Name = "Plus",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
			Size = UDim2.fromOffset(42, 44),
			iconSize = 24,
			kind = "good",
			onPress = function()
				Props.call(props.onPlus, id)
			end,
		})
	end
	root.Parent = parent
	return {
		root = root,
		set = function(wallet)
			for id, label in labels do
				local goal, from = wallet[id] or 0, shown[id]
				shown[id] = goal
				if from == nil or from == goal then
					label.Text = Text.short(goal)
				else
					Motion.run(label, "count", 0.5, "outQuad", function(a)
						label.Text = Text.short(math.round(from + (goal - from) * a))
					end)
				end
			end
		end,
	}
end

return Widgets
