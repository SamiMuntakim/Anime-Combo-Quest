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
local MoveText = require("./MoveText")
local Sfx = require("./Sfx")
local Stage = require("./Stage")
local StatusChips = require("./StatusChips")
local StatusTips = require("./StatusTips")
local Theme = require("./Theme")

local BattleSim = require(ReplicatedStorage.Shared.BattleSim)
local Query = require(ReplicatedStorage.Shared.BattleSim.Query)

local KEYS = { [Enum.KeyCode.One] = "ATTACK", [Enum.KeyCode.Two] = "SKILL", [Enum.KeyCode.Three] = "ULT" }

-- The two parts of a kit that work on their own; tapping them only explains them.
local AUTOMATIC = { "CHASE", "PASSIVE" }

local COLOR_SELECTED = Color3.fromRGB(154, 28, 76)
local COLOR_AUTOMATIC = Color3.fromRGB(36, 33, 64)
local PLATE = Vector2.new(189, 105) -- the active unit, on the left
local CARD = Vector2.new(144, 74)
local CARD_Y = 28
local DOCK_HEIGHT = 110
local TARGET = Vector2.new(92, 124) -- tap box around a unit
local CHASER = 16 -- size of the chaser portraits under a target

local ACCENTS: { [string]: Color3 } = {
	ATTACK = Color3.fromRGB(255, 119, 105),
	SKILL = Color3.fromRGB(98, 204, 255),
	ULT = Theme.GOLD,
	CHASE = Theme.MINT,
	PASSIVE = Color3.fromRGB(209, 158, 255),
}

type Card = {
	button: TextButton,
	edge: UIStroke,
	iconBox: Frame,
	icon: ImageLabel,
	shade: Frame,
	cooldown: TextLabel,
	silence: ImageLabel,
	name: TextLabel,
	tag: Frame,
}
type Plate = {
	box: Frame,
	picture: ImageLabel,
	element: ImageLabel,
	name: TextLabel,
	bar: HealthBar.HealthBar,
	chips: Frame,
}
type TargetBox = { button: TextButton, chain: Frame, tag: TextLabel }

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
		cards: { [string]: Card },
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
		thread: thread?,
	},
	Controls
))

-- Icon box, name and a line of small text or icons. Shared by every kit part.
local function makeCard(parent: Frame, slot: string, x: number): Card
	local b = Instance.new("TextButton")
	b.Name = slot
	b.Position = UDim2.fromOffset(x, CARD_Y)
	b.Size = UDim2.fromOffset(CARD.X, CARD.Y)
	b.BorderSizePixel = 0
	b.AutoButtonColor = false
	b.Text = ""
	b.Parent = parent
	local edge = Theme.edge(b, Theme.EDGE, 2)
	Theme.bevel(b)
	local ribbon = Theme.ribbon(b, if table.find(AUTOMATIC, slot) then 80 else 65, 16, ACCENTS[slot])
	Theme.label(ribbon, {
		Size = UDim2.fromScale(1, 1),
		Text = slot,
		TextSize = 13,
		TextColor3 = Theme.OUTLINE,
		TextStrokeTransparency = 1,
	})
	if table.find(AUTOMATIC, slot) then
		Theme.label(b, {
			Position = UDim2.fromOffset(92, 0),
			Size = UDim2.fromOffset(50, 16),
			Text = "AUTO",
			TextSize = 12,
			TextColor3 = ACCENTS[slot],
		})
	end
	local iconBox =
		Theme.frame(b, { Name = "IconBox", Position = UDim2.fromOffset(6, 22), Size = UDim2.fromOffset(46, 46) })
	Theme.edge(iconBox, ACCENTS[slot], 1)
	Theme.bevel(iconBox)
	local icon = Icons.image(iconBox, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(46, 46),
	})
	local shade = Theme.frame(iconBox, {
		Name = "Shade",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.OUTLINE,
		BackgroundTransparency = 0.35,
		Visible = false,
		ZIndex = 2,
	})
	local cooldown = Theme.label(shade, { Size = UDim2.fromScale(1, 1), Text = "", TextSize = 34 })
	local silence = Icons.glyph(shade, "SILENCE", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromScale(1, 1),
		Size = UDim2.fromOffset(30, 30),
		Visible = false,
	})
	return {
		button = b,
		edge = edge,
		iconBox = iconBox,
		icon = icon,
		shade = shade,
		cooldown = cooldown,
		silence = silence,
		name = Theme.fitLabel(b, 15, {
			Position = UDim2.fromOffset(58, 18),
			Size = UDim2.fromOffset(CARD.X - 62, 34),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Text = "",
		}),
		tag = Theme.frame(b, {
			Name = "Tag",
			Position = UDim2.fromOffset(58, 52),
			Size = UDim2.fromOffset(CARD.X - 62, 18),
			BackgroundTransparency = 1,
		}),
	}
