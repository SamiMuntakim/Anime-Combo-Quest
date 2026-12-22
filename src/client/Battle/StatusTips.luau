--!strict
-- The card that explains a status icon: hover it with a mouse, or tap it on a
-- touch screen. Numbers come from the battle events and the combat config, so
-- they always match what the status really does.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Actor = require("./Actor")
local Clock = require("./Clock")
local Icons = require("./Icons")
local Stage = require("./Stage")
local StatusChips = require("./StatusChips")
local Theme = require("./Theme")

local Config = require(ReplicatedStorage.Shared.BattleSim.Config)

local WIDTH = 256
local LINE = 17 -- height of a line of text
local LETTERS_PER_LINE = 36
local GAP = 6 -- between the icon and the card
-- How far outside an icon still counts: fingers need more room than a mouse.
local MOUSE_SLACK, TOUCH_SLACK = 2, 10
local TOUCH_SECONDS = 5

-- A row of status icons and the unit they belong to.
export type Row = { chips: Frame, actor: Actor.Actor }
type Target = { row: Row, status: string }

local StatusTips = {}
StatusTips.__index = StatusTips

export type StatusTips = typeof(setmetatable(
	{} :: {
		clock: Clock.Clock,
		stage: Stage.Stage,
		getRows: () -> { Row },
		card: Frame,
		edge: UIStroke,
		icon: ImageLabel,
		iconBox: Frame,
		title: TextLabel,
		turns: TextLabel,
		body: TextLabel,
		source: TextLabel,
		pointer: Vector2?, -- the mouse, in the same space as AbsolutePosition
		tapped: Target?,
		tappedUntil: number,
		lit: UIStroke?, -- outline of the icon being explained
		litColor: Color3,
	},
	StatusTips
))

local function percent(share: number): string
	return `{math.floor(share * 100 + 0.5)}%`
end

local DESCRIBE: { [string]: (status: StatusChips.Status, actor: Actor.Actor) -> string } = {
	BURN = function(status)
		return `Takes {math.max(1, math.floor(status.value))} damage at the start of each turn.`
	end,
	POISON = function(status, actor)
		local damage = math.max(1, math.floor(actor.maxHp * Config.POISON_MAX_HP_PCT * status.stacks))
		return `Takes {damage} damage at the start of each turn. Stacks make it stronger.`
	end,
	REGEN = function(_, actor)
		return `Heals {math.floor(actor.maxHp * Config.REGEN_MAX_HP_PCT)} HP at the start of each turn.`
	end,
	STUN = function()
		return "Skips its next turn. Can't chase or counterattack until then."
	end,
	SILENCE = function()
		return "Can't use its Skill or Ult. Attacks and chases still work."
	end,
	ATTACK_UP = function()
		return `Attack is {percent(Config.ATTACK_MOD)} higher.`
	end,
	ATTACK_DOWN = function()
		return `Attack is {percent(Config.ATTACK_MOD)} lower.`
	end,
	DEFENSE_UP = function()
		return `Defense is {percent(Config.DEFENSE_MOD)} higher.`
	end,
	DEFENSE_DOWN = function()
		return `Defense is {percent(Config.DEFENSE_MOD)} lower.`
	end,
	SHIELD = function(_, actor)
		return `Blocks the next {actor.shield} damage before HP is lost.`
	end,
	DODGE = function()
		return "Completely avoids the next enemy move, then is used up."
	end,
	COUNTERATTACK = function()
		return `When attacked, strikes back with its Attack at {percent(Config.COUNTER_MULT)} damage.`
	end,
	TAUNT = function()
		return "Enemies have to target this fighter with single-target moves."
	end,
	GUARD = function()
		return `Takes {percent(Config.GUARD_SHARE)} of the damage aimed at the ally it protects.`
	end,
}

function StatusTips.new(clock: Clock.Clock, stage: Stage.Stage, getRows: () -> { Row }): StatusTips
	local card = Theme.frame(stage.hud, {
		Name = "StatusTip",
		BackgroundColor3 = Theme.PANEL,
		Visible = false,
		ZIndex = 45, -- over the move bar, under the result screen
	})
	Theme.bevel(card)
	local iconBox = Theme.frame(card, { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(26, 26) })
	local self = setmetatable({
		clock = clock,
		stage = stage,
		getRows = getRows,
		card = card,
		edge = Theme.edge(card, Theme.EDGE, 2),
		iconBox = iconBox,
		icon = Icons.image(iconBox, { Size = UDim2.fromScale(1, 1) }),
		title = Theme.fitLabel(card, 16, {
			Position = UDim2.fromOffset(42, 5),
			Size = UDim2.fromOffset(WIDTH - 50, 17),
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = "",
		}),
		turns = Theme.fitLabel(card, 12, {
			Position = UDim2.fromOffset(42, 22),
			Size = UDim2.fromOffset(WIDTH - 50, 13),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Theme.GLANCE,
			Text = "",
		}),
		body = Theme.fitLabel(card, 14, {
			Position = UDim2.fromOffset(9, 41),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Text = "",
		}),
		source = Theme.fitLabel(card, 12, {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 9, 1, -6),
			Size = UDim2.fromOffset(WIDTH - 18, 13),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Theme.GLANCE,
			Text = "",
		}),
		pointer = nil :: Vector2?,
		tapped = nil :: Target?,
		tappedUntil = 0,
		lit = nil :: UIStroke?,
		litColor = Theme.EDGE,
	}, StatusTips)

	UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			self.pointer = Vector2.new(input.Position.X, input.Position.Y)
		end
	end)
	UserInputService.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			self.pointer = nil
			self:tap(Vector2.new(input.Position.X, input.Position.Y))
		end
	end)
	-- Checked every frame rather than with MouseEnter: icons move with their
	-- unit and are redrawn whenever a status changes.
	table.insert(clock.onStep, function()
		self:update()
	end)
	return self
