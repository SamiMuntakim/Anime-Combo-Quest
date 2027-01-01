--!strict
-- Buttons. A box button for most things, and a slanted "hero" button for the
-- one main action of a screen.

local Icon = require("./Icon")
local Label = require("./Label")
local Motion = require("./Motion")
local Press = require("./Press")
local Props = require("./Props")
local Shapes = require("./Shapes")
local Theme = require("./Theme")
local TitleFont = require("./TitleFont")

local Button = {}
Button.__index = Button

local LIP = 3 -- art pixels
local FACE_TOP = 2 -- below the outline, so words sit in the middle of what shows
local TONE: { [string]: string } =
	{ primary = "main", secondary = "blue", quiet = "quiet", picked = "snow", danger = "danger", good = "green" }
local OPTIONS = {
	"text",
	"icon",
	"iconSize",
	"kind",
	"tone",
	"textSize",
	"note",
	"enabled",
	"ready",
	"onPress",
	"onDenied",
	"quietPress",
}

export type Button = typeof(setmetatable(
	{} :: {
		root: TextButton,
		face: Frame, -- everything that moves down when pressed
		label: TextLabel,
		note: TextLabel?,
		glyph: ImageLabel?,
		plate: ImageLabel,
		badge: GuiObject?,
		hero: boolean,
		tone: string,
		text: string,
		textSize: number,
		room: number?, -- for the words, side to side
		down: boolean,
		enabled: boolean,
		busy: boolean,
		stopSpin: (() -> ())?,
	},
	Button
))

local function draw(self: Button)
	local usable = self.enabled
	local tone = if usable then self.tone else "panel"
	local lip, drop = if self.down then 1 else LIP, if self.down then LIP - 1 else 0
	if self.hero then
		local size = self.root.Size
		local picture = Shapes.slantPicture({
			tone = tone,
			width = size.X.Offset,
			height = size.Y.Offset,
			lip = lip + 1,
			drop = drop,
		})
		if picture.content then
			self.plate.ImageContent = picture.content
		end
	else
		Shapes.setBox(self.plate, { tone = tone, lip = lip, drop = drop })
	end
	self.face.Position = UDim2.fromOffset(0, FACE_TOP + drop * Theme.PIXEL)
	local fade = if usable then 0 else 0.5
	local ink = Theme.inkOn(tone)
	self.label.TextTransparency, self.label.TextColor3 = if self.busy then 1 else fade, ink
	local glyph = self.glyph
	if glyph then
		glyph.ImageTransparency = if self.busy then 1 else fade
	end
	if self.note then
		self.note.TextTransparency, self.note.TextColor3 = if self.busy then 1 else fade, ink
	end
end

-- Width of `gui` on the canvas, or nil if something above it grows with its content.
local function widthOf(gui: Instance?): number?
	if not gui or not gui:IsA("GuiObject") then
		return nil
	end
	local size = gui.Size.X
	if size.Scale == 0 then
		return if size.Offset > 0 then size.Offset else nil
	end
	local outer = widthOf(gui.Parent)
	return if outer then outer * size.Scale + size.Offset else nil
end

-- Words in the wide pixel font get smaller until they fit between the edges of the button.
local function refit(self: Button)
	local size = self.textSize
	local room = self.room
	if room and TitleFont.suits(self.text, true) then
		local need = TitleFont.width(self.text, size)
		if need > room then
			size = math.max(12, math.floor(size * room / need))
		end
	end
	self.label.TextSize = size
end

