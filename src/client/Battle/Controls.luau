--!strict
-- Manual play: pick a move, then tap a target. Shows what each choice would do
-- (element match-up and the chain it would start) before committing.
-- In Auto, tapping an enemy sets or clears the focus target instead.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Actor = require("./Actor")
local Clock = require("./Clock")
local HealthBar = require("./HealthBar")
local Icons = require("./Icons")
local KeywordSpots = require("./KeywordSpots")
local Lettering = require("./Lettering")
local Manifests = require("./Manifests")
local MoveText = require("./MoveText")
local Sfx = require("./Sfx")
local Stage = require("./Stage")
local StatusChips = require("./StatusChips")
local StatusTips = require("./StatusTips")
local Theme = require("./Theme")
local UnitCard = require("./UnitCard")

local BattleSim = require(ReplicatedStorage.Shared.BattleSim)
local Query = require(ReplicatedStorage.Shared.BattleSim.Query)
local Targeting = require(ReplicatedStorage.Shared.BattleSim.Targeting)

local KEYS = { [Enum.KeyCode.One] = "ATTACK", [Enum.KeyCode.Two] = "SKILL", [Enum.KeyCode.Three] = "ULT" }

-- The moves a player picks from: the cards.
local MOVES = { "ATTACK", "SKILL", "ULT" }
-- The two parts of a kit that work on their own. They are lines on the unit's plate, not
-- cards, so nobody takes them for moves; tapping them only explains them.
local TRAITS = { "PASSIVE", "CHASE" }

local PLATE = Vector2.new(288, 84) -- the active unit, on the left
local TRAITS_X = 184 -- where the traits start on the plate; every name fits left of them in two lines
local CARD = Vector2.new(180, 84)
local CARD_TEXT = 64 -- where a card's words start, right of the icon
local GAP = 4
local DOCK_WIDTH = PLATE.X + #MOVES * (GAP + CARD.X)
local CHIPS = 142 -- room for the statuses over the plate; the info line starts after them
local DOCK_MARGIN = 4 -- under the cards
local TARGET = Vector2.new(68, 124) -- tap box around a unit
local CHASER = 24 -- size of the chaser faces under a target
local CHASERS_Y = -8 -- they start at its toes, so the damage under them stays clear of the info line
local TEXT = 15 -- TextSize
local INFO = Vector2.new(DOCK_WIDTH - CHIPS - 34, 32) -- the line about a move
-- An explained part stays this long after the mouse left it, to reach the keywords in its text.
local LINGER = 0.5
local HOLD = 0.4 -- seconds a fighter is held before its card opens

local ACCENTS = Theme.MOVE

type Card = {
	button: TextButton,
	plaque: Theme.Plaque,
	iconBox: Frame,
	icon: ImageLabel,
	shade: Frame,
	cooldown: TextLabel,
	silence: ImageLabel,
	name: TextLabel,
	tag: Frame,
}
-- `lit` is the light behind it while it is explained or goes off.
type Trait = { button: TextButton, lit: Frame, iconBox: Frame, icon: ImageLabel }
type Plate = {
	box: Frame,
	picture: ImageLabel,
	element: ImageLabel,
	name: TextLabel,
	bar: HealthBar.HealthBar,
	chips: Frame,
}
-- `at` and `zoom` are where the button was put last.
type TargetBox = { button: TextButton, chain: Frame, tag: TextLabel, at: Vector2?, zoom: number? }

local Controls = {}
Controls.__index = Controls