end

-- The icon at a screen point, or the closest one within `slack` canvas pixels.
function StatusTips.find(self: StatusTips, point: Vector2, slack: number): Target?
	local best: Target? = nil
	local bestDistance = slack * self.stage.scale.Scale
	for _, row in self.getRows() do
		for _, chip in row.chips:GetChildren() do
			if chip:IsA("Frame") then
				local low, size = chip.AbsolutePosition, chip.AbsoluteSize
				local nearest =
					Vector2.new(math.clamp(point.X, low.X, low.X + size.X), math.clamp(point.Y, low.Y, low.Y + size.Y))
				local distance = (point - nearest).Magnitude
				if distance <= bestDistance then
					best, bestDistance = { row = row, status = chip.Name }, distance
				end
			end
		end
	end
	return best
end

-- Tapping the same icon again, or anywhere else, closes the card.
function StatusTips.tap(self: StatusTips, point: Vector2)
	local target = self:find(point, TOUCH_SLACK)
	local old = self.tapped
	if target and old and old.row.chips == target.row.chips and old.status == target.status then
		target = nil
	end
	self.tapped = target
	self.tappedUntil = self.clock.real + TOUCH_SECONDS
end

function StatusTips.light(self: StatusTips, chip: Frame?)
	local stroke = if chip then chip:FindFirstChildOfClass("UIStroke") else nil
	if stroke == self.lit then
		return
	end
	if self.lit then
		self.lit.Color = self.litColor
		self.lit.Thickness = 1
	end
	self.lit = stroke
	if stroke then
		self.litColor = stroke.Color
		stroke.Color = Color3.new(1, 1, 1)
		stroke.Thickness = 2
	end
end

function StatusTips.update(self: StatusTips)
	if self.tapped and self.clock.real > self.tappedUntil then
		self.tapped = nil
	end
	local target = self.tapped
	if not target and self.pointer then
		target = self:find(self.pointer, MOUSE_SLACK)
	end
	local chip = if target then target.row.chips:FindFirstChild(target.status) :: Frame? else nil
	local status = if target then target.row.actor.statuses[target.status] else nil
	-- The status may have just ended.
	if not target or not chip or not status then
		self.card.Visible = false
		self:light(nil)
		return
	end
	self:light(chip)
	self:show(target, status, chip)
end

function StatusTips.show(self: StatusTips, target: Target, status: StatusChips.Status, chip: Frame)
	local actor = target.row.actor
	local info = Theme.STATUS[target.status]
	local text = DESCRIBE[target.status](status, actor)
	self.edge.Color = info.color
	self.iconBox.BackgroundColor3 = if info.buff then Theme.BUFF else Theme.DEBUFF
	Icons.setGlyph(self.icon, target.status)
	self.title.Text = if status.stacks > 1 then `{info.label} x{status.stacks}` else info.label
	self.title.TextColor3 = info.color
	self.body.Text = text

	local kind = if info.buff then "Buff" else "Debuff"
	self.turns.Text = if target.status == "STUN" or status.turns <= 0
		then kind
		else `{kind}, {status.turns} {if status.turns == 1 then "turn" else "turns"} left`

	local from = if status.sourceName then `From {status.sourceName}` else ""
	if status.allyName then
		from = `Protecting {status.allyName}`
	end
	self.source.Text = from

	local bodyHeight = math.ceil(#text / LETTERS_PER_LINE) * LINE
	local height = 41 + bodyHeight + (if from ~= "" then 25 else 9)
	self.body.Size = UDim2.fromOffset(WIDTH - 18, bodyHeight)
	self.card.Size = UDim2.fromOffset(WIDTH, height)

	-- Above all of the unit's icons, so none are covered, or below this one if
	-- there is no room. Always fully on screen.
	local scale = self.stage.scale.Scale
	local corner = (chip.AbsolutePosition - self.stage.canvas.AbsolutePosition) / scale
	local size = chip.AbsoluteSize / scale
	local x = math.clamp(corner.X + size.X / 2 - WIDTH / 2, 6, Theme.CANVAS.X - WIDTH - 6)
	local top = corner.Y
	for _, other in target.row.chips:GetChildren() do
		if other:IsA("Frame") then
			top = math.min(top, (other.AbsolutePosition.Y - self.stage.canvas.AbsolutePosition.Y) / scale)
		end
	end
	local y = top - GAP - height
	if y < 6 then
		y = corner.Y + size.Y + GAP
	end
	self.card.Position = UDim2.fromOffset(math.floor(x), math.floor(y))
	self.card.Visible = true
end

return StatusTips