local function create(parent: Instance, props: Props.Props, hero: boolean): Button
	local root = Press.button("Button")
	root.Size = UDim2.fromOffset(180, 48)
	Props.apply(root, props, OPTIONS)
	local kind = props.tone or TONE[props.kind or "secondary"] or error(`no button kind "{props.kind}"`)

	local plate: ImageLabel
	if hero then
		root:SetAttribute("Slanted", true) -- for tools/ui/collisions
		plate = Shapes.slant(root, {
			tone = kind,
			width = root.Size.X.Offset,
			height = root.Size.Y.Offset,
			lip = LIP + 1,
		}, { Name = "Plate", ZIndex = 0, Size = UDim2.fromScale(1, 1) })
	else
		plate = Shapes.box(root, { tone = kind, lip = LIP })
	end

	local face = Instance.new("Frame")
	face.Name = "Face"
	face.BackgroundTransparency = 1
	face.Position = UDim2.fromOffset(0, FACE_TOP)
	face.Size = UDim2.new(1, 0, 1, -(LIP + 1) * Theme.PIXEL)
	face.Parent = root
	local row = Instance.new("Frame")
	row.Name = "Row"
	row.BackgroundTransparency = 1
	row.Size = UDim2.fromScale(1, 1)
	row.Parent = face
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 8)
	list.Parent = row

	local textSize = props.textSize or Theme.LABEL
	local glyph: ImageLabel? = nil
	if props.icon then
		local size = props.iconSize or 32
		glyph = Icon.new(row, props.icon, { Size = UDim2.fromOffset(size, size), LayoutOrder = 1 })
	end
	local words = Instance.new("Frame")
	words.Name = "Words"
	words.BackgroundTransparency = 1
	words.AutomaticSize = Enum.AutomaticSize.XY
	words.LayoutOrder = 2
	words.Visible = (props.text or "") ~= ""
	words.Parent = row
	local stack = Instance.new("UIListLayout")
	stack.SortOrder = Enum.SortOrder.LayoutOrder
	stack.HorizontalAlignment = Enum.HorizontalAlignment.Center
	stack.Parent = words
	local label = Label.heading(words, props.text or "", {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, textSize + 2),
		TextSize = textSize,
		TextColor3 = Theme.inkOn(kind),
		LayoutOrder = 1,
		title = true,
	})
	local note: TextLabel? = nil
	if props.note then
		note = Label.body(words, props.note, {
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, Theme.NOTE),
			TextSize = Theme.NOTE,
			TextColor3 = Theme.inkOn(kind),
			TextWrapped = false,
			LayoutOrder = 2,
			Name = "Note",
		})
	end

	local self: Button = setmetatable({
		root = root,
		face = face,
		label = label,
		note = note,
		glyph = glyph,
		plate = plate,
		badge = nil :: GuiObject?,
		hero = hero,
		tone = kind,
		text = props.text or "",
		textSize = textSize,
		room = nil :: number?,
		down = false,
		enabled = props.enabled ~= false,
		busy = false,
		stopSpin = nil :: (() -> ())?,
	}, Button)
	root.Parent = parent
	local width = widthOf(root)
	if width then
		-- A slanted one loses half its height to the lean.
		local edges = if hero then root.Size.Y.Offset / 2 + 28 else 16
		self.room = width - edges - (if props.icon then (props.iconSize or 32) + 8 else 0)
		refit(self)
	end
	if props.ready then
		self:setReady(true)
	end
	if not self.enabled then
		draw(self)
	end
	Press.bind(root, {
		down = function(on)
			self.down = on
			draw(self)
		end,
		hover = function(on)
			plate.ImageColor3 = if on then Color3.new(1, 1, 1) else Color3.fromRGB(238, 238, 242)
		end,
		enabled = function()
			return self.enabled and not self.busy
		end,
		denied = function()
			if not self.busy then
				Props.call(props.onDenied)
			end
		end,
		press = function()
			Props.call(props.onPress, self)
		end,
		quiet = props.quietPress,
	})
	plate.ImageColor3 = Color3.fromRGB(238, 238, 242)
	return self
end

-- Options: text, icon, iconSize, kind ("primary" | "secondary" | "quiet" |
-- "picked" (the chosen one of several) | "danger" | "good") or tone, textSize, note (a small second line), enabled,
-- ready (red dot), onPress(button), onDenied() when tapped while disabled.
function Button.new(parent: Instance, props: Props.Props): Button
	return create(parent, props, false)
end

-- The big slanted one. Give Size in offsets.
function Button.hero(parent: Instance, props: Props.Props): Button
	return create(parent, props, true)
end

-- A square button with only an icon.
function Button.icon(parent: Instance, icon: string, props: Props.Props): Button
	local all: Props.Props = { Size = UDim2.fromOffset(48, 48), kind = "quiet", icon = icon, Name = icon }
	for key, value in props do
		all[key] = value
	end
	return create(parent, all, false)
end

function Button.setText(self: Button, text: string)
	self.text = text
	self.label.Text = text
	refit(self);
	(self.label.Parent :: Frame).Visible = text ~= ""
end

function Button.setNote(self: Button, text: string)
	assert(self.note, "this button was made without a note").Text = text
