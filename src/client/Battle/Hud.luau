--!strict
-- Battle HUD: round + turn-order strip, combo counter, chain banner, speed /
-- skip / replay controls and the result panel.

local BattleStats = require("./BattleStats")
local Clock = require("./Clock")
local Icons = require("./Icons")
local Stage = require("./Stage")
local Theme = require("./Theme")

type UnitInfo = { id: string, defId: string, element: string, name: string }
type Cell = { root: Frame, edge: UIStroke, picture: ImageLabel, arrow: Frame }

local RAIL_HEIGHT = 62
local CELL, CELL_ACTIVE, CELL_GAP = 40, 48, 8
local COLOR_ALLY = Color3.fromRGB(65, 238, 164)
local COLOR_ENEMY = Color3.fromRGB(255, 70, 104)

local Hud = {}
Hud.__index = Hud

export type Hud = typeof(setmetatable(
	{} :: {
		clock: Clock.Clock,
		root: Frame,
		roundLabel: TextLabel,
		strip: Frame,
		cells: { [string]: Cell },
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
		soundButton: TextButton,
		againButton: TextButton, -- on the result screen
		result: Frame,
		resultLabel: TextLabel,
		summary: Frame,
		units: { [string]: UnitInfo },
		dead: { [string]: boolean },
	},
	Hud
))

local function button(parent: Instance, text: string, x: number, glyph: string?): TextButton
	local b = Instance.new("TextButton")
	b.AnchorPoint = Vector2.new(1, 0)
	b.Position = UDim2.new(1, x - Theme.CANVAS.X, 0, 8) -- `x` counts from the right edge
	b.Size = UDim2.fromOffset(80, 46)
	b.BackgroundColor3 = Theme.PANEL_LIGHT
	b.BorderSizePixel = 0
	b.Font = Theme.FONT
	b.TextScaled = true
	b.TextWrapped = false
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = if glyph then 14 else 20
	limit.Parent = b
	if glyph then
		b.TextYAlignment = Enum.TextYAlignment.Bottom
		local pad = Instance.new("UIPadding")
		pad.PaddingBottom = UDim.new(0, 4)
		pad.Parent = b
		Icons.glyph(b, glyph, { Position = UDim2.fromOffset(28, 2), Size = UDim2.fromOffset(24, 24) })
	end
	b.TextColor3 = Theme.TEXT
	b.Text = text
	b.AutoButtonColor = true
	Theme.bevel(b)
	Theme.edge(b, Theme.EDGE, 2)
	b.Parent = parent
	return b
end