export type Controls = typeof(setmetatable(
	{} :: {
		clock: Clock.Clock,
		stage: Stage.Stage,
		sfx: Sfx.Sfx,
		dock: Frame,
		plate: Plate,
		info: TextLabel,
		words: Frame, -- over the keywords in `info`
		cards: { [string]: Card },
		traits: { [string]: Trait },
		targetLayer: Frame,
		boxes: { [string]: TargetBox },
		actors: { [string]: Actor.Actor },
		auto: boolean,
		focusId: string?,
		state: any,
		awaiting: any,
		forecasts: { [string]: BattleSim.Forecast }, -- for the turn being chosen
		chipsVersion: number, -- the statuses drawn on the plate
		shownId: string?, -- whose kit the bar shows
		selected: string?,
		inspect: string?, -- kit part being explained instead of the selected move
		leaves: number?, -- when that ends, as the mouse is gone
		reading: boolean, -- the mouse is on the line about it
		thread: thread?,
		card: UnitCard.UnitCard, -- about one fighter
		holding: string?, -- a fighter being held down
		holdUntil: number, -- when that opens its card
		held: boolean, -- it did, so letting go is no tap
	},
	Controls
))

-- A move to press: icon, kind, name and the combo state it starts.
local function makeCard(parent: Frame, slot: string, x: number): Card
	local made = Theme.button(parent, "", {
		Name = slot,
		Position = UDim2.fromOffset(x, 0),
		Size = UDim2.fromOffset(CARD.X, CARD.Y),
	}, Theme.panelSkin(ACCENTS[slot]))
	local face = made.plaque.root
	Theme.label(face, {
		Position = UDim2.fromOffset(CARD_TEXT, 6),
		Size = UDim2.fromOffset(80, 14),
		Text = slot,
		TextColor3 = ACCENTS[slot],
		TextStrokeTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local outside = Theme.frame(face, {
		Name = "IconBox",
		Position = UDim2.fromOffset(8, 14),
		Size = UDim2.fromOffset(52, 52),
		BackgroundColor3 = Theme.OUTLINE,
	})
	local iconBox = Theme.frame(outside, { Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, -4) })
	local icon = Icons.image(iconBox, { Size = UDim2.fromScale(1, 1) })
	local shade = Theme.frame(iconBox, {
		Name = "Shade",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.OUTLINE,
		BackgroundTransparency = 0.35,
		Visible = false,
		ZIndex = 2,
	})
	return {
		button = made.hit,
		plaque = made.plaque,
		iconBox = iconBox,
		icon = icon,
		shade = shade,
		cooldown = Theme.label(shade, { Size = UDim2.fromScale(1, 1), Text = "", TextSize = 30 }),
		silence = Icons.glyph(shade, "SILENCE", { Size = Icons.GLYPH, Visible = false }),
		name = Theme.label(face, {
			Position = UDim2.fromOffset(CARD_TEXT, 25),
			Size = UDim2.fromOffset(CARD.X - CARD_TEXT - 6, 32),
			LineHeight = 8 / 9,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Text = "",
		}),
		tag = Theme.frame(face, {
			Name = "Tag",
			Position = UDim2.fromOffset(CARD_TEXT, 58),
			Size = UDim2.fromOffset(CARD.X - CARD_TEXT - 6, 18),
			BackgroundTransparency = 1,
		}),
	}
end

-- What works on its own: an icon and a word on the plate, with no frame of its own.
-- Together they fill the plate's height, so fingers find them.
local function makeTrait(plateBox: Frame, slot: string, index: number): Trait
	local button = Instance.new("TextButton")
	button.Name = slot
	button.BackgroundTransparency = 1
	button.AutoButtonColor = false
	button.Text = ""
	button.Position = UDim2.fromOffset(TRAITS_X, (index - 1) * PLATE.Y / 2)
	button.Size = UDim2.fromOffset(PLATE.X - TRAITS_X, PLATE.Y / 2)
	button.Parent = plateBox
	local row = Theme.frame(button, {
		Name = "Row",
		Position = UDim2.fromOffset(6, if index == 1 then 8 else 0),
		Size = UDim2.new(1, -12, 0, 32),
		BackgroundTransparency = 1,
	})
	local lit = Theme.frame(row, {
		Name = "Lit",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = ACCENTS[slot],
		BackgroundTransparency = 1,
	})
	local iconBox = Theme.frame(row, {
		Name = "IconBox",
		Position = UDim2.fromOffset(2, 2),
		Size = UDim2.fromOffset(28, 28),
	})
	Theme.label(row, {
		Position = UDim2.fromOffset(34, 8),
		Size = UDim2.new(1, -34, 0, 14),
		Text = slot:sub(1, 1) .. slot:sub(2):lower(),
		TextColor3 = Theme.GLANCE,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	return {
		button = button,
		lit = lit,
		iconBox = iconBox,
		icon = Icons.image(iconBox, { Size = UDim2.fromScale(1, 1) }),
	}
end

-- The combo state a move starts: its small icon and its name.
local function drawTag(tag: Frame, state: string?)
	tag:ClearAllChildren()
	if not state then
		return
	end
	Icons.mini(tag, state, {})
	local label = Theme.STATE_LABEL[state]
	Theme.label(tag, {
		Position = UDim2.fromOffset(22, 2),
		Size = UDim2.fromOffset(90, 14),
		Text = label:sub(1, 1) .. label:sub(2):lower(),
		TextColor3 = Theme.GOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
end

function Controls.new(clock: Clock.Clock, stage: Stage.Stage, sfx: Sfx.Sfx): Controls
	local hud = stage.hud
	local targetLayer =
		Theme.frame(hud, { Name = "Targets", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5 })
	-- Unit plate and cards, floating over the deck at the bottom of the screen.
	local dock = Theme.frame(hud, {
		Name = "Dock",
		Size = UDim2.fromOffset(DOCK_WIDTH, CARD.Y),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 10,
	})
	stage:whenFit(function()
		local bottom = math.floor(stage.safe.Max.Y / 2) * 2
		dock.Position = UDim2.fromOffset((Theme.CANVAS.X - DOCK_WIDTH) / 2, bottom - DOCK_MARGIN - CARD.Y)
	end)
	local plateBox = Theme.plaque(dock, {
		Name = "Plate",
		Size = UDim2.fromOffset(PLATE.X, PLATE.Y),
	}, Theme.panelSkin(Theme.SKIN.GOLD.light)).root
	local outside = Theme.frame(plateBox, {
		Name = "Face",
		Position = UDim2.fromOffset(6, 8),
		Size = UDim2.fromOffset(56, 68),
		BackgroundColor3 = Theme.OUTLINE,
	})
	local face = Theme.frame(outside, {
		Position = UDim2.fromOffset(2, 2),
		Size = UDim2.new(1, -4, 1, -4),
		ClipsDescendants = true,
	})
	local plate: Plate = {
		box = face,
		picture = Icons.image(face, { Position = UDim2.fromOffset(0, 12), Size = UDim2.fromOffset(52, 52) }),
		element = Icons.image(plateBox, { Position = UDim2.fromOffset(-6, -8), Size = Icons.GLYPH, ZIndex = 2 }),
		name = Theme.label(plateBox, {
			Position = UDim2.fromOffset(66, 10),
			Size = UDim2.fromOffset(TRAITS_X - 68, 32),
			LineHeight = 8 / 9,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Text = "",
		}),
		bar = HealthBar.new(clock, plateBox, false, true, {
			Position = UDim2.fromOffset(66, 54),
			Size = UDim2.fromOffset(TRAITS_X - 72, 22),
		}),
		-- Above the plate, stacking up if there are many.
		chips = Theme.frame(plateBox, {
			Name = "Statuses",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromOffset(26, -4),
			Size = UDim2.fromOffset(CHIPS, 24),
			BackgroundTransparency = 1,
		}),
	}

	-- Between the unit and what works on its own.
	Theme.frame(plateBox, {
		Name = "Divider",
		Position = UDim2.fromOffset(TRAITS_X, 10),
		Size = UDim2.fromOffset(2, PLATE.Y - 22),
		BackgroundColor3 = Theme.EDGE,
		BackgroundTransparency = 0.5,
	})

	-- What the chosen move does, over the cards. A second line grows upwards.
	local info = Theme.label(dock, {
		Name = "Info",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromOffset(CHIPS + 34, -8),
		Size = UDim2.fromOffset(INFO.X, INFO.Y),
		TextWrapped = true,
		RichText = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Bottom,
		Text = "",
	})
	local words = Theme.frame(info, { Name = "Keywords", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })

	local self = setmetatable({
		clock = clock,
		stage = stage,
		sfx = sfx,
		dock = dock,
		plate = plate,
		info = info,
		words = words,
		cards = {},
		traits = {},
		targetLayer = targetLayer,
		boxes = {},
		actors = {} :: { [string]: Actor.Actor },
		auto = false,
		focusId = nil :: string?,
		state = nil :: any,
		awaiting = nil :: any,
		forecasts = {},
		chipsVersion = -1,
		shownId = nil :: string?,
		selected = nil :: string?,
		inspect = nil :: string?,
		leaves = nil :: number?,
		reading = false,
		thread = nil :: thread?,
		card = nil :: any,
		holding = nil :: string?,
		holdUntil = 0,
		held = false,
	}, Controls)

	-- Hovering explains a part without choosing it.
	local function explainOnHover(button: TextButton, slot: string)
		local function hover(inside: boolean)
			if UserInputService:GetLastInputType() == Enum.UserInputType.Touch then
				return
			end
			if inside then
				self.inspect, self.leaves = slot, nil
				self:lightTraits()
				self:refreshInfo()
			elseif self.inspect == slot then
				self.leaves = clock.real + LINGER
			end
		end
		button.MouseEnter:Connect(function()
			hover(true)
		end)
		button.MouseLeave:Connect(function()
			hover(false)
		end)
	end

	for i, slot in MOVES do
		local card = makeCard(dock, slot, PLATE.X + GAP + (i - 1) * (CARD.X + GAP))
		self.cards[slot] = card
		if UserInputService.KeyboardEnabled then
			-- Keyboard shortcut.
			Theme.label(card.plaque.root, {
				Name = "Key",
				Position = UDim2.fromOffset(CARD.X - 18, 8),
				Size = UDim2.fromOffset(10, 14),
				Text = tostring(i),
				TextColor3 = Theme.GLANCE,
				TextStrokeTransparency = 1,
				TextXAlignment = Enum.TextXAlignment.Right,
			})
		end
		card.button.Activated:Connect(function()
			if self.thread then
				sfx:play("tap") -- a tap before the turn does nothing, so it's silent
			end
			self:tapMove(slot)
		end)
		explainOnHover(card.button, slot)
	end

	for i, slot in TRAITS do
		local trait = makeTrait(plateBox, slot, i)
		self.traits[slot] = trait
		trait.button.Activated:Connect(function()
			sfx:play("tap")
			local again = self.inspect == slot and UserInputService:GetLastInputType() == Enum.UserInputType.Touch
			self.inspect, self.leaves = if again then nil else slot, nil
			self:refresh()
		end)
		explainOnHover(trait.button, slot)
	end

	info.MouseEnter:Connect(function()
		self.reading = true
	end)
	info.MouseLeave:Connect(function()
		self.reading = false
		if self.leaves then
			self.leaves = clock.real + LINGER
		end
	end)
	table.insert(clock.onStep, function()
		if self.leaves and not self.reading and clock.real >= self.leaves then
			self.leaves, self.inspect = nil, nil
			self:lightTraits()
			self:refreshInfo()
		end
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		local slot = KEYS[input.KeyCode]
		if slot and not processed then
			self:tapMove(slot)
		end
	end)

	-- Every status icon explains itself, over the units and on the plate, and so does every
	-- keyword in the line about a move and on a fighter's card.
	local tips = StatusTips.new(clock, stage, function()
		local rows: { StatusTips.Row } = {}
		if self.card.id then -- it covers the rest
			for _, spots in self.card.spots do
				table.insert(rows, { chips = spots })
			end
			return rows
		end
		table.insert(rows, { chips = words })
		for _, actor in self.actors do
			if actor.alive and actor.overlay.Visible then
				table.insert(rows, { chips = actor.chips, actor = actor })
			end
		end
		local shown = if self.shownId then self.actors[self.shownId] else nil
		if shown then
			table.insert(rows, { chips = plate.chips, actor = shown })
		end
		return rows
	end)

	self.card = UnitCard.new(stage, function(point)
		return tips:touches(point)
	end)
	table.insert(clock.onStep, function()
		if self.holding and clock.real >= self.holdUntil then
			local id = self.holding
			self.holding, self.held = nil, true
			self:openCard(id)
		end
	end)

	-- Target boxes follow their units, and the plate follows the shown unit's health.
	table.insert(clock.onStep, function()
		for id, box in self.boxes do
			local actor = self.actors[id]
			if actor then
				local at, zoom = stage:toScreen(actor.pos + Vector2.new(0, 4)), stage.view.zoom
				if at ~= box.at or zoom ~= box.zoom then
					box.at, box.zoom = at, zoom
					box.button.Position = UDim2.fromOffset(at.X, at.Y)
					box.button.Size = UDim2.fromOffset(TARGET.X * zoom, TARGET.Y * zoom)
					box.button.ZIndex = math.max(1, actor.pos.Y // 8) -- the front row is tapped first
				end
			end
		end
		local shown = if self.shownId then self.actors[self.shownId] else nil
		if shown then
			plate.bar:set(shown.hp, shown.shield, shown.maxHp)
			if self.chipsVersion ~= shown.statusVersion then
				self.chipsVersion = shown.statusVersion
				StatusChips.draw(plate.chips, shown.statuses, 4, false)
			end
		end
	end)
	return self
end

-- Call after the units exist (first events of a battle played).
function Controls.setActors(self: Controls, actors: { [string]: Actor.Actor })
	self.targetLayer:ClearAllChildren()
	table.clear(self.boxes)
	self.actors = actors
	self.shownId, self.holding = nil, nil
	self.card:close()
	for id, actor in actors do
		local b = Instance.new("TextButton")
		b.Name = id
		b.AnchorPoint = Vector2.new(0.5, 1)
		b.Position = UDim2.fromOffset(actor.pos.X, actor.pos.Y + 4)
		b.Size = UDim2.fromOffset(TARGET.X, TARGET.Y)
		b.BackgroundTransparency = 1
		b.Text = ""
		b.Parent = self.targetLayer
		self.boxes[id] = {
			button = b,
			-- Both under the feet, so they never cover names and HP bars.
			chain = Theme.frame(b, {
				Name = "Chain",
				Position = UDim2.new(0, 0, 1, CHASERS_Y),
				Size = UDim2.new(1, 0, 0, CHASER),
				BackgroundTransparency = 1,
			}),
			tag = Theme.label(b, {
				AnchorPoint = Vector2.new(0.5, 0),
				Size = UDim2.fromOffset(120, 14),
				Text = "",
				RichText = true,
			}),
		}
		b.InputBegan:Connect(function(input)
			local kind = input.UserInputType
			if kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1 then
				self.holding, self.holdUntil, self.held = id, self.clock.real + HOLD, false
				self.card.finger = input
			elseif kind == Enum.UserInputType.MouseButton2 then
				self:openCard(id)
			end
		end)
		b.InputEnded:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseMovement then
				self.holding = nil
			end
		end)
		b.MouseLeave:Connect(function()
			self.holding = nil
		end)
		b.Activated:Connect(function()
			if self.held then
				self.held = false
				return
			end
			self:tapUnit(id)
		end)
	end
	self:refresh()
end

function Controls.action(self: Controls, slot: string?): any
	if self.awaiting then
		for _, action in self.awaiting.actions do
			if action.slot == slot then
				return action
			end
		end
	end
	return nil
end

function Controls.tapMove(self: Controls, slot: string)
	local action = self:action(slot)
	if not action then
		return
	end
	if self.selected == slot and #action.targets == 0 then
		self:submit({ slot = slot })
		return
	end
	self.selected, self.inspect = slot, nil
	self:refresh()
end

function Controls.tapUnit(self: Controls, id: string)
	local action = self:action(self.selected)
	if action and table.find(action.targets, id) then
		self:submit({ slot = self.selected, targetId = id })
	elseif self.auto and string.sub(id, 1, 1) == "B" and self.actors[id].alive then
		self.focusId = if self.focusId == id then nil else id
		self:refresh()
	end
end

-- Everything about one fighter, friend or enemy.
function Controls.openCard(self: Controls, id: string)
	local unit, actor = if self.state then self.state.units[id] else nil, self.actors[id]
	if unit and actor and actor.alive then
		self.sfx:play("tap")
		self.card:open(unit, actor)
	end
end

function Controls.submit(self: Controls, input: any)
	local thread = self.thread
	self.thread, self.awaiting, self.selected = nil, nil, nil
	if not self.auto then
		self.sfx:play("confirm")
	end
	self:refresh()
	if thread then
		task.spawn(thread, input)
	end
end

function Controls.suggestion(self: Controls): any
	self.state.options.focus = if self.focusId then { A = self.focusId } else nil
	return BattleSim.suggest(self.state, self.awaiting.unitId)
end

function Controls.setAuto(self: Controls, auto: boolean)
	self.auto = auto
	if not auto then
		self.focusId = nil
	end
	if auto and self.thread then
		self:submit(self:suggestion()) -- resolve the turn that was waiting
	else
		self:refresh()
	end
end

-- Yields until the player (or Auto) decides what `awaiting.unitId` does.
function Controls.request(self: Controls, state: any, awaiting: any): any
	self.state, self.awaiting = state, awaiting
	self.forecasts = {}
	self.inspect = nil
	self:showUnit(state.units[awaiting.unitId])
	if self.auto then
		local input = self:suggestion()
		self.awaiting = nil
		self:refresh()
		return input
	end
	self.selected = self:suggestion().slot -- start on a sensible move
	self.thread = coroutine.running()
	self:refresh()
	return coroutine.yield()
end

-- Forgets a pending request (battle restarted).
function Controls.cancel(self: Controls)
	self.thread, self.awaiting, self.selected, self.focusId = nil, nil, nil, nil
	self.state, self.holding = nil, nil
	self.card:close()
	self.shownId, self.inspect = nil, nil
	self:refresh()
end

-- Fills the bar with a unit's whole kit. Cooldowns are as of the start of its turn.
function Controls.showUnit(self: Controls, unit: any)
	self.shownId = unit.id
	local plate = self.plate
	local backdrop = Icons.backdrop(unit.defId, unit.element)
	plate.box.BackgroundColor3 = backdrop
	Icons.setPortrait(plate.picture, Manifests.formOf(unit.defId, unit.formId), unit.element, 1)
	Icons.setGlyph(plate.element, unit.element)
	plate.name.Text = unit.name
	local actor = self.actors[unit.id]
	if actor then
		plate.bar:set(actor.hp, actor.shield, actor.maxHp, true)
		self.chipsVersion = -1
	end

	for slot, trait in self.traits do
		trait.iconBox.BackgroundColor3 = backdrop
		Icons.setMove(trait.icon, unit.defId, slot)
		trait.button.Visible = slot ~= "PASSIVE" or unit.passive ~= nil
	end

	for slot, card in self.cards do
		card.iconBox.BackgroundColor3 = backdrop
		Icons.setMove(card.icon, unit.defId, slot)
		local move = unit.kit[slot]
		card.name.Text = move.name
		local cooldown = unit.cooldowns[slot]
		local silenced = unit.statuses.SILENCE ~= nil and slot ~= "ATTACK"
		-- The battlefield may allow no Ults yet: the round they open in, if that comes later.
		local state = self.state
		local field = if slot == "ULT" and state then state.options.field else nil
		local opens = if field and not Targeting.ultsOpen(state) then field.ultFrom else 0
		local closed = opens > 0 and opens > state.round + cooldown
		card.shade.Visible = cooldown > 0 or silenced or closed
		card.cooldown.TextSize = if closed then TEXT else 30
		card.cooldown.Text = if closed then `R{opens}` elseif cooldown > 0 then tostring(cooldown) else ""
		card.silence.Visible = silenced and cooldown <= 0 and not closed
		drawTag(card.tag, MoveText.applies(move))
	end
end

-- Lights the trait being explained.
function Controls.lightTraits(self: Controls)
	for slot, trait in self.traits do
		trait.lit.BackgroundColor3 = ACCENTS[slot]
		trait.lit.BackgroundTransparency = if self.inspect == slot then 0.6 else 1
	end
end

-- Flashes the passive when the shown unit's passive goes off.
function Controls.pulsePassive(self: Controls, unitId: string)
	if unitId ~= self.shownId then
		return
	end
	local lit = self.traits.PASSIVE.lit
	self.clock:animate(0.7, "outQuad", function(a)
		lit.BackgroundColor3 = Theme.GOLD
		lit.BackgroundTransparency = a
		if a >= 1 then
			self:lightTraits()
		end
	end)
end

-- Writes the line over the cards, with its keywords coloured and underlined.
function Controls.say(self: Controls, text: string)
	text = string.gsub(text, " +", " ")
	KeywordSpots.write(self.info, self.words, text, INFO.X, function(lines)
		return INFO.Y - Lettering.height(lines, TEXT)
	end)
end

-- The line over the cards: what the selected (or hovered) part does.
function Controls.refreshInfo(self: Controls)
	local unit = if self.shownId and self.state then self.state.units[self.shownId] else nil
	if not unit then
		return
	end
	local slot = self.inspect or self.selected
	if slot == "PASSIVE" then
		self:say(`PASSIVE: {if unit.passive then unit.passive.text or unit.passive.name else "none"}`)
	elseif slot == "CHASE" then
		local chase = unit.kit.CHASE
		self:say(`CHASE, automatic on {MoveText.waitsFor(chase)}: {MoveText.describe(chase)}`)
	elseif slot then
		local action = self:action(slot)
		local prompt = if not action or slot ~= self.selected
			then ""
			elseif #action.targets == 0 then "   > TAP AGAIN TO USE"
			else "   > TAP A TARGET"
		self:say(MoveText.describe(unit.kit[slot]) .. prompt)
	else
		self:say(if self.auto then "AUTO: tap an enemy to focus it" else "")
	end
end

-- Redraws the bar and target boxes from the current selection.
function Controls.refresh(self: Controls)
	local awaiting = self.awaiting
	local waiting = awaiting ~= nil and self.thread ~= nil
	self.dock.Visible = self.shownId ~= nil

	local action = if waiting then self:action(self.selected) else nil
	local unit = if waiting then self.state.units[awaiting.unitId] else nil

	for slot, card in self.cards do
		local selected = slot == self.selected
		local legal = self:action(slot) ~= nil
		-- An Ult that can be used has a soft gold edge until it is chosen.
		local ready = slot == "ULT" and legal and waiting
		card.plaque.glow.Visible = selected or ready
		card.plaque.glow.BackgroundColor3 = if selected then Theme.SKIN.GOLD.light else Theme.GOLD
		card.plaque.glow.BackgroundTransparency = if selected then 0 else 0.35
		Theme.paint(card.plaque, (if selected then Theme.selectedSkin else Theme.panelSkin)(ACCENTS[slot]))
		card.button.Position = UDim2.fromOffset(card.button.Position.X.Offset, if selected then -4 else 0)
		-- Faded while nobody is asked: the cards are still those of the last unit, and a
		-- tap that seemed to count would let the next one fire a move nobody chose.
		local idle = not waiting and not self.auto
		card.name.TextTransparency = if idle then 0.6 elseif waiting and not legal then 0.35 else 0
		card.icon.ImageTransparency = if idle then 0.6 else 0
	end
	self:lightTraits()
	self:refreshInfo()

	for id, box in self.boxes do
		local actor = self.actors[id]
		local isTarget = action ~= nil and table.find(action.targets, id) ~= nil
		local isFocus = self.auto and self.focusId == id and actor.alive
		box.button.Visible = actor.alive
		box.chain:ClearAllChildren()
		box.tag.Text = if isFocus then "FOCUS" else ""
		local rows = 0
		if isTarget and unit then
			rows = self:drawForecast(box, unit, self.state.units[id])
		end
		box.tag.Position = UDim2.new(0.5, 0, 1, if rows > 0 then CHASERS_Y + rows * CHASER else 4)
	end
end

-- Lights the chasers' faces up in gold when the whole team would strike at the end.
local function drawTeamCombo(chain: Frame, left: number, width: number)
	Theme.frame(chain, {
		Name = "TeamEdge",
		Position = UDim2.new(0.5, left - 2, 0, -2),
		Size = UDim2.fromOffset(width + 4, CHASER + 4),
		BackgroundColor3 = Theme.GOLD,
		ZIndex = 0,
	})
	Theme.label(chain, {
		Name = "TeamCombo",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, -2),
		Size = UDim2.fromOffset(120, 14),
		Text = "TEAM COMBO",
		TextColor3 = Theme.GOLD,
	})
end

-- Stands where the faces would be.
local function drawNoLaunch(chain: Frame)
	Theme.label(chain, {
		Name = "NoLaunch",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(120, 14),
		Text = "NO LAUNCH",
		TextColor3 = Theme.GLANCE,
	})
end

-- What the selected move would do to `target`: who chases, left to right, and
-- the expected damage. Returns the number of portrait rows drawn.
function Controls.drawForecast(self: Controls, box: TargetBox, unit: any, target: any): number
	if target.side == unit.side then
		return 0
	end
	local key = `{self.selected}>{target.id}`
	local forecast = self.forecasts[key] or BattleSim.forecast(self.state, unit.id, self.selected :: any, target.id)
	self.forecasts[key] = forecast
	local count = #forecast.chasers
	-- Squeezed together when a passive makes the chain longer than usual.
	local pitch = math.min(CHASER + 2, (TARGET.X + 40) // math.max(count, 1))
	if forecast.team then
		drawTeamCombo(box.chain, -((count * pitch) // 4 * 2), (count - 1) * pitch + CHASER)
	end
	for i, id in forecast.chasers do
		local chaser = self.state.units[id]
		local face = Theme.frame(box.chain, {
			Name = id,
			Position = UDim2.new(0.5, (i - 1) * pitch - (count * pitch) // 4 * 2, 0, 0),
			Size = UDim2.fromOffset(CHASER, CHASER),
			BackgroundColor3 = Icons.backdrop(chaser.defId, chaser.element),
			ZIndex = i,
		})
		Icons.setFace(
			Icons.image(face, { Size = UDim2.fromScale(1, 1) }),
			Manifests.formOf(chaser.defId, chaser.formId),
			chaser.element,
			if unit.side == "A" then 1 else -1
		)
	end

	local tags = {}
	if target.statuses.DODGE then
		table.insert(tags, `<font color="#{Theme.STATUS.DODGE.color:ToHex()}">DODGES</font>`)
	elseif Query.protector(self.state, target) then
		table.insert(tags, `<font color="#{Theme.GLANCE:ToHex()}">IMMUNE</font>`)
	elseif forecast.damage > 0 then
		table.insert(
			tags,
			if forecast.lethal
				then `{forecast.damage} <font color="#{Theme.CRIT:ToHex()}">KO!</font>`
				else `{forecast.damage}`
		)
		local relation = Query.elementRelation(unit.element, target.element)
		if target.statuses.SLEEP then
			table.insert(tags, `<font color="#{Theme.STATUS.SLEEP.color:ToHex()}">WAKES</font>`)
		elseif target.statuses.FREEZE then
			table.insert(tags, `<font color="#{Theme.STATUS.FREEZE.color:ToHex()}">SHATTERS</font>`)
		elseif relation > 0 then
			table.insert(tags, `<font color="#{Theme.HEAL:ToHex()}">STRONG</font>`)
		elseif relation < 0 then
			table.insert(tags, `<font color="#{Theme.GLANCE:ToHex()}">WEAK</font>`)
		end
	end
	box.tag.Text = table.concat(tags, " ")
	-- "IMMUNE" already says it all.
	if forecast.noLaunch and not Query.protector(self.state, target) then
		drawNoLaunch(box.chain)
		return 1
	end
	return if count > 0 then 1 else 0
end

return Controls
