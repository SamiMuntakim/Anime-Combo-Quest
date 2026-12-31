--!strict
-- Battle HUD: round and the turn track in the middle, speed / auto under them,
-- sound, replay and the stage picker at the top right, combo counter, chain banner and result panel.
-- The top left stays free: Roblox puts its own buttons there.

local BattleStats = require("./BattleStats")
local ChainEnd = require("./ChainEnd")
local Clock = require("./Clock")
local Icons = require("./Icons")
local Lettering = require("./Lettering")
local Manifests = require("./Manifests")
local Stage = require("./Stage")
local Theme = require("./Theme")

type UnitInfo = { id: string, defId: string, element: string, name: string }
type Link = { part: Frame, edge: Frame, color: Color3 } -- a face in the chain, and its edge once it isn't the last

-- A fighter's face on the turn track. `x` is where its middle is now.
type Token = {
	id: string,
	root: Frame,
	edge: Frame,
	fill: Frame,
	picture: ImageLabel,
	bar: number,
	x: number,
	shown: boolean,
}

local MARGIN = 6 -- to the edge of the screen
local PLATE = Vector2.new(400, 80) -- round and the turn track
-- The track: a face's middle is at FROM with an empty turn bar and at TO with a full one.
-- Your team runs over the line, the enemy under it. Whoever acts stands big at the end.
local FROM, TO = 100, 324
local FACE, NOW = 28, 48
local LINE_Y = 37 -- the middle of the line
local APART = 30 -- faces of a team stand at least this far from each other: side by side
local SLIDE_SECONDS = 0.3
local ROUND_BAR = 56 -- how wide the round's own little bar is
local COLOR_ALLY = Theme.HP
local COLOR_ENEMY = Theme.HP_ENEMY

local FIELD_WIDTH = 790 -- the widest the card with the battlefield's rule gets
local FIELD_BOTTOM = 112 -- its lower edge, over the move cards and the line above them
local FIELD_SECONDS, TITLE_SECONDS = 4.5, 1.4

-- The chain so far, over the move cards: nobody uses those while it runs.
local LINK_FACE, LINK_GAP = 38, 26 -- a face, and the launch between two
local LINKS_HEIGHT, LINKS_BOTTOM = 50, 88 -- to its lower edge, from the bottom of the screen
local LINKS_PAD = 12
local LINKS_MOST = 8 -- faces; a longer chain starts the strip over

local CHAIN_SKIN = Theme.panelSkin(Theme.SKIN.PURPLE.light)

local COMBO_HALF = 70 -- "12 HITS!"

local PLATE_SIZE = UDim2.fromOffset(PLATE.X, PLATE.Y)

local Hud = {}
Hud.__index = Hud

export type Hud = typeof(setmetatable(
	{} :: {
		clock: Clock.Clock,
		root: Frame,
		roundLabel: TextLabel,
		roundFill: Frame, -- how much of the round is over
		track: Frame,
		tokens: { [string]: Token },
		acting: string?, -- who stands at the end of the track
		now: Token?, -- and the big face there
		order: { string }, -- who comes next, from the log: whoever acts first, "ROUND" where one begins
		slides: number, -- started so far; a new one takes over from the last
		words: Frame, -- the counter and the banner
		chain: Frame, -- who has chased whom so far
		chainCard: Theme.Plaque,
		links: { Link },
		launches: { ImageLabel }, -- after each face but maybe the last
		lastLink: string?, -- who chased last
		combo: Frame,
		comboNumber: TextLabel,
		comboScale: UIScale,
		comboWord: TextLabel,
		comboValue: number,
		chainEnd: ChainEnd.ChainEnd, -- what the chain came to, in the counter's place
		banner: TextLabel,
		title: TextLabel, -- a boss phase, or the battlefield at work
		titleScale: UIScale,
		titles: number, -- shown so far
		titleHalf: number, -- half its width
		field: Theme.Button, -- the battlefield's rule
		fieldCard: Frame,
		fieldText: TextLabel,
		fieldPeeks: number,
		speedButton: Theme.Button,
		replayButton: Theme.Button,
		backButton: Theme.Button, -- previous stage
		nextButton: Theme.Button, -- next stage
		stageLabel: TextLabel,
		stage: Stage.Stage,
		autoButton: Theme.Button,
		soundButton: Theme.Button,
		againButton: Theme.Button, -- on the result screen
		result: Frame,
		resultLabel: TextLabel,
		summary: Frame,
		skins: { [Theme.Button]: Theme.Skin },
		units: { [string]: UnitInfo },
		petPlates: { [string]: Frame }, -- by side
		aside: number, -- how wide the chip at the top left is, 0 without one
		dead: { [string]: boolean },
		forms: { [string]: string }, -- units that are in another form
		onChain: ((shown: boolean) -> ())?, -- the chain covers the line over the move cards
		onResult: ((text: string, stats: BattleStats.BattleStats) -> ())?, -- instead of the result screen
	},
	Hud
))

