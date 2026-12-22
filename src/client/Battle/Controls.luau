--!strict
-- Manual play: pick a move, then tap a target. Shows what each choice would do
-- (element match-up and the chain it would start) before committing.
-- In Auto, tapping an enemy sets or clears the focus target instead.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Actor = require("./Actor")
local Clock = require("./Clock")
local Theme = require("./Theme")

local BattleSim = require(ReplicatedStorage.Shared.BattleSim)
local Query = require(ReplicatedStorage.Shared.BattleSim.Query)

local SLOTS = { "ATTACK", "SKILL", "ULT" }
local KEYS = { [Enum.KeyCode.One] = "ATTACK", [Enum.KeyCode.Two] = "SKILL", [Enum.KeyCode.Three] = "ULT" }

local COLOR_IDLE = Color3.fromRGB(44, 40, 66)
local COLOR_SELECTED = Color3.fromRGB(196, 92, 40)
local COLOR_DISABLED = Color3.fromRGB(30, 28, 40)

type MoveButton = { button: TextButton, name: TextLabel, note: TextLabel }
type TargetBox = { button: TextButton, stroke: UIStroke, tag: TextLabel }

local Controls = {}
Controls.__index = Controls

export type Controls = typeof(setmetatable(
	{} :: {
		dock: Frame,
		info: TextLabel,
		buttons: { [string]: MoveButton },
		targetLayer: Frame,
		boxes: { [string]: TargetBox },
		actors: { [string]: Actor.Actor },
		auto: boolean,
		focusId: string?,
		state: any,
		awaiting: any,
		selected: string?,
		thread: thread?,
	},
	Controls
))

local EFFECT_TEXT: { [string]: string } = {
	HEAL = "heal",
	SHIELD = "shield",
	CLEANSE = "cleanse 1 debuff",
	TAUNT = "taunt",
	GUARD = "guard",
	ULT_CHARGE = "charges the Ult",
}

local STATUS_TEXT: { [string]: string } = {
	DEFENSE_DOWN = "Defense Down",
	ATTACK_DOWN = "Attack Down",
	DEFENSE_UP = "Defense Up",
	ATTACK_UP = "Attack Up",
	COUNTERATTACK = "Counterattack",
	DODGE = "dodge the next enemy move",
}

-- "5 hits, launches into KNOCKDOWN" style summary built from the move's data.
local function describe(move: any): string
	local parts = {}
	if move.hits > 0 then
		table.insert(
			parts,
			`{move.hits} hit{if move.hits == 1 then "" else "s"}{if move.target == "AOE_ENEMY"
				then " on ALL enemies"
				else ""}`
		)
	end
	for _, e in move.effects do
		if e.op == "STATUS" then
			local name = STATUS_TEXT[e.status] or (string.sub(e.status, 1, 1) .. string.lower(string.sub(e.status, 2)))
			local chance = if e.chance and e.chance < 1 then `{math.floor(e.chance * 100)}% ` else ""
			table.insert(parts, chance .. name .. (if e.scope == "ALLIES" then " to your team" else ""))
		elseif e.op == "DAMAGE" and e.ignoreDef then
			table.insert(parts, "ignores Defense")
		elseif e.op == "COMBO" then
			table.insert(parts, `starts {Theme.STATE_LABEL[e.state]}`)
		elseif EFFECT_TEXT[e.op] then
			table.insert(parts, EFFECT_TEXT[e.op])
		end
	end
	return table.concat(parts, ", ")
end