end

function Button.setIcon(self: Button, name: string)
	Icon.set(assert(self.glyph, "this button was made without an icon"), name)
end

function Button.setTone(self: Button, tone: string)
	self.tone = TONE[tone] or tone
	draw(self)
end

function Button.setEnabled(self: Button, enabled: boolean)
	if self.enabled ~= enabled then
		self.enabled = enabled
		draw(self)
	end
end

-- Shows moving dots and ignores taps while the server answers.
function Button.setBusy(self: Button, busy: boolean)
	if self.busy == busy then
		return
	end
	self.busy = busy
	if busy then
		local dots = Label.heading(self.face, "...", {
			Name = "Busy",
			Size = UDim2.fromScale(1, 1),
			TextSize = Theme.HEADING,
		})
		self.stopSpin = Motion.loop(dots, function(t)
			dots.Text = string.rep(".", math.floor(t * 4) % 3 + 1)
		end)
	else
		if self.stopSpin then
			self.stopSpin()
			self.stopSpin = nil
		end
		local dots = self.face:FindFirstChild("Busy")
		if dots then
			dots:Destroy()
		end
	end
	draw(self)
end

-- The red dot that means "something is waiting for you here".
function Button.setReady(self: Button, ready: boolean)
	if ready and not self.badge then
		self.badge = Button.dot(self.root, { Position = UDim2.new(1, -4, 0, 4) })
	elseif self.badge then
		self.badge.Visible = ready
	end
end

-- A red "ready" dot, on anything.
function Button.dot(parent: Instance, props: Props.Props): Frame
	local dot = Instance.new("Frame")
	dot.Name = "Ready"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.new(1, -4, 0, 4)
	dot.Size = UDim2.fromOffset(18, 18)
	dot.BackgroundTransparency = 1
	dot.ZIndex = 10
	Props.apply(dot, props, {})
	-- A round pixel shape from three crossed bars, outline first.
	for _, part in
		{
			{ 6, 18, Theme.INK },
			{ 18, 6, Theme.INK },
			{ 14, 14, Theme.INK },
			{ 6, 14, Theme.READY },
			{ 14, 6, Theme.READY },
			{ 10, 10, Theme.READY },
		} :: { { any } }
	do
		local bar = Instance.new("Frame")
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.fromScale(0.5, 0.5)
		bar.Size = UDim2.fromOffset(part[1], part[2])
		bar.BackgroundColor3 = part[3]
		bar.BorderSizePixel = 0
		bar.Parent = dot
	end
	local shine = Instance.new("Frame")
	shine.Position = UDim2.fromOffset(5, 5)
	shine.Size = UDim2.fromOffset(4, 4)
	shine.BackgroundColor3 = Color3.fromRGB(255, 180, 170)
	shine.BorderSizePixel = 0
	shine.ZIndex = 2
	shine.Parent = dot
	dot.Parent = parent
	local shown = -1
	Motion.loop(dot, function(t)
		-- A small hop every couple of seconds.
		local beat = t % 2.4
		local lift = if beat < 0.3 then math.sin(beat / 0.3 * math.pi) * 4 else 0
		if lift == shown then
			return
		end
		shown = lift
		for _, bar in dot:GetChildren() do
			local frame = bar :: Frame
			if frame ~= shine then
				frame.Position = UDim2.new(0.5, 0, 0.5, -lift)
			end
		end
		shine.Position = UDim2.fromOffset(5, 5 - lift)
	end)
	return dot
end

-- Buys something with Robux. `price` is the live price from Roblox; while it is
-- nil the button waits. Options: price, owned, plus the usual button ones.
function Button.price(parent: Instance, props: Props.Props): Button
	local all: Props.Props = { kind = "good", icon = "PRICE", iconSize = 32, text = "" }
	for key, value in props do
		if key ~= "price" and key ~= "owned" then
			all[key] = value
		end
	end
	local self = create(parent, all, false)
	self:setPrice(props.price, props.owned)
	return self
end

function Button.setPrice(self: Button, price: number?, owned: boolean?)
	if owned then
		self:setText("OWNED")
		self:setIcon("CHECK")
	else
		self:setText(if price then `{price} ROBUX` else "...")
		self:setIcon("PRICE")
	end
	self:setEnabled(price ~= nil and not owned)
end

return Button