function Hud.new(clock: Clock.Clock, stage: Stage.Stage): Hud
	local parent = stage.hud
	local root = Theme.frame(parent, { Name = "HudRoot", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	root.ZIndex = 6 -- over the unseen boxes around the units (Controls): zoomed in, they reach the buttons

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
	Theme.label(plate.root, {
		Position = UDim2.fromOffset(12, 13),
		Size = UDim2.fromOffset(ROUND_BAR + 4, 14),
		Text = "ROUND",
		TextColor3 = Theme.GOLD,
		ZIndex = 2,
	})
	local roundLabel = Theme.label(plate.root, {
		Name = "Round",
		Position = UDim2.fromOffset(12, 29),
		Size = UDim2.fromOffset(ROUND_BAR + 4, 28),
		Text = "1",
		TextSize = 30,
		ZIndex = 2,
	})
	local roundBar = Theme.frame(plate.root, {
		Name = "RoundBar",
		Position = UDim2.fromOffset(14, 60),
		Size = UDim2.fromOffset(ROUND_BAR, 4),
		BackgroundColor3 = Theme.OUTLINE,
		ZIndex = 2,
	})
	local roundFill = Theme.frame(roundBar, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Theme.GOLD })
	local track = Theme.frame(plate.root, {
		Name = "TurnTrack",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 2,
	})
	Theme.frame(track, {
		Name = "Line",
		Position = UDim2.fromOffset(FROM - FACE / 2, LINE_Y - 1),
		Size = UDim2.fromOffset(PLATE.X - 14 - NOW - FROM + FACE / 2, 2),
		BackgroundColor3 = Theme.GOLD,
	})

	-- Taller to the touch than they look: nothing sits right below them.
	local speedButton = Theme.button(middle, "1X", {
		Position = UDim2.fromOffset(PLATE.X / 2 - 130, 84),
		Size = UDim2.fromOffset(128, 32),
	}, Theme.SKIN.BLUE, 16)
	local autoButton = Theme.button(middle, "AUTO", {
		Position = UDim2.fromOffset(PLATE.X / 2 + 2, 84),
		Size = UDim2.fromOffset(128, 32),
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

	-- The battlefield's own rule: a chip under PAUSE, and a card with what it does.
	local fieldChip = Theme.button(corner, "", {
		Name = "Field",
		Position = UDim2.fromOffset(0, 72),
		Size = UDim2.fromOffset(152, 32),
		Visible = false,
	}, Theme.panelSkin(Theme.MINT), 8)
	fieldChip.label.TextXAlignment = Enum.TextXAlignment.Left
	fieldChip.label.Position = UDim2.fromOffset(32, 0)
	Icons.mini(fieldChip.plaque.root, "FIELD", { Position = UDim2.fromOffset(9, 7) })
	local fieldCard = Theme.plaque(root, {
		Name = "FieldCard",
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(FIELD_WIDTH, 36),
		Visible = false,
		ZIndex = 45,
	}, Theme.panelSkin(Theme.MINT)).root
	local fieldText = Theme.label(fieldCard, {
		Position = UDim2.fromOffset(12, 10),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
		Text = "",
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

	local chainEnd = ChainEnd.new(clock, words)

	-- Beside the root: over the line above the move cards.
	local chain = Theme.frame(parent, {
		Name = "Chain",
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 11,
	})
	local chainCard = Theme.plaque(chain, { Name = "Back", Size = UDim2.fromScale(1, 1) }, CHAIN_SKIN)

	local title = Theme.label(root, {
		Name = "Title",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(640, 28),
		Visible = false,
		Text = "",
		TextSize = 30,
	})
	local titleScale = Instance.new("UIScale")
	titleScale.Parent = title

	stage:whenFit(function()
		local safe, center = stage.safe, Theme.CANVAS.X / 2
		local top = math.floor(safe.Min.Y / 2) * 2 + MARGIN
		middle.Position = UDim2.fromOffset(center - PLATE.X / 2, top)
		corner.Position = UDim2.fromOffset(math.floor(safe.Max.X / 2) * 2 - MARGIN - 152, top)
		banner.Position = UDim2.fromOffset(center, top + 113)
		combo.Position = UDim2.fromOffset(center - 14, top + 147) -- between and over the front fighters' bars
		title.Position = UDim2.fromOffset(center, top + 136)
		chainEnd:place(center, top)
		chain.Position = UDim2.fromOffset(center, math.floor(safe.Max.Y / 2) * 2 - LINKS_BOTTOM)
		-- Under the fighters' feet: anywhere else it covers somebody.
		fieldCard.Position = UDim2.fromOffset(center, math.floor(safe.Max.Y / 2) * 2 - FIELD_BOTTOM)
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

	local self = setmetatable({
		clock = clock,
		root = root,
		roundLabel = roundLabel,
		roundFill = roundFill,
		track = track,
		tokens = {},
		acting = nil :: string?,
		now = nil :: Token?,
		order = {},
		slides = 0,
		words = words,
		chain = chain,
		chainCard = chainCard,
		links = {},
		launches = {},
		lastLink = nil :: string?,
		combo = combo,
		comboNumber = comboNumber,
		comboScale = comboScale,
		comboWord = comboWord,
		comboValue = 0,
		chainEnd = chainEnd,
		banner = banner,
		title = title,
		titleScale = titleScale,
		titles = 0,
		titleHalf = 0,
		field = fieldChip,
		fieldCard = fieldCard,
		fieldText = fieldText,
		fieldPeeks = 0,
		speedButton = speedButton,
		replayButton = replayButton,
		backButton = backButton,
		nextButton = nextButton,
		stageLabel = stageLabel,
		stage = stage,
		autoButton = autoButton,
		soundButton = soundButton,
		againButton = againButton,
		result = result,
		resultLabel = resultLabel,
		summary = summary,
		skins = {
			[speedButton] = Theme.SKIN.BLUE,
			[autoButton] = Theme.SKIN.GREEN,
			[soundButton] = Theme.SKIN.ORANGE,
		},
		units = {},
		petPlates = {},
		aside = 0,
		dead = {},
		forms = {},
		onChain = nil :: ((boolean) -> ())?,
		onResult = nil :: ((string, BattleStats.BattleStats) -> ())?,
	}, Hud)
	fieldChip.hit.Activated:Connect(function()
		if fieldCard.Visible then
			self:peekField(0)
		else
			self:peekField(FIELD_SECONDS)
		end
	end)
	return self
end

-- The lowest edge of the HUD's upper part over a spot `half` wide to each side of `x`: words
-- and health bars stay below it. `words` also keep off the combo counter.
function Hud.floor(self: Hud, x: number, half: number, words: boolean?): number
	local safe = self.stage.safe
	local top = safe.Min.Y + MARGIN
	local aside = math.abs(x - Theme.CANVAS.X / 2) - half
	local floor = safe.Min.Y
	if self.title.Visible and math.abs(x - self.title.Position.X.Offset) - half < self.titleHalf then
		floor = top + 154
	elseif self.chainEnd.root.Visible and aside < self.chainEnd.half then
		floor = top + ChainEnd.FLOOR
	elseif words and self.combo.Visible and aside < COMBO_HALF then
		floor = top + 170
	elseif aside < 134 then
		floor = top + 116 -- speed and AUTO
	elseif aside < PLATE.X / 2 then
		floor = top + PLATE.Y
	end
	if self.aside > 0 and x - half < safe.Min.X + MARGIN + self.aside then
		floor = math.max(floor, top + 106)
	end
	for side, plate in self.petPlates do
		local at, size = plate.Position, plate.Size
		local left = if side == "A" then at.X.Offset - size.X.Offset else at.X.Offset
		if x + half > left and x - half < left + size.X.Offset then
			floor = math.max(floor, at.Y.Offset + size.Y.Offset)
		end
	end
	if x + half > safe.Max.X - MARGIN - 152 then
		floor = math.max(floor, top + (if self.field.hit.Visible then 106 else 66))
	end
	return floor
end

-- Shows the rule of the battlefield: its name on the chip, and what it does for a while.
function Hud.setField(self: Hud, field: { name: string, text: string }?)
	self.field.hit.Visible = field ~= nil
	self.field.label.Text = if field then field.name else ""
	if field then
		local lines = Lettering.wrap(field.text, 15, FIELD_WIDTH - 24)
		local height = Lettering.height(#lines, 15)
		self.fieldText.Text = field.text
		local width = if #lines > 1 then FIELD_WIDTH - 24 else Lettering.measure(field.text, 15) + 2
		self.fieldText.Size = UDim2.fromOffset(width, height)
		self.fieldCard.Size = UDim2.fromOffset(math.ceil(width / 2) * 2 + 24, height + 22)
	end
	self:peekField(if field then FIELD_SECONDS else 0)
end

-- Opens the card for some seconds of battle time; 0 closes it.
function Hud.peekField(self: Hud, seconds: number)
	self.fieldPeeks += 1
	local mine = self.fieldPeeks
	self.fieldCard.Visible = seconds > 0
	self.field.plaque.glow.Visible = seconds > 0
	if seconds > 0 then
		self.clock:animate(seconds, "linear", function(a)
			if a >= 1 and mine == self.fieldPeeks then
				self:peekField(0)
			end
		end)
	end
end

-- Lights the chip up while the battlefield is at work.
function Hud.flashField(self: Hud)
	local glow = self.field.plaque.glow
	self.clock:animate(TITLE_SECONDS, "linear", function(a)
		glow.Visible = a < 1 or self.fieldCard.Visible
	end)
end

-- Big words under the turn order, in place of the banner. `room`: how far from the middle
-- they may reach to the right, where the boss they are about stands.
function Hud.setTitle(self: Hud, text: string, color: Color3, room: number?)
	self:setBanner("")
	self.chainEnd:hide()
	self.titles += 1
	local mine = self.titles
	self.title.Text, self.title.TextColor3 = text, color
	local half = Lettering.measure(text, self.title.TextSize) / 2
	self.titleHalf = half
	self.title.Position =
		UDim2.fromOffset(Theme.CANVAS.X / 2 - math.max(0, half - (room or half)), self.title.Position.Y.Offset)
	self.title.Visible = true
	self.combo.Visible = false -- the words stand where it does; it comes back after them
	self.clock:animate(0.15, "outQuad", function(a)
		self.titleScale.Scale = 1.6 - 0.6 * a
	end)
	self.clock:animate(TITLE_SECONDS, "linear", function(a)
		if a >= 1 and mine == self.titles then
			self.title.Visible = false
			self.combo.Visible = self.comboValue >= 2
		end
	end)
end

-- A face for the track, green-edged for your team and red for the enemy.
local function face(self: Hud, id: string, name: string, size: number): Token
	local unit = self.units[id]
	local ally = string.sub(id, 1, 1) == "A"
	local fill, edge, root = Theme.tile(self.track, {
		Name = name,
		Size = UDim2.fromOffset(size, size),
		Visible = false,
	}, if ally then COLOR_ALLY else COLOR_ENEMY, Icons.backdrop(unit.defId, unit.element))
	local picture = Icons.image(fill, { Size = UDim2.fromScale(1, 1) })
	Icons.setFace(picture, Manifests.formOf(unit.defId, self.forms[id]), unit.element, if ally then 1 else -1)
	return { id = id, root = root, edge = edge, fill = fill, picture = picture, bar = 0, x = FROM, shown = false }
end

local function clearNow(self: Hud)
	if self.now then
		self.now.root:Destroy()
	end
	self.acting, self.now = nil, nil
end

function Hud.setUnits(self: Hud, units: { UnitInfo })
	self.slides += 1
	clearNow(self)
	for _, token in self.tokens do
		token.root:Destroy()
	end
	table.clear(self.tokens)
	table.clear(self.units)
	table.clear(self.dead)
	table.clear(self.forms)
	self.order = {}
	for _, u in units do
		self.units[u.id] = u
		self.tokens[u.id] = face(self, u.id, u.id, FACE)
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

-- `passed`: how much of the round is over, 0 to 1.
function Hud.setRound(self: Hud, round: number, passed: number?)
	self.roundLabel.Text = tostring(round)
	self.roundFill.Size = UDim2.fromScale(math.clamp(passed or 0, 0, 1), 1)
end

-- A gold edge for whoever acts next, on either team. If that is the unit acting now, its big face is golden already.
local function markNext(self: Hud, order: { string }?)
	self.order = order or self.order
	local nextId: string? = nil
	for i = 2, #self.order do
		local id = self.order[i]
		if self.tokens[id] and not self.dead[id] then
			nextId = id
			break
		end
	end
	for id, token in self.tokens do
		local own = if string.sub(id, 1, 1) == "A" then COLOR_ALLY else COLOR_ENEMY
		-- Twice as thick as the others: the outline is gold, too.
		token.edge.BackgroundColor3 = if id == nextId then Theme.GOLD else own
		token.root.BackgroundColor3 = if id == nextId then Theme.GOLD else Theme.OUTLINE
	end
end

-- Where everybody's middle belongs. Faces of a team that would cover each other make room
-- to the left, or to the right at the very start.
local function places(self: Hud): { [string]: number }
	local out = {}
	for _, side in { "A", "B" } do
		local row: { Token } = {}
		for id, token in self.tokens do
			if token.shown and string.sub(id, 1, 1) == side then
				table.insert(row, token)
			end
		end
		table.sort(row, function(a: Token, b: Token): boolean
			return if a.bar == b.bar then a.id < b.id else a.bar > b.bar
		end)
		local limit = math.huge
		for i, token in row do
			local x = math.min(FROM + (TO - FROM) * token.bar, limit)
			x = math.max(x, FROM + (#row - i) * APART)
			out[token.id] = x
			limit = x - APART
			token.root.ZIndex = 10 - i -- whoever is ahead is in front
		end
	end
	return out
end

local function put(token: Token, x: number)
	token.x = x
	local top = if string.sub(token.id, 1, 1) == "A" then LINE_Y - 1 - FACE else LINE_Y + 1
	token.root.Position = UDim2.fromOffset(math.round(x - FACE / 2), top)
end

-- Slides every face to its place, then `after`.
local function slide(self: Hud, after: (() -> ())?)
	self.slides += 1
	local mine, target, from = self.slides, places(self), {}
	for id in target do
		from[id] = self.tokens[id].x
	end
	self.clock:animate(SLIDE_SECONDS, "outQuad", function(a)
		if mine ~= self.slides then
			return
		end
		for id, x in target do
			put(self.tokens[id], from[id] + (x - from[id]) * a)
		end
		if a >= 1 and after then
			after()
		end
	end)
end

-- A turn begins: everybody moves up to their turn bar (`bars`, living units only), and
-- whoever acts steps off the end of the track. `order` as in the event.
function Hud.startTurn(self: Hud, unitId: string, bars: { [string]: number }, order: { string }?)
	clearNow(self)
	markNext(self, order)
	self.acting = unitId
	for id, token in self.tokens do
		local bar = bars[id]
		if bar and not token.shown then
			put(token, FROM + (TO - FROM) * (if id == unitId then 1 else bar)) -- the first turn, or revived
		end
		token.shown = bar ~= nil
		token.bar = bar or 0
		token.root.Visible = token.shown
	end
	slide(self, function()
		self.tokens[unitId].root.Visible = false
		self.tokens[unitId].shown = false
		local now = face(self, unitId, "Now", NOW)
		now.edge.BackgroundColor3 = Theme.GOLD
		now.root.Position = UDim2.fromOffset(PLATE.X - 14 - NOW, LINE_Y - NOW / 2)
		now.root.Visible = true
		self.now = now
	end)
end

-- A boost, push or steal. Whoever acts right now stays where they are until the turn is over.
function Hud.moveTurn(self: Hud, id: string, bar: number, order: { string }?)
	markNext(self, order)
	local token = self.tokens[id]
	if id ~= self.acting and token.shown then
		token.bar = bar
		slide(self)
	end
end

-- The turn is over: back to the start of the track, or as far as the bar got meanwhile.
function Hud.endTurn(self: Hud, id: string, bar: number)
	self.slides += 1
	clearNow(self)
	local token = self.tokens[id]
	token.shown = not self.dead[id]
	token.root.Visible = token.shown
	token.bar = bar
	for other, x in places(self) do
		put(self.tokens[other], x)
	end
end

-- The unit takes another form, or its own again: its face on the track changes.
function Hud.setForm(self: Hud, id: string, formId: string?)
	self.forms[id] = formId
	local unit = self.units[id]
	for _, token in { self.tokens[id], self.now } :: { Token } do
		if token.id == id then
			local artId = Manifests.formOf(unit.defId, formId)
			Icons.setFace(token.picture, artId, unit.element, if string.sub(id, 1, 1) == "A" then 1 else -1)
		end
	end
end

-- Takes it off the track.
function Hud.markDead(self: Hud, id: string)
	self.dead[id] = true
	markNext(self)
	local token = self.tokens[id]
	token.shown = false
	token.root.Visible = false
end

function Hud.markAlive(self: Hud, id: string)
	self.dead[id] = nil
end

-- Pops the newest part of the chain in, and makes room for it.
local function popLink(self: Hud, part: GuiObject, width: number)
	self.chain.Size = UDim2.fromOffset(width + LINKS_PAD, LINKS_HEIGHT)
	local scale = Instance.new("UIScale")
	scale.Parent = part
	self.clock:animate(0.18, "outQuad", function(a)
		scale.Scale = 1.6 - 0.6 * a
	end)
end

-- Adds a face to the chain, `x` from its left. Parts never move: the strip grows around them.
local function linkFace(self: Hud, id: string, x: number)
	local unit = self.units[id]
	local ally = string.sub(id, 1, 1) == "A"
	local fill, edge, tile = Theme.tile(self.chainCard.root, {
		Name = "Link" .. #self.links + 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(x + LINK_FACE / 2, LINKS_HEIGHT / 2),
		Size = UDim2.fromOffset(LINK_FACE, LINK_FACE),
		ZIndex = 2,
	}, Theme.GOLD, Icons.backdrop(unit.defId, unit.element))
	Icons.setFace(
		Icons.image(fill, { Size = UDim2.fromScale(1, 1) }),
		Manifests.formOf(unit.defId, self.forms[id]),
		unit.element,
		if ally then 1 else -1
	)
	local before = self.links[#self.links]
	if before then
		before.edge.BackgroundColor3 = before.color
	end
	table.insert(self.links, { part = tile, edge = edge, color = if ally then COLOR_ALLY else COLOR_ENEMY })
	popLink(self, tile, x + LINK_FACE)
end

local function showChain(self: Hud, shown: boolean)
	self.chain.Visible = shown
	if self.onChain then
		self.onChain(shown)
	end
end

function Hud.clearChain(self: Hud)
	if #self.links == 0 then
		return
	end
	for _, link in self.links do
		link.part:Destroy()
	end
	for _, icon in self.launches do
		icon:Destroy()
	end
	table.clear(self.links)
	table.clear(self.launches)
	Theme.paint(self.chainCard, CHAIN_SKIN)
	showChain(self, false)
end

-- The last one in the chain launched the enemy: who is next?
function Hud.setLaunch(self: Hud, launch: string)
	local count = #self.links
	if count == 0 then
		return
	elseif self.launches[count] then
		Icons.setMini(self.launches[count], launch)
		return
	end
	local x = LINKS_PAD + count * (LINK_FACE + LINK_GAP) - LINK_GAP / 2
	local icon = Icons.mini(self.chainCard.root, launch, {
		Name = "Launch",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(x, LINKS_HEIGHT / 2),
		ZIndex = 3,
	})
	table.insert(self.launches, icon)
	popLink(self, icon, x + LINK_GAP / 2)
end

-- Somebody jumped in on `trigger`. The first one brings along `starter`, who launched the enemy,
-- and so does the first one that no longer fits: the strip goes on from whoever came before.
function Hud.addLink(self: Hud, starter: string, id: string, trigger: string)
	if #self.links >= LINKS_MOST then
		self:clearChain()
		starter = self.lastLink or starter
	end
	if #self.links == 0 then
		linkFace(self, starter, LINKS_PAD)
		showChain(self, true)
	end
	self:setLaunch(trigger)
	linkFace(self, id, LINKS_PAD + #self.links * (LINK_FACE + LINK_GAP))
	self.lastLink = id
end

-- The team combo lights all of it up.
function Hud.finishChain(self: Hud)
	Theme.paint(self.chainCard, Theme.SKIN.GOLD)
	for _, link in self.links do
		link.edge.BackgroundColor3 = Theme.GOLD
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
	self.chainEnd:hide()
	self.combo.Visible = not self.title.Visible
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
	self:clearChain()
end

-- The chain is over: what it came to stands where the counter was. See ChainEnd.
function Hud.endChain(self: Hud, hits: number, damage: number?, enemy: boolean)
	self:setBanner("")
	self.combo.Visible = false
	if not self.title.Visible then
		self.chainEnd:show(hits, damage, enemy, self.stage.calm)
	end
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
	PASSIVE = { name = "Trick", color = Color3.fromRGB(199, 155, 255) },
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
		local long = Lettering.measure(part.text, 15)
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
	self.title.Visible = false
	self.chainEnd:hide()
	self:setField(nil)
	self:hideCombo()
	self.slides += 1
	clearNow(self)
	for _, token in self.tokens do
		token.shown = false
		token.root.Visible = false
	end
end

return Hud