function Controls.new(clock: Clock.Clock, hud: Frame): Controls
	local targetLayer =
		Theme.frame(hud, { Name = "Targets", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5 })
	local dock = Theme.frame(hud, {
		Name = "Dock",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromOffset(480, 536),
		Size = UDim2.fromOffset(620, 80),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 10,
	})
	local info = Theme.label(dock, { Size = UDim2.new(1, 0, 0, 18), Text = "", TextSize = 14 })

	local self = setmetatable({
		dock = dock,
		info = info,
		buttons = {},
		targetLayer = targetLayer,
		boxes = {},
		actors = {},
		auto = false,
		focusId = nil :: string?,
		state = nil :: any,
		awaiting = nil :: any,
		selected = nil :: string?,
		thread = nil :: thread?,
	}, Controls)

	for i, slot in SLOTS do
		local b = Instance.new("TextButton")
		b.Name = slot
		b.Position = UDim2.fromOffset((i - 1) * 210, 22)
		b.Size = UDim2.fromOffset(200, 56)
		b.BorderSizePixel = 0
		b.Text = ""
		b.BackgroundColor3 = COLOR_IDLE
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 2
		stroke.Color = Color3.fromRGB(255, 240, 180)
		stroke.Parent = b
		b.Parent = dock
		self.buttons[slot] = {
			button = b,
			name = Theme.label(b, { Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 20), TextSize = 16 }),
			note = Theme.label(b, {
				Position = UDim2.fromOffset(0, 32),
				Size = UDim2.new(1, 0, 0, 14),
				TextSize = 12,
				TextColor3 = Color3.fromRGB(255, 220, 140),
			}),
		}
		b.Activated:Connect(function()
			self:tapMove(slot)
		end)
	end

	UserInputService.InputBegan:Connect(function(input, processed)
		local slot = KEYS[input.KeyCode]
		if slot and not processed then
			self:tapMove(slot)
		end
	end)

	-- Target boxes follow their units.
	table.insert(clock.onStep, function()
		for id, box in self.boxes do
			local actor = self.actors[id]
			if actor then
				box.button.Position = UDim2.fromOffset(actor.pos.X, actor.pos.Y + 4)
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
	for id in actors do
		local b = Instance.new("TextButton")
		b.Name = id
		b.AnchorPoint = Vector2.new(0.5, 1)
		b.Size = UDim2.fromOffset(80, 124)
		b.BackgroundTransparency = 1
		b.Text = ""
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Thickness = 3
		stroke.Enabled = false
		stroke.Parent = b
		b.Parent = self.targetLayer
		self.boxes[id] = {
			button = b,
			stroke = stroke,
			-- Under the feet, so it never covers names and HP bars.
			tag = Theme.label(b, {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 1, 6),
				Size = UDim2.fromOffset(160, 14),
				Text = "",
				TextSize = 13,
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
	self.selected = slot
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
	self:refresh()
end

-- Redraws the dock and target boxes from the current selection.
function Controls.refresh(self: Controls)
	local awaiting = self.awaiting
	local waiting = awaiting ~= nil and self.thread ~= nil
	self.dock.Visible = waiting

	local action = if waiting then self:action(self.selected) else nil
	local unit = if waiting then self.state.units[awaiting.unitId] else nil

	if unit then
		for _, slot in SLOTS do
			local view = self.buttons[slot]
			local move = unit.kit[slot]
			local legal = self:action(slot) ~= nil
			view.name.Text = move.name
			view.name.TextTransparency = if legal then 0 else 0.5
			view.button.BackgroundColor3 = if slot == self.selected
				then COLOR_SELECTED
				elseif legal then COLOR_IDLE
				else COLOR_DISABLED
			if legal then
				local starts = nil
				for _, e in move.effects do
					starts = if e.op == "COMBO" then e.state else starts
				end
				view.note.Text = if starts then Theme.STATE_LABEL[starts] else slot
			else
				local cooldown = unit.cooldowns[slot]
				view.note.Text = if cooldown > 0 then `READY IN {cooldown}` else "SILENCED"
			end
		end
	end
	if action then
		local move = unit.kit[self.selected :: string]
		local prompt = if #action.targets == 0 then "TAP AGAIN TO USE" else "TAP A TARGET"
		self.info.Text = `{describe(move)}  -  {prompt}`
	end

	for id, box in self.boxes do
		local actor = self.actors[id]
		local isTarget = action ~= nil and table.find(action.targets, id) ~= nil
		local isFocus = self.auto and self.focusId == id and actor.alive
		box.stroke.Enabled = isTarget or isFocus
		box.button.Visible = actor.alive
		local tags = if isFocus then { "FOCUS" } else {}
		box.stroke.Color = Color3.fromRGB(255, 240, 180)
		if isTarget and unit then
			local target = self.state.units[id]
			local preview = BattleSim.previewChain(self.state, unit.id, self.selected :: any, id)
			if #preview.chasers > 0 then
				table.insert(tags, `<font color="#{Theme.CRIT:ToHex()}">CHAIN x{#preview.chasers}</font>`)
				box.stroke.Color = Theme.CRIT
			end
			local relation = Query.elementRelation(unit.element, target.element)
			if relation > 0 then
				table.insert(tags, `<font color="#{Theme.HEAL:ToHex()}">STRONG</font>`)
			elseif relation < 0 then
				table.insert(tags, `<font color="#{Theme.GLANCE:ToHex()}">WEAK</font>`)
			end
		end
		box.tag.Text = table.concat(tags, "  ")
	end
end

return Controls
