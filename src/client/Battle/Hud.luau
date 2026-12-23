--!strict
-- Battle HUD: round and turn order in the middle, skip / speed / auto under them,
-- sound, replay and the stage picker at the top right, combo counter, chain banner and result panel.
-- The top left stays free: Roblox puts its own buttons there.

local BattleStats = require("./BattleStats")
local Clock = require("./Clock")
local Icons = require("./Icons")
local Manifests = require("./Manifests")
local PixelText = require("./PixelText")
local Stage = require("./Stage")
local Theme = require("./Theme")

type UnitInfo = { id: string, defId: string, element: string, name: string }
type Cell = { edge: Frame, fill: Frame, picture: ImageLabel, arrow: Frame, color: Color3 }

local MARGIN = 6 -- to the edge of the screen
local PLATE = Vector2.new(288, 80) -- round and turn order
local CELL, CELL_PITCH = 32, 34
local COLOR_ALLY = Theme.HP
local COLOR_ENEMY = Theme.HP_ENEMY

local PLATE_SIZE = UDim2.fromOffset(PLATE.X, PLATE.Y)

local Hud = {}
Hud.__index = Hud

export type Hud = typeof(setmetatable(
	{} :: {
		clock: Clock.Clock,
		root: Frame,
		roundLabel: TextLabel,
		strip: Frame,
		cells: { [string]: Cell },
		words: Frame, -- the counter and the banner
		combo: Frame,
		comboNumber: TextLabel,
		comboScale: UIScale,
		comboWord: TextLabel,
		comboValue: number,
		banner: TextLabel,
		speedButton: Theme.Button,
		skipButton: Theme.Button,
		replayButton: Theme.Button,
		backButton: Theme.Button, -- previous stage
		nextButton: Theme.Button, -- next stage
		stageLabel: TextLabel,
		autoButton: Theme.Button,
		soundButton: Theme.Button,
		againButton: Theme.Button, -- on the result screen
		result: Frame,
		resultLabel: TextLabel,
		summary: Frame,
		skins: { [Theme.Button]: Theme.Skin },
		units: { [string]: UnitInfo },
		dead: { [string]: boolean },
		forms: { [string]: string }, -- units that are in another form
		onResult: ((text: string, stats: BattleStats.BattleStats) -> ())?, -- instead of the result screen
	},
	Hud
))