function Hud.new(clock: Clock.Clock, stage: Stage.Stage): Hud
	local parent = stage.hud
	local root = Theme.frame(parent, { Name = "HudRoot", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })

	-- The rail runs to the screen edges; the bar on it holds everything and stays in the safe area.
	local rail = Theme.frame(root, { Name = "Rail", BackgroundColor3 = Theme.OUTLINE })
	local bar = Theme.frame(root, { Name = "TopBar", BackgroundTransparency = 1 })
	stage:whenFit(function()
		local safe = stage.safe
		stage:spanBar(rail, safe.Min.Y, safe.Min.Y + RAIL_HEIGHT)
		bar.Position = UDim2.fromOffset(safe.Min.X, safe.Min.Y)
		bar.Size = UDim2.fromOffset(safe.Width, RAIL_HEIGHT)
	end)
	local roundPanel = Theme.ribbon(bar, 98, 56, Theme.PINK)
	Theme.label(
		roundPanel,
		{ Position = UDim2.fromOffset(0, 5), Size = UDim2.fromOffset(98, 16), Text = "ROUND", TextSize = 15 }
	)
	local roundLabel = Theme.label(roundPanel, {
		Position = UDim2.fromOffset(0, 20),
		Size = UDim2.fromOffset(98, 34),
		Text = "01",
		TextSize = 32,
		TextColor3 = Theme.GOLD,
	})
	local strip = Theme.frame(bar, {
		Name = "TurnStrip",
		Position = UDim2.new(0.5, 121 - Theme.CANVAS.X / 2, 0, 6),
		Size = UDim2.fromOffset(8 * (CELL + CELL_GAP) + CELL_ACTIVE - CELL, 40),
		BackgroundTransparency = 1,
	})

	local combo = Theme.frame(root, {
		Name = "Combo",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(480, 110),
		Size = UDim2.fromOffset(260, 90),
		BackgroundTransparency = 1,
		Visible = false,
	})
	combo.Rotation = -6
	local slash = Theme.ribbon(combo, 206, 40, Theme.PINK)
	slash.Position = UDim2.fromOffset(26, 27)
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

	local banner = Theme.fitLabel(root, 18, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(480, 160),
		Size = UDim2.fromOffset(490, 28),
		BackgroundColor3 = Theme.OUTLINE,
		BorderSizePixel = 0,
		Visible = false,
		Text = "",
		TextSize = 18,
		TextColor3 = Color3.fromRGB(255, 236, 160),
	})

	local soundButton = button(bar, "SOUND", 598, "SOUND")
	local autoButton = button(bar, "AUTO", 686, "AUTO")
	local skipButton = button(bar, "SKIP", 774, "SKIP")
	local speedButton = button(bar, "1X", 862, "SPEED")
	local replayButton = button(bar, "REPLAY", 950, "REPLAY")

	-- Beside the HUD rather than in it, so it also covers the move bar.
	local result = Theme.frame(parent, {
		Name = "Result",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 60,
	})
	Theme.cover(result, {
		Name = "Shade",
		BackgroundColor3 = Theme.OUTLINE,
		BackgroundTransparency = 0.09,
		Active = true, -- taps don't reach the battle behind
	})
	local streak = Theme.ribbon(result, 464, 56, Theme.PINK)
	streak.Position = UDim2.fromOffset(240, 30)
	streak.Rotation = -3
	local resultLabel = Theme.label(result, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(480, 58),
		Size = UDim2.fromOffset(600, 70),
		Text = "VICTORY",
		TextSize = 60,
	})
	local summary = Theme.frame(result, { Name = "Summary", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local againButton = button(result, "PLAY AGAIN", 570)
	againButton.Position = UDim2.fromOffset(570, 478)
	againButton.Size = UDim2.fromOffset(180, 42)

	againButton.BackgroundColor3 = Theme.PINK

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
		soundButton = soundButton,
		againButton = againButton,
		result = result,
		resultLabel = resultLabel,
		summary = summary,
		units = {},
		dead = {},
	}, Hud)
end

function Hud.setUnits(self: Hud, units: { UnitInfo })
	table.clear(self.units)
	table.clear(self.dead)
	for _, u in units do
		self.units[u.id] = u
	end
end

-- Lights a toggle button while its mode is on.
function Hud.light(_self: Hud, b: TextButton, on: boolean)
	b.BackgroundColor3 = if on then Color3.fromRGB(10, 124, 124) else Theme.PANEL_LIGHT
end

-- Turn order as portraits, green-edged for your team and red for the enemy.
function Hud.setRound(self: Hud, round: number, order: { string })
	self.roundLabel.Text = string.format("%02d", round)
	self.strip:ClearAllChildren()
	table.clear(self.cells)
	for i, id in order do
		local unit = self.units[id]
		local ally = string.sub(id, 1, 1) == "A"
		local color = if ally then COLOR_ALLY else COLOR_ENEMY
		local cell = Theme.frame(self.strip, {
			Name = id,
			LayoutOrder = i,
			Size = UDim2.fromOffset(CELL, CELL),
			BackgroundColor3 = Icons.backdrop(unit.defId, unit.element),
		})
		Theme.bevel(cell)
		local picture = Icons.image(cell, { Size = UDim2.fromScale(1, 1) })
		Icons.setPortrait(picture, unit.defId, unit.element, if ally then 1 else -1)
		local arrow = Theme.frame(cell, {
			Name = "Now",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 1, 4),
			Size = UDim2.new(1, 4, 0, 3),
			BackgroundColor3 = Theme.GOLD,
			Visible = false,
		})
		self.cells[id] = { root = cell, edge = Theme.edge(cell, color, 2), picture = picture, arrow = arrow }
		if self.dead[id] then
			self:markDead(id)
		end
	end
	self:setActive(nil)
end

function Hud.setActive(self: Hud, id: string?)
	local ordered: { { id: string, cell: Cell } } = {}
	for cellId, cell in self.cells do
		table.insert(ordered, { id = cellId, cell = cell })
	end
	table.sort(ordered, function(a: { cell: Cell }, b: { cell: Cell }): boolean
		return a.cell.root.LayoutOrder < b.cell.root.LayoutOrder
	end)
	local x = 0
	for _, item in ordered do
		local active = item.id == id
		local size = if active then CELL_ACTIVE else CELL
		item.cell.root.Position = UDim2.fromOffset(x, (CELL_ACTIVE - size) / 2)
		item.cell.root.Size = UDim2.fromOffset(size, size)
		item.cell.edge.Thickness = if active then 3 else 2
		item.cell.arrow.Visible = active
		x += size + CELL_GAP
	end