end

-- A run of icons and short words, e.g. [knockdown] > [knockback].
local function drawTag(tag: Frame, parts: { { glyph: string?, text: string?, color: Color3? } })
	tag:ClearAllChildren()
	local x = 0
	for _, part in parts do
		if part.glyph then
			Icons.glyph(tag, part.glyph, { Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(18, 18) })
			x += 20
		end
		if part.text then
			Theme.fitLabel(tag, 13, {
				Position = UDim2.fromOffset(x, 0),
				Size = UDim2.new(1, -x, 1, 0),
				Text = part.text,
				TextColor3 = part.color or Theme.GOLD,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
		end
	end
end

function Controls.new(clock: Clock.Clock, stage: Stage.Stage, sfx: Sfx.Sfx): Controls
	local hud = stage.hud
	local targetLayer =
		Theme.frame(hud, { Name = "Targets", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5 })
	-- The dock runs to the screen edges; its contents stay together in the middle.
	local dock = Theme.frame(hud, {
		Name = "Dock",
		BackgroundColor3 = Theme.PANEL,
		Visible = false,
		ZIndex = 10,
	})
	Theme.frame(dock, { Name = "Rim", Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = Theme.PINK })

	Theme.bevel(dock)
	local content = Theme.frame(dock, {
		Name = "Content",
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.fromOffset(Theme.CANVAS.X, DOCK_HEIGHT),
		BackgroundTransparency = 1,
	})
	stage:whenFit(function()
		local bottom = stage.safe.Max.Y
		stage:spanBar(dock, bottom - DOCK_HEIGHT, bottom)
		content.Position = UDim2.fromOffset(Theme.CANVAS.X / 2 - dock.Position.X.Offset, 0)
	end)
	local plateBox = Theme.frame(content, {
		Name = "Plate",
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.fromOffset(PLATE.X, PLATE.Y - 8),
		BackgroundTransparency = 1,
	})
	local face =
		Theme.frame(plateBox, { Name = "Face", Position = UDim2.fromOffset(2, 4), Size = UDim2.fromOffset(60, 60) })
	Theme.edge(face, Theme.GOLD, 2)
	Theme.bevel(face)
	local badge = Theme.ribbon(plateBox, 54, 16, Theme.GOLD)
	badge.Position = UDim2.fromOffset(0, 70)
	Theme.label(badge, {
		Text = "TURN",
		Size = UDim2.fromScale(1, 1),
		TextSize = 13,
		TextColor3 = Theme.OUTLINE,
		TextStrokeTransparency = 1,
	})
	local plate: Plate = {
		box = face,
		picture = Icons.image(face, { Size = UDim2.fromScale(1, 1) }),
		element = Icons.image(
			face,
			{ Position = UDim2.fromOffset(-6, -6), Size = UDim2.fromOffset(24, 24), ZIndex = 2 }
		),
		name = Theme.fitLabel(plateBox, 16, {
			Position = UDim2.fromOffset(72, 0),
			Size = UDim2.fromOffset(PLATE.X - 76, 32),
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = "",
		}),
		bar = HealthBar.new(clock, plateBox, false, true, {
			Position = UDim2.fromOffset(72, 36),
			Size = UDim2.fromOffset(PLATE.X - 80, 16),
		}),
		chips = Theme.frame(plateBox, {
			Name = "Statuses",
			Position = UDim2.fromOffset(72, 57),
			Size = UDim2.fromOffset(PLATE.X - 80, 36),
			BackgroundTransparency = 1,
		}),
	}

	local info = Theme.fitLabel(content, 16, {
		Name = "Info",
		Position = UDim2.fromOffset(PLATE.X + 16, 4),
		Size = UDim2.fromOffset(960 - PLATE.X - 24, 19),
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
	})

	local self = setmetatable({
		clock = clock,
		stage = stage,
		sfx = sfx,
		dock = dock,
		plate = plate,
		info = info,
		cards = {},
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
		thread = nil :: thread?,
	}, Controls)

	for i, slot in { "ATTACK", "SKILL", "ULT", "CHASE", "PASSIVE" } do
		local card = makeCard(content, slot, PLATE.X + 16 + (i - 1) * (CARD.X + 6))
		self.cards[slot] = card
		local automatic = table.find(AUTOMATIC, slot) ~= nil
		if not automatic then
			-- Keyboard shortcut, on the corner of the icon.
			local key = Theme.frame(card.button, {
				Name = "Key",
				Position = UDim2.fromOffset(124, 1),
				Size = UDim2.fromOffset(18, 16),
				BackgroundColor3 = Theme.OUTLINE,
				ZIndex = 3,
			})
			Theme.label(key, { Size = UDim2.fromScale(1, 1), Text = tostring(i), TextSize = 12 })
		end
		card.button.Activated:Connect(function()
			sfx:play("tap")
			if automatic then
				self.inspect = if self.inspect == slot
						and UserInputService:GetLastInputType() == Enum.UserInputType.Touch
					then nil
					else slot
				self:refresh()
			else
				self:tapMove(slot)
			end
		end)
		-- Hovering explains a part without choosing it.
		card.button.MouseEnter:Connect(function()
			if UserInputService:GetLastInputType() == Enum.UserInputType.Touch then
				return
			end
			self.inspect = slot
			if automatic then
				card.edge.Color = ACCENTS[slot]
			end
			self:refreshInfo()
		end)
		card.button.MouseLeave:Connect(function()
			if UserInputService:GetLastInputType() == Enum.UserInputType.Touch then
				return
			end
			if self.inspect == slot then
				self.inspect = nil
				if automatic then
					card.edge.Color = Theme.EDGE
				end
				self:refreshInfo()
			end
		end)
	end

	UserInputService.InputBegan:Connect(function(input, processed)
		local slot = KEYS[input.KeyCode]
		if slot and not processed then
			self:tapMove(slot)
		end
	end)

	-- Every status icon explains itself: over the units and on the plate.
	StatusTips.new(clock, stage, function()
		local rows: { StatusTips.Row } = {}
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

	-- Target boxes follow their units, and the plate follows the shown unit's health.
	table.insert(clock.onStep, function()
		for id, box in self.boxes do
			local actor = self.actors[id]
			if actor then
				local at, zoom = stage:toScreen(actor.pos + Vector2.new(0, 4)), stage.view.zoom
				box.button.Position = UDim2.fromOffset(at.X, at.Y)
				box.button.Size = UDim2.fromOffset(TARGET.X * zoom, TARGET.Y * zoom)
			end
		end
		local shown = if self.shownId then self.actors[self.shownId] else nil
		if shown then
			plate.bar:set(shown.hp, shown.shield, shown.maxHp)
			if self.chipsVersion ~= shown.statusVersion then
				self.chipsVersion = shown.statusVersion
				StatusChips.draw(plate.chips, shown.statuses, 18, 5, false)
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
	self.shownId = nil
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
				Position = UDim2.new(0, 0, 1, 1),
				Size = UDim2.new(1, 0, 0, CHASER),
				BackgroundTransparency = 1,
			}),
			tag = Theme.fitLabel(b, 15, {
				AnchorPoint = Vector2.new(0.5, 0),
				Size = UDim2.fromOffset(94, 17),
				Text = "",
				BackgroundColor3 = Theme.OUTLINE,
				BorderSizePixel = 0,
				TextWrapped = false,
				RichText = true,
			}),
		}
		b.Activated:Connect(function()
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
	self.shownId, self.inspect = nil, nil
	self:refresh()
end

-- Fills the bar with a unit's whole kit. Cooldowns are as of the start of its turn.
function Controls.showUnit(self: Controls, unit: any)
	self.shownId = unit.id
	local plate = self.plate
	local backdrop = Icons.backdrop(unit.defId, unit.element)
	plate.box.BackgroundColor3 = backdrop
	Icons.setPortrait(plate.picture, unit.defId, unit.element, 1)
	Icons.setGlyph(plate.element, unit.element)
	plate.name.Text = unit.name
	local actor = self.actors[unit.id]
	if actor then
		plate.bar:set(actor.hp, actor.shield, actor.maxHp, true)
		self.chipsVersion = -1
	end

	for slot, card in self.cards do
		card.iconBox.BackgroundColor3 = backdrop
		Icons.setMove(card.icon, unit.defId, slot)
		if slot == "PASSIVE" then
			card.name.Text = if unit.passive then unit.passive.name else "-"
			drawTag(card.tag, { { glyph = "BLOOM", text = "TRAIT", color = ACCENTS.PASSIVE } })
			continue
		end
		local move = unit.kit[slot]
		card.name.Text = move.name
		local cooldown = if slot == "CHASE" then 0 else unit.cooldowns[slot]
		local silenced = unit.statuses.SILENCE ~= nil and (slot == "SKILL" or slot == "ULT")
		card.shade.Visible = cooldown > 0 or silenced
		card.cooldown.Text = if cooldown > 0 then tostring(cooldown) else ""
		card.silence.Visible = silenced and cooldown <= 0
		local result = MoveText.applies(move)
		if slot == "CHASE" then
			local parts: { any } = {}
			for _, trigger in move.triggers do
				table.insert(parts, { glyph = trigger })
			end
			if result then
				table.insert(parts, { glyph = "THEN" })
				table.insert(parts, { glyph = result })
			end
			drawTag(card.tag, parts)
		elseif result then
			local label = Theme.STATE_LABEL[result]
			drawTag(card.tag, { { glyph = result, text = label:sub(1, 1) .. label:sub(2):lower() } })
		else
			drawTag(card.tag, {
				{
					text = if silenced then "SILENCED" elseif cooldown > 0 then "COOLDOWN" else "READY",
					color = if silenced or cooldown > 0 then Theme.GLANCE else Theme.MINT,
				},
			})
		end
	end
end

-- Flashes the passive card when the shown unit's passive goes off.
function Controls.pulsePassive(self: Controls, unitId: string)
	if unitId ~= self.shownId then
		return
	end
	local card = self.cards.PASSIVE
	self.clock:animate(0.7, "outQuad", function(a)
		card.button.BackgroundColor3 = Theme.GOLD:Lerp(COLOR_AUTOMATIC, a)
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
		self.info.Text = `PASSIVE: {if unit.passive then unit.passive.text or unit.passive.name else "none"}`
	elseif slot == "CHASE" then
		local on = {}
		for _, trigger in unit.kit.CHASE.triggers do
			table.insert(on, Theme.STATE_LABEL[trigger])
		end
		self.info.Text = `CHASE, automatic on {table.concat(on, " or ")}: {MoveText.describe(unit.kit.CHASE)}`
	elseif slot then
		local action = self:action(slot)
		local prompt = if not action or slot ~= self.selected
			then ""
			elseif #action.targets == 0 then "   > TAP AGAIN TO USE"
			else "   > TAP A TARGET"
		self.info.Text = MoveText.describe(unit.kit[slot]) .. prompt
	else
		self.info.Text = if self.auto then "AUTO: tap an enemy to focus it" else ""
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
		if table.find(AUTOMATIC, slot) then
			card.button.BackgroundColor3 = COLOR_AUTOMATIC
			card.edge.Color = if self.inspect == slot then ACCENTS[slot] else Theme.EDGE
			continue
		end
		local legal = self:action(slot) ~= nil
		card.button.BackgroundColor3 = if selected then COLOR_SELECTED else Theme.PANEL_LIGHT
		card.edge.Color = if selected then Theme.GOLD else Theme.EDGE
		card.button.Position = UDim2.fromOffset(card.button.Position.X.Offset, if selected then CARD_Y - 2 else CARD_Y)
		card.name.TextTransparency = if waiting and not legal then 0.35 else 0
	end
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
		box.tag.BackgroundTransparency = if box.tag.Text == "" then 1 else 0.07
		box.tag.Position = UDim2.new(0.5, 0, 1, 2 + rows * (CHASER + 2))
	end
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
	local pitch = math.min(CHASER + 4, (TARGET.X + 2) / math.max(count, 1))
	for i, id in forecast.chasers do
		local chaser = self.state.units[id]
		local face = Theme.frame(box.chain, {
			Name = id,
			Position = UDim2.new(0.5, (i - 1 - count / 2) * pitch + (pitch - CHASER) / 2, 0, 0),
			Size = UDim2.fromOffset(CHASER, CHASER),
			BackgroundColor3 = Icons.backdrop(chaser.defId, chaser.element),
			ZIndex = i,
		})
		Theme.edge(face, Theme.CRIT, 1)
		Icons.setPortrait(
			Icons.image(face, { Size = UDim2.fromScale(1, 1) }),
			chaser.defId,
			chaser.element,
			if unit.side == "A" then 1 else -1
		)
	end

	local tags = {}
	if target.statuses.DODGE then
		table.insert(tags, `<font color="#{Theme.STATUS.DODGE.color:ToHex()}">DODGES</font>`)
	elseif forecast.damage > 0 then
		table.insert(
			tags,
			if forecast.lethal
				then `{forecast.damage} <font color="#{Theme.CRIT:ToHex()}">KO!</font>`
				else `{forecast.damage}`
		)
		local relation = Query.elementRelation(unit.element, target.element)
		if relation > 0 then
			table.insert(tags, `<font color="#{Theme.HEAL:ToHex()}">STRONG</font>`)
		elseif relation < 0 then
			table.insert(tags, `<font color="#{Theme.GLANCE:ToHex()}">WEAK</font>`)
		end
	end
	box.tag.Text = table.concat(tags, " ")
	return if count > 0 then 1 else 0
end

return Controls