function Hud.new(clock: Clock.Clock, stage: Stage.Stage): Hud
	local parent = stage.hud
	local root = Theme.frame(parent, { Name = "HudRoot", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })

	local middle = Theme.frame(root, { Name = "Middle", Size = PLATE_SIZE, BackgroundTransparency = 1 })
	local corner = Theme.frame(root, { Name = "Corner", Size = UDim2.fromOffset(152, 106), BackgroundTransparency = 1 })

	local plate = Theme.plaque(middle, { Name = "Plate", Size = PLATE_SIZE }, Theme.SKIN.GOLD)
	-- A second dark line inside the gold.
	plate.fill.Position, plate.fill.Size = UDim2.fromOffset(8, 8), UDim2.new(1, -16, 1, -18)
	plate.low.Position, plate.low.Size = UDim2.new(0, 8, 0.5, 0), UDim2.new(1, -16, 0.5, -10)
	Theme.frame(plate.root, {
		Position = UDim2.fromOffset(6, 6),
		Size = UDim2.new(1, -12, 1, -14),
		BackgroundColor3 = Theme.OUTLINE,
		ZIndex = 0,
	})
	plate.fill.ZIndex, plate.low.ZIndex = 1, 1
	local roundLabel = Theme.label(plate.root, {
		Position = UDim2.fromOffset(0, 14),
		Size = UDim2.new(1, 0, 0, 14),
		Text = "ROUND 01",
		TextColor3 = Theme.GOLD,
		ZIndex = 2,
	})
	local strip = Theme.frame(plate.root, {
		Name = "TurnStrip",
		Position = UDim2.fromOffset(0, 34),
		Size = UDim2.new(1, 0, 0, CELL),
		BackgroundTransparency = 1,
		ZIndex = 2,
	})

	-- Taller to the touch than they look: nothing sits right below them.
	local skipButton = Theme.button(middle, "SKIP", {
		Position = UDim2.fromOffset(14, 84),
		Size = UDim2.fromOffset(84, 32),
	}, Theme.SKIN.PURPLE, 16)
	local speedButton = Theme.button(middle, "1X", {
		Position = UDim2.fromOffset(102, 84),
		Size = UDim2.fromOffset(84, 32),
	}, Theme.SKIN.BLUE, 16)
	local autoButton = Theme.button(middle, "AUTO", {
		Position = UDim2.fromOffset(190, 84),
		Size = UDim2.fromOffset(84, 32),
	}, Theme.SKIN.GREEN, 16)

	local function iconButton(text: string, glyph: string, x: number, skin: Theme.Skin): Theme.Button
		local made = Theme.button(corner, text, {
			Position = UDim2.fromOffset(x, 0),
			Size = UDim2.fromOffset(74, 66),
		}, skin)
		made.label.TextYAlignment = Enum.TextYAlignment.Bottom
		made.label.Size = UDim2.new(1, 0, 1, -12)
		Icons.glyph(made.plaque.root, glyph, { Position = UDim2.fromOffset(20, 6), Size = Icons.GLYPH })
		return made
	end
	local soundButton = iconButton("SOUND", "SOUND", 0, Theme.SKIN.ORANGE)
	local replayButton = iconButton("REPLAY", "REPLAY", 78, Theme.SKIN.RED)

	local backButton = Theme.button(corner, "<", {
		Position = UDim2.fromOffset(0, 72),
		Size = UDim2.fromOffset(40, 32),
	}, Theme.SKIN.PURPLE, 8)
	local nextButton = Theme.button(corner, ">", {
		Position = UDim2.fromOffset(112, 72),
		Size = UDim2.fromOffset(40, 32),
	}, Theme.SKIN.PURPLE, 8)
	local stageLabel = Theme.label(corner, {
		Position = UDim2.fromOffset(42, 80),
		Size = UDim2.fromOffset(68, 14),
		Text = "",
		TextColor3 = Theme.GOLD,
	})

	local words = Theme.frame(root, { Name = "Words", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local combo = Theme.frame(words, {
		Name = "Combo",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(200, 44),
		BackgroundTransparency = 1,
		Visible = false,
	})
	local comboNumber = Theme.label(combo, {
		Size = UDim2.fromOffset(92, 44),
		Text = "0",
		TextSize = 45,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextYAlignment = Enum.TextYAlignment.Bottom,
	})
	local comboScale = Instance.new("UIScale")
	comboScale.Parent = combo
	local comboWord = Theme.label(combo, {
		Position = UDim2.fromOffset(102, 0),
		Size = UDim2.fromOffset(98, 44),
		Text = "HITS!",
		TextSize = 30,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Bottom,
	})
	local banner = Theme.label(words, {
		Name = "Banner",
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.fromOffset(600, 14),
		Visible = false,
		Text = "",
		TextColor3 = Theme.GOLD,
	})

	stage:whenFit(function()
		local safe, center = stage.safe, Theme.CANVAS.X / 2
		local top = math.floor(safe.Min.Y / 2) * 2 + MARGIN
		middle.Position = UDim2.fromOffset(center - PLATE.X / 2, top)
		corner.Position = UDim2.fromOffset(math.floor(safe.Max.X / 2) * 2 - MARGIN - 152, top)
		banner.Position = UDim2.fromOffset(center, top + 126)
		combo.Position = UDim2.fromOffset(center, top + 172)
	end)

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
	local resultLabel = Theme.label(result, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(426, 12),
		Size = UDim2.fromOffset(600, 56),
		Text = "VICTORY",
		TextSize = 60,
	})
	local summary = Theme.frame(result, { Name = "Summary", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local againButton = Theme.button(result, "PLAY AGAIN", {
		Position = UDim2.fromOffset(336, 418),
		Size = UDim2.fromOffset(180, 40),
	}, Theme.SKIN.RED)

	return setmetatable({
		clock = clock,
		root = root,
		roundLabel = roundLabel,
		strip = strip,
		cells = {},
		words = words,
		combo = combo,
		comboNumber = comboNumber,
		comboScale = comboScale,
		comboWord = comboWord,
		comboValue = 0,
		banner = banner,
		speedButton = speedButton,
		skipButton = skipButton,
		replayButton = replayButton,
		backButton = backButton,
		nextButton = nextButton,
		stageLabel = stageLabel,
		autoButton = autoButton,
		soundButton = soundButton,
		againButton = againButton,
		result = result,
		resultLabel = resultLabel,
		summary = summary,
		skins = {
			[skipButton] = Theme.SKIN.PURPLE,
			[speedButton] = Theme.SKIN.BLUE,
			[autoButton] = Theme.SKIN.GREEN,
			[soundButton] = Theme.SKIN.ORANGE,
		},
		units = {},
		dead = {},
		forms = {},
		onResult = nil :: ((string, BattleStats.BattleStats) -> ())?,
	}, Hud)
end

function Hud.setUnits(self: Hud, units: { UnitInfo })
	table.clear(self.units)
	table.clear(self.dead)
	table.clear(self.forms)
	for _, u in units do
		self.units[u.id] = u
	end
end

-- Shows whether a button's mode is on: a bright outer edge for most, colour for sound.
function Hud.light(self: Hud, b: Theme.Button, on: boolean)
	if b == self.soundButton then
		Theme.paint(b.plaque, if on then self.skins[b] else Theme.SKIN.OFF)
	else
		b.plaque.glow.Visible = on
	end
end

-- Turn order as faces, green-edged for your team and red for the enemy.
function Hud.setRound(self: Hud, round: number, order: { string })
	self.roundLabel.Text = string.format("ROUND %02d", round)
	self.strip:ClearAllChildren()
	table.clear(self.cells)
	local left = (PLATE.X - (#order * CELL_PITCH - (CELL_PITCH - CELL))) // 4 * 2
	for i, id in order do
		local unit = self.units[id]
		local ally = string.sub(id, 1, 1) == "A"
		local color = if ally then COLOR_ALLY else COLOR_ENEMY
		local fill, edge, root = Theme.tile(self.strip, {
			Name = id,
			Position = UDim2.fromOffset(left + (i - 1) * CELL_PITCH, 0),
			Size = UDim2.fromOffset(CELL, CELL),
		}, color, Icons.backdrop(unit.defId, unit.element))
		local picture = Icons.image(fill, { Size = UDim2.fromScale(1, 1) })
		Icons.setFace(picture, Manifests.formOf(unit.defId, self.forms[id]), unit.element, if ally then 1 else -1)
		local arrow = Theme.frame(root, {
			Name = "Now",
			Position = UDim2.fromOffset(0, -4),
			Size = UDim2.new(1, 0, 0, 4),
			BackgroundColor3 = Theme.GOLD,
			Visible = false,
		})
		self.cells[id] = { edge = edge, fill = fill, picture = picture, arrow = arrow, color = color }
		if self.dead[id] then
			self:markDead(id)
		end
	end
	self:setActive(nil)
end

-- The unit takes another form, or its own again: its face in the turn order changes.
function Hud.setForm(self: Hud, id: string, formId: string?)
	self.forms[id] = formId
	local cell, unit = self.cells[id], self.units[id]
	if cell then
		local artId = Manifests.formOf(unit.defId, formId)
		Icons.setFace(cell.picture, artId, unit.element, if string.sub(id, 1, 1) == "A" then 1 else -1)
	end
end

function Hud.setActive(self: Hud, id: string?)
	for cellId, cell in self.cells do
		local active = cellId == id
		cell.edge.BackgroundColor3 = if active then Theme.GOLD else cell.color
		cell.arrow.Visible = active
	end
end

function Hud.markDead(self: Hud, id: string)
	self.dead[id] = true
	local cell = self.cells[id]
	if cell then
		cell.fill.BackgroundColor3 = Color3.fromRGB(30, 28, 36)
		cell.picture.ImageColor3 = Color3.fromRGB(70, 66, 80)
		cell.color = Color3.fromRGB(80, 76, 92)
		cell.edge.BackgroundColor3 = cell.color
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

local ROW, COLUMN = 77, 296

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
type Part = { text: string, color: Color3 }

-- One unit's line: portrait, name, a damage bar split by source, and what each part came to.
local function summaryRow(parent: Frame, unit: UnitInfo, line: BattleStats.Line, y: number, most: number, dead: boolean)
	local ally = string.sub(unit.id, 1, 1) == "A"
	local panel = Theme.plaque(parent, {
		Name = unit.id,
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.fromOffset(COLUMN, ROW - 1),
	}, Theme.panelSkin(if ally then COLOR_ALLY else COLOR_ENEMY))
	local row = panel.root
	local face = Theme.tile(row, {
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.fromOffset(32, 32),
	}, if ally then COLOR_ALLY else COLOR_ENEMY, Icons.backdrop(unit.defId, unit.element))
	local picture = Icons.image(face, { Size = UDim2.fromScale(1, 1) })
	Icons.setFace(picture, unit.defId, unit.element, 1)
	if dead then
		picture.ImageColor3 = Color3.fromRGB(90, 86, 100)
	end
	Theme.label(row, {
		Position = UDim2.fromOffset(48, 8),
		Size = UDim2.fromOffset(180, 14),
		Text = unit.name,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	if line.kills > 0 then
		Theme.label(row, {
			Position = UDim2.fromOffset(COLUMN - 90, 6),
			Size = UDim2.fromOffset(80, 14),
			Text = `{line.kills} KO`,
			TextColor3 = Theme.GOLD,
			TextXAlignment = Enum.TextXAlignment.Right,
		})
	end
	Theme.label(row, {
		Position = UDim2.fromOffset(COLUMN - 70, 22),
		Size = UDim2.fromOffset(60, 14),
		Text = tostring(line.damage),
		TextXAlignment = Enum.TextXAlignment.Right,
	})

	local width = COLUMN - 48 - 58
	local x = 0
	local parts: { Part } = {}
	for _, source in BattleStats.SOURCES do
		local amount = line.sources[source] or 0
		if amount > 0 then
			local style = SOURCE[source]
			local length = math.max(1, math.round(width * amount / most / 2)) * 2
			Theme.frame(row, {
				Name = source,
				Position = UDim2.fromOffset(48 + x, 26),
				Size = UDim2.fromOffset(length, 8),
				BackgroundColor3 = style.color,
			})
			x += length
			table.insert(parts, { text = `{style.name} {amount}`, color = style.color })
		end
	end
	if line.healing > 0 then
		table.insert(parts, { text = `Healed {line.healing}`, color = Theme.HEAL })
	end

	-- As many on a line as fit.
	local left, down = 10, 40
	for _, part in parts do
		local long = PixelText.measure(part.text, 15)
		if left > 10 and left + long > COLUMN - 10 then
			left, down = 10, down + 15
		end
		Theme.label(row, {
			Position = UDim2.fromOffset(left, down),
			Size = UDim2.fromOffset(long, 14),
			Text = part.text,
			TextColor3 = part.color,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		left += long + 12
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
			Position = UDim2.fromOffset(if ally then 10 else Theme.CANVAS.X - 10 - COLUMN, 78),
			Size = UDim2.fromOffset(COLUMN, 330),
			BackgroundTransparency = 1,
		})
		Theme.label(column, {
			Size = UDim2.new(1, 0, 0, 14),
			Text = if ally then "YOUR TEAM" else "ENEMY",
			TextColor3 = if ally then COLOR_ALLY else COLOR_ENEMY,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		for i, line in stats:side(side) do
			summaryRow(column, self.units[line.id], line, 20 + (i - 1) * ROW, most, self.dead[line.id] == true)
		end
	end

	local function center(text: string, y: number, size: number, color: Color3)
		Theme.label(summary, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromOffset(426, y),
			Size = UDim2.fromOffset(230, if size > 22 then 28 else 14),
			Text = text,
			TextSize = size,
			TextColor3 = color,
		})
	end
	local mvp = stats:mvp("A")
	if mvp then
		local unit = self.units[mvp.id]
		center("MVP", 84, 30, Theme.GOLD)
		local face = Theme.tile(summary, {
			Name = "Mvp",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromOffset(426, 122),
			Size = UDim2.fromOffset(112, 112),
		}, Theme.GOLD, Icons.backdrop(unit.defId, unit.element))
		Icons.setPortrait(Icons.image(face, { Size = UDim2.fromScale(1, 1) }), unit.defId, unit.element, 1)
		center(string.upper(unit.name), 244, 15, Theme.TEXT)
		center(
			if mvp.healing > 0 then `{mvp.damage} DMG  {mvp.healing} HEAL` else `{mvp.damage} DAMAGE`,
			264,
			15,
			Theme.GOLD
		)
	end
	local chain = stats.chain
	if chain then
		local starter = self.units[chain.starter]
		center("LONGEST CHAIN", 304, 15, Theme.TEXT)
		center(`{chain.hits} HITS`, 326, 30, Theme.CRIT)
		center(`{chain.chases} {if chain.chases == 1 then "CHASE" else "CHASES"}, STARTED BY`, 364, 15, Theme.TEXT)
		center(
			string.upper(starter.name),
			384,
			15,
			if string.sub(chain.starter, 1, 1) == "A" then COLOR_ALLY else COLOR_ENEMY
		)
	end
end

function Hud.showResult(self: Hud, text: string, stats: BattleStats.BattleStats)
	if self.onResult then
		self.onResult(text, stats)
		return
	end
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