end

function Hud.markDead(self: Hud, id: string)
	self.dead[id] = true
	local cell = self.cells[id]
	if cell then
		cell.root.BackgroundColor3 = Color3.fromRGB(30, 28, 36)
		cell.picture.ImageColor3 = Color3.fromRGB(70, 66, 80)
		cell.edge.Color = Color3.fromRGB(80, 76, 92)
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
	self:setBanner("")
end

function Hud.setBanner(self: Hud, text: string)
	self.banner.Visible = text ~= ""
	self.banner.Text = text
end

local ROW, COLUMN = 77, 330

-- How each damage source is named and coloured; healing goes last in the list.
local SOURCE: { [string]: { name: string, color: Color3 } } = {
	ATTACK = { name = "Attack", color = Color3.fromRGB(205, 205, 220) },
	SKILL = { name = "Skill", color = Color3.fromRGB(90, 165, 255) },
	ULT = { name = "Ult", color = Color3.fromRGB(255, 205, 70) },
	CHASE = { name = "Chase", color = Color3.fromRGB(70, 215, 200) },
	COUNTER = { name = "Counter", color = Color3.fromRGB(240, 120, 170) },
	BURN = { name = "Burn", color = Color3.fromRGB(255, 110, 45) },
	POISON = { name = "Poison", color = Color3.fromRGB(185, 100, 240) },
}
local STATUS_GLYPH: { [string]: string } = { COUNTER = "COUNTERATTACK", BURN = "BURN", POISON = "POISON" }

-- One entry of the breakdown. The icon is a glyph or the unit's move icon.
type Part = { name: string, amount: number, color: Color3, glyph: string?, slot: string? }

