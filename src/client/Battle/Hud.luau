--!strict
-- Battle HUD: round + turn-order strip, combo counter, chain banner, speed /
-- skip / replay controls and the result panel.

local Clock = require("./Clock")
local Theme = require("./Theme")

local Hud = {}
Hud.__index = Hud

export type Hud = typeof(setmetatable(
	{} :: {
		clock: Clock.Clock,
		root: Frame,
		roundLabel: TextLabel,
		strip: Frame,
		cells: { [string]: Frame },
		combo: Frame,
		comboNumber: TextLabel,
		comboScale: UIScale,
		comboWord: TextLabel,
		comboValue: number,
		banner: TextLabel,
		speedButton: TextButton,
		skipButton: TextButton,
		replayButton: TextButton,
		autoButton: TextButton,
		result: Frame,
		resultLabel: TextLabel,
		colors: { [string]: Color3 },
	},
	Hud
))

local function button(parent: Instance, text: string, x: number): TextButton
	local b = Instance.new("TextButton")
	b.AnchorPoint = Vector2.new(1, 0)
	b.Position = UDim2.fromOffset(x, 10)
	b.Size = UDim2.fromOffset(78, 34)
	b.BackgroundColor3 = Color3.fromRGB(40, 36, 60)
	b.BorderSizePixel = 0
	b.Font = Theme.FONT
	b.TextSize = 16
	b.TextColor3 = Theme.TEXT
	b.Text = text
	b.AutoButtonColor = true
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Thickness = 2
	stroke.Color = Color3.fromRGB(255, 240, 180)
	stroke.Parent = b
	b.Parent = parent
	return b
end

function Hud.new(clock: Clock.Clock, parent: Frame): Hud
	local root = Theme.frame(parent, { Name = "HudRoot", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })

	local roundLabel = Theme.label(root, {
		Position = UDim2.fromOffset(14, 14),
		Size = UDim2.fromOffset(120, 26),
		Text = "ROUND 1",
		TextSize = 20,
		TextXAlignment = Enum.TextXAlignment.Left,
	})

	local strip = Theme.frame(root, {
		Name = "TurnStrip",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(372, 10),
		Size = UDim2.fromOffset(8 * 40, 36),
		BackgroundTransparency = 1,
	})
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, 4)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = strip

	local combo = Theme.frame(root, {
		Name = "Combo",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(480, 110),
		Size = UDim2.fromOffset(260, 90),
		BackgroundTransparency = 1,
		Visible = false,
	})
	local comboNumber = Theme.label(combo, {
		Size = UDim2.fromScale(0.55, 1),
		Text = "0",
		TextSize = 64,
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	local comboScale = Instance.new("UIScale")
	comboScale.Parent = combo
	local comboWord = Theme.label(combo, {
		Position = UDim2.fromScale(0.58, 0),
		Size = UDim2.fromScale(0.42, 1),
		Text = "HITS!",
		TextSize = 28,
		TextXAlignment = Enum.TextXAlignment.Left,
	})

	local banner = Theme.label(root, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(480, 160),
		Size = UDim2.fromOffset(600, 24),
		Text = "",
		TextSize = 18,
		TextColor3 = Color3.fromRGB(255, 236, 160),
	})

	local autoButton = button(root, "AUTO:OFF", 940 - 258)
	local skipButton = button(root, "SKIP:OFF", 940 - 172)
	local speedButton = button(root, "1X", 940 - 86)
	local replayButton = button(root, "REPLAY", 940)

	local result = Theme.frame(root, {
		Name = "Result",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.45,
		Visible = false,
		ZIndex = 60,
	})
	local resultLabel = Theme.label(result, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromOffset(600, 80),
		Text = "VICTORY",
		TextSize = 64,
		ZIndex = 61,
	})
	Theme.label(result, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.56),
		Size = UDim2.fromOffset(600, 30),
		Text = "press REPLAY for a new battle",
		TextSize = 18,
		ZIndex = 61,
	})

	return setmetatable({
		clock = clock,
		root = root,
		roundLabel = roundLabel,
		strip = strip,
		cells = {},
		combo = combo,
		comboNumber = comboNumber,
		comboScale = comboScale,
		comboWord = comboWord,
		comboValue = 0,
		banner = banner,
		speedButton = speedButton,
		skipButton = skipButton,
		replayButton = replayButton,
		autoButton = autoButton,
		result = result,
		resultLabel = resultLabel,
		colors = {},
	}, Hud)
end

function Hud.setUnits(self: Hud, units: { { id: string, element: string } })
	for _, u in units do
		self.colors[u.id] = Theme.ELEMENT_COLOR[u.element] or Color3.new(0.7, 0.7, 0.7)
	end
end

function Hud.setRound(self: Hud, round: number, order: { string })
	self.roundLabel.Text = `ROUND {round}`
	for _, cell in self.cells do
		cell:Destroy()
	end
	table.clear(self.cells)
	for i, id in order do
		local cell = Theme.frame(self.strip, {
			Name = id,
			LayoutOrder = i,
			Size = UDim2.fromOffset(36, 36),
			BackgroundColor3 = self.colors[id] or Color3.new(0.6, 0.6, 0.6),
		})
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 2
		stroke.Color = if string.sub(id, 1, 1) == "A"
			then Color3.fromRGB(120, 220, 140)
			else Color3.fromRGB(240, 90, 90)
		stroke.Parent = cell
		Theme.label(cell, { Size = UDim2.fromScale(1, 1), Text = id, TextSize = 14 })
		self.cells[id] = cell
	end
end

function Hud.setActive(self: Hud, id: string?)
	for cellId, cell in self.cells do
		cell.Size = if cellId == id then UDim2.fromOffset(36, 44) else UDim2.fromOffset(36, 36)
	end
end

function Hud.markDead(self: Hud, id: string)
	local cell = self.cells[id]
	if cell then
		cell.BackgroundTransparency = 0.7
	end
end

-- Combo counter: hidden below 2 hits, turns orange at 10 and gold at 20.
function Hud.setCombo(self: Hud, value: number)
	local previous = self.comboValue
	self.comboValue = value
	if value < 2 then
		self.combo.Visible = false
		return
	end
	self.combo.Visible = true
	self.comboNumber.Text = tostring(value)
	local color = if value >= 20 then Theme.CRIT elseif value >= 10 then Color3.fromRGB(255, 150, 60) else Theme.TEXT
	self.comboNumber.TextColor3 = color
	self.comboWord.TextColor3 = color
	local milestone = (previous < 10 and value >= 10) or (previous < 20 and value >= 20)
	local punch = if milestone then 1.6 else 1.15
	self.clock:animate(0.12, "outQuad", function(a)
		-- Scaling (not TextSize) so the font never has to load a new size mid-chain.
		self.comboScale.Scale = punch + (1 - punch) * a
	end)
end

function Hud.hideCombo(self: Hud)
	self.comboValue = 0
	self.combo.Visible = false
	self.banner.Text = ""
end

function Hud.setBanner(self: Hud, text: string)
	self.banner.Text = text
end

function Hud.showResult(self: Hud, text: string)
	self.resultLabel.Text = text
	self.result.Visible = true
end

function Hud.reset(self: Hud)
	self.result.Visible = false
	self:hideCombo()
	self:setActive(nil)
end

return Hud