-- One unit's line: portrait, name, a damage bar split by source, and what each part came to.
local function summaryRow(parent: Frame, unit: UnitInfo, line: BattleStats.Line, y: number, most: number, dead: boolean)
	local ally = string.sub(unit.id, 1, 1) == "A"
	local row = Theme.frame(parent, {
		Name = unit.id,
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.fromOffset(COLUMN, ROW - 5),
		BackgroundColor3 = Theme.PANEL,
	})
	Theme.bevel(row)
	Theme.frame(row, { Size = UDim2.new(0, 3, 1, 0), BackgroundColor3 = if ally then COLOR_ALLY else COLOR_ENEMY })
	local face = Theme.frame(row, {
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.fromOffset(38, 38),
		BackgroundColor3 = Icons.backdrop(unit.defId, unit.element),
	})
	Theme.edge(face, if ally then COLOR_ALLY else COLOR_ENEMY, 2)
	local picture = Icons.image(face, { Size = UDim2.fromScale(1, 1) })
	Icons.setPortrait(picture, unit.defId, unit.element, 1)
	if dead then
		picture.ImageColor3 = Color3.fromRGB(90, 86, 100)
	end
	Theme.fitLabel(row, 16, {
		Position = UDim2.fromOffset(52, 3),
		Size = UDim2.fromOffset(180, 16),
		Text = unit.name,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	if line.kills > 0 then
		Theme.label(row, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -8, 0, 3),
			Size = UDim2.fromOffset(80, 16),
			Text = `{line.kills} KO`,
			TextSize = 13,
			TextColor3 = Theme.GOLD,
			TextXAlignment = Enum.TextXAlignment.Right,
		})
	end
	Theme.label(row, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 20),
		Size = UDim2.fromOffset(60, 14),
		Text = tostring(line.damage),
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Right,
	})

	local width = COLUMN - 52 - 56
	local x = 0
	local parts: { Part } = {}
	for _, source in BattleStats.SOURCES do
		local amount = line.sources[source] or 0
		if amount > 0 then
			local style = SOURCE[source]
			local length = width * amount / most
			Theme.frame(row, {
				Name = source,
				Position = UDim2.fromOffset(52 + x, 22),
				Size = UDim2.fromOffset(math.max(1, length), 10),
				BackgroundColor3 = style.color,
			})
			x += length
			local glyph: string? = STATUS_GLYPH[source]
			table.insert(parts, {
				name = style.name,
				amount = amount,
				color = style.color,
				glyph = glyph,
				slot = if glyph then nil else source,
			})
		end
	end
	if line.healing > 0 then
		table.insert(parts, { name = "Healed", amount = line.healing, color = Theme.HEAL, glyph = "REGEN" })
	end

	-- Two lines of three; tighter if there is more to show.
	local perLine = if #parts > 6 then 4 else 3
	local pitch = (COLUMN - 56) / perLine
	for i, part in parts do
		local cell = Theme.frame(row, {
			Name = part.name,
			Position = UDim2.fromOffset(52 + (i - 1) % perLine * pitch, 36 + (i - 1) // perLine * 17),
			Size = UDim2.fromOffset(pitch - 2, 16),
			BackgroundTransparency = 1,
		})
		local icon = Icons.image(cell, { Size = UDim2.fromOffset(15, 15) })
		if part.slot then
			Icons.setMove(icon, unit.defId, part.slot)
		else
			Icons.setGlyph(icon, part.glyph :: string)
		end
		Theme.fitLabel(cell, 14, {
			Position = UDim2.fromOffset(18, 0),
			Size = UDim2.new(1, -18, 1, 0),
			Text = `{part.name} {part.amount}`,
			TextColor3 = part.color,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
	end
end

-- Both teams' numbers at the sides, your MVP and the longest chain in the middle.
function Hud.drawSummary(self: Hud, stats: BattleStats.BattleStats)
	local summary = self.summary
	summary:ClearAllChildren()
	local most = 1
	for _, line in stats.lines do
		most = math.max(most, line.damage)
	end
	for _, side in { "A", "B" } do
		local ally = side == "A"
		local column = Theme.frame(summary, {
			Name = "Side" .. side,
			Position = UDim2.fromOffset(if ally then 12 else 960 - 12 - COLUMN, 112),
			Size = UDim2.fromOffset(COLUMN, 336),
			BackgroundTransparency = 1,
		})
		Theme.label(column, {
			Size = UDim2.new(1, 0, 0, 20),
			Text = if ally then "YOUR TEAM" else "ENEMY",
			TextSize = 16,
			TextColor3 = if ally then COLOR_ALLY else COLOR_ENEMY,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		for i, line in stats:side(side) do
			summaryRow(column, self.units[line.id], line, 26 + (i - 1) * ROW, most, self.dead[line.id] == true)
		end
	end

	local function center(text: string, y: number, size: number, color: Color3)
		local title = Theme.fitLabel(summary, size, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromOffset(480, y),
			Size = UDim2.fromOffset(258, size + 4),
			Text = text,
			TextWrapped = false,
			TextColor3 = color,
		})
		title.Font = Theme.FONT
	end
	local mvp = stats:mvp("A")
	if mvp then
		local unit = self.units[mvp.id]
		center("MVP", 118, 22, Theme.GOLD)
		local face = Theme.frame(summary, {
			Name = "Mvp",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromOffset(480, 150),
			Size = UDim2.fromOffset(130, 130),
			BackgroundColor3 = Icons.backdrop(unit.defId, unit.element),
		})
		Theme.bevel(face)
		Theme.edge(face, Theme.GOLD, 3)
		Icons.setPortrait(Icons.image(face, { Size = UDim2.fromScale(1, 1) }), unit.defId, unit.element, 1)
		center(string.upper(unit.name), 292, 16, Theme.TEXT)
		center(
			if mvp.healing > 0 then `{mvp.damage} DMG  {mvp.healing} HEAL` else `{mvp.damage} DAMAGE`,
			314,
			14,
			Theme.GOLD
		)
	end
	local chain = stats.chain
	if chain then
		local starter = self.units[chain.starter]
		center("LONGEST CHAIN", 356, 16, Theme.TEXT)
		center(`{chain.hits} HITS`, 378, 26, Theme.CRIT)
		center(`{chain.chases} {if chain.chases == 1 then "CHASE" else "CHASES"}, STARTED BY`, 410, 12, Theme.TEXT)
		center(
			string.upper(starter.name),
			426,
			12,
			if string.sub(chain.starter, 1, 1) == "A" then COLOR_ALLY else COLOR_ENEMY
		)
	end
end

function Hud.showResult(self: Hud, text: string, stats: BattleStats.BattleStats)
	self:drawSummary(stats)
	self.resultLabel.Text = text
	self.resultLabel.TextColor3 = if text == "VICTORY"
		then Theme.GOLD
		elseif text == "DEFEAT" then COLOR_ENEMY
		else Color3.new(1, 1, 1)
	self.result.Visible = true
end

function Hud.reset(self: Hud)
	self.result.Visible = false
	self:hideCombo()
	self:setActive(nil)
end

return Hud
