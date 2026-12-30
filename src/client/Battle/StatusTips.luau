--!strict
-- The card that explains a status icon, or a keyword in the line about a move: hover it
-- with a mouse, or tap it on a touch screen. A status' numbers come from the battle events and the combat config, so
-- they always match what the status really does.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Actor = require("./Actor")
local Clock = require("./Clock")
local Icons = require("./Icons")
local Keywords = require("./Keywords")
local PixelText = require("./PixelText")
local Stage = require("./Stage")
local StatusChips = require("./StatusChips")
local Theme = require("./Theme")

local Config = require(ReplicatedStorage.Shared.BattleSim.Config)
local Query = require(ReplicatedStorage.Shared.BattleSim.Query)

local WIDTH = 256
local TEXT = 15 -- TextSize
local Mobs = require(ReplicatedStorage.Shared.Data.Mobs)

local GAP = 6 -- between the icon and the card
-- How far outside an icon still counts: fingers need more room than a mouse.
local MOUSE_SLACK, TOUCH_SLACK = 2, 10
local TOUCH_SECONDS = 5

-- A row of status icons and the unit they belong to, or of keywords, which are nobody's.
-- Each is a frame named after its status or keyword.
export type Row = { chips: Frame, actor: Actor.Actor? }
type Target = { row: Row, status: string, chip: Frame }

local StatusTips = {}
StatusTips.__index = StatusTips

export type StatusTips = typeof(setmetatable(
	{} :: {
		clock: Clock.Clock,
		stage: Stage.Stage,
		getRows: () -> { Row },
		card: Frame,
		plaque: Theme.Plaque,
		icon: ImageLabel,
		iconBox: Frame, -- the coloured inside of the icon tile
		title: TextLabel,
		turns: TextLabel,
		body: TextLabel,
		source: TextLabel,
		pointer: Vector2?, -- the mouse, in the same space as AbsolutePosition
		tapped: Target?,
		tappedUntil: number,
		lit: Frame?, -- chip of the icon being explained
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
	REGEN = function(status, actor)
		local share = if status.value > 0 then status.value else Config.REGEN_MAX_HP_PCT
		return `Heals {math.floor(actor.maxHp * share)} HP at the start of each turn.`
	end,
	STUN = function()
		return "Skips its next turn. Can't chase or counterattack until then."
	end,
	CHARM = function()
		return "Skips its next turn. Can still chase."
	end,
	FREEZE = function(status)
		return `Loses its next turn, not one it has already started. The next hit shatters the ice for {percent(
			Query.modifier("FREEZE", status.value) or 0
		)} more damage.`
	end,
	SLEEP = function()
		return "Can't act, chase or strike back. Any hit wakes it up, so let it sleep!"
	end,
	MARK = function(status)
		return `The next chase on it deals {percent(Query.modifier("MARK", status.value) or 0)} more damage.`
	end,
	PREY = function(status)
		return `Hits from whoever hunts it do {percent(status.value * status.stacks)} more damage. They start over on another enemy, unless this one falls.`
	end,
	TRICK = function(_, actor)
		local mob = Mobs.byId[actor.info.defId]
		return (mob and mob.passive and mob.passive.text) or ""
	end,
	PROVOKE = function(status)
		return `Has to target {status.sourceName or "whoever taunted it"}.`
	end,
	SILENCE = function()
		return "Can't use its Skill or Ult. Attacks and chases still work."
	end,
	ATTACK_UP = function(status)
		return `Attack is {percent(Query.modifier("ATTACK_UP", status.value) or 0)} higher.`
	end,
	ATTACK_DOWN = function(status)
		return `Attack is {percent(Query.modifier("ATTACK_DOWN", status.value) or 0)} lower.`
	end,
	DEFENSE_UP = function(status)
		return `Defense is {percent(Query.modifier("DEFENSE_UP", status.value) or 0)} higher.`
	end,
	DEFENSE_DOWN = function(status)
		return `Defense is {percent(Query.modifier("DEFENSE_DOWN", status.value) or 0)} lower.`
	end,
	SPEED_UP = function(status)
		return `Its turn bar fills {percent(Query.modifier("SPEED_UP", status.value) or 0)} faster.`
	end,
	SPEED_DOWN = function(status)
		return `Its turn bar fills {percent(Query.modifier("SPEED_DOWN", status.value) or 0)} slower.`
	end,
	SHIELD = function(_, actor)
		return `Blocks the next {actor.shield} damage before HP is lost.`
	end,
	DODGE = function()
		return "Completely avoids the next enemy move, then is used up."
	end,
	BRACE = function()
		return `Takes {percent(Config.BRACE_MOD)} less damage from moves.`
	end,
	LIFELINE = function(status)
		return `The next enemy hit that would knock it out hits a rock instead. Lasts while {status.sourceName or "whoever tied it"} stands.`
	end,
	TIDE = function(status)
		return `Every chase of the team uses 1 stitch to heal its weakest member. Stitches left: {status.stacks}.`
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
	local plaque = Theme.plaque(stage.hud, {
		Name = "StatusTip",
		Visible = false,
		ZIndex = 45, -- over the move bar, under the result screen
	}, Theme.panelSkin(Theme.EDGE))
	local card = plaque.root
	local iconBox = Theme.tile(card, {
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.fromOffset(40, 40),
	}, Theme.EDGE, Theme.PANEL)
	local self = setmetatable({
		clock = clock,
		stage = stage,
		getRows = getRows,
		card = card,
		plaque = plaque,
		iconBox = iconBox,
		icon = Icons.image(iconBox, { Size = Icons.GLYPH }),
		title = Theme.label(card, {
			Position = UDim2.fromOffset(56, 10),
			Size = UDim2.fromOffset(WIDTH - 64, 14),
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = "",
		}),
		turns = Theme.label(card, {
			Position = UDim2.fromOffset(56, 30),
			Size = UDim2.fromOffset(WIDTH - 64, 14),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Theme.GLANCE,
			Text = "",
		}),
		body = Theme.label(card, {
			Position = UDim2.fromOffset(10, 56),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextWrapped = true,
			RichText = true,
			Text = "",
		}),
		source = Theme.label(card, {
			Position = UDim2.fromOffset(10, 0),
			Size = UDim2.fromOffset(WIDTH - 20, 14),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Theme.GLANCE,
			Text = "",
		}),
		pointer = nil :: Vector2?,
		tapped = nil :: Target?,
		tappedUntil = 0,
		lit = nil :: Frame?,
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
					best, bestDistance = { row = row, status = chip.Name, chip = chip }, distance
				end
			end
		end
	end
	return best
end

-- Whether a tap at this screen point is about an icon or a keyword, or puts one away.
function StatusTips.touches(self: StatusTips, point: Vector2): boolean
	return self:find(point, TOUCH_SLACK) ~= nil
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
	if chip == self.lit then
		return
	end
	if self.lit then
		self.lit.BackgroundColor3 = self.litColor
	end
	self.lit = chip
	if chip then
		self.litColor = chip.BackgroundColor3
		chip.BackgroundColor3 = Color3.new(1, 1, 1)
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
	if target and not target.row.actor then
		self:light(nil)
		if target.chip.Parent then
			self:showWord(target)
		else -- the line says something else now
			self.tapped = nil
			self.card.Visible = false
		end
		return
	end
	local actor = if target then target.row.actor else nil
	local chip = if target then target.row.chips:FindFirstChild(target.status) :: Frame? else nil
	local status = if target and actor then actor.statuses[target.status] else nil
	-- The status may have just ended.
	if not target or not actor or not chip or not status then
		self.card.Visible = false
		self:light(nil)
		return
	end
	self:light(chip)
	self:show(target, actor, status, chip)
end

-- What a keyword means, for anybody.
function StatusTips.showWord(self: StatusTips, target: Target)
	local info = Keywords.info(target.status)
	local status = Theme.STATUS[target.status]
	Theme.paint(self.plaque, Theme.panelSkin(info.color))
	self.iconBox.BackgroundColor3 = if not status then Theme.PANEL elseif status.buff then Theme.BUFF else Theme.DEBUFF
	Icons.setGlyph(self.icon, info.icon)
	self.title.Text = info.title
	self.title.TextColor3 = info.color
	self.turns.Text = if not status then "" elseif status.buff then "Buff" else "Debuff"
	self:place(target, target.chip, info.text, "")
end

function StatusTips.show(self: StatusTips, target: Target, actor: Actor.Actor, status: StatusChips.Status, chip: Frame)
	local info = Theme.STATUS[target.status]
	local text = DESCRIBE[target.status](status, actor)
	Theme.paint(self.plaque, Theme.panelSkin(info.color))
	self.iconBox.BackgroundColor3 = if info.buff then Theme.BUFF else Theme.DEBUFF
	Icons.setGlyph(self.icon, target.status)
	local mob = if target.status == "TRICK" then Mobs.byId[actor.info.defId] else nil
	self.title.Text = if mob and mob.passive
		then mob.passive.name
		elseif status.stacks > 1 then `{info.label} x{status.stacks}`
		else info.label
	self.title.TextColor3 = info.color

	local kind = if mob then "Its trick" elseif info.buff then "Buff" else "Debuff"
	local unit = if target.status == "LIFELINE" then "round" else "turn"
	self.turns.Text = if target.status == "STUN"
			or target.status == "CHARM"
			or target.status == "FREEZE"
			or status.turns <= 0
		then kind
		else `{kind}, {status.turns} {unit}{if status.turns == 1 then "" else "s"} left`

	local from = if status.sourceName then `From {status.sourceName}` else ""
	if status.allyName then
		from = `Protecting {status.allyName}`
	end
	self:place(target, chip, text, from)
end

-- Fills in the text and puts the card next to what it is about.
function StatusTips.place(self: StatusTips, target: Target, chip: Frame, text: string, from: string)
	self.source.Text = from
	self.body.Text = Keywords.rich(text, Keywords.find(text), function(word, id)
		return Keywords.colored(word, Keywords.info(id).color)
	end)
	local bodyHeight = PixelText.height(#PixelText.wrap(text, TEXT, WIDTH - 20), TEXT)
	local height = 56 + bodyHeight + 12
	self.body.Size = UDim2.fromOffset(WIDTH - 20, bodyHeight)
	if from ~= "" then
		self.source.Position = UDim2.fromOffset(10, height)
		height += 26
	end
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
	self.card.Position = UDim2.fromOffset(math.floor(x / 2) * 2, math.floor(y / 2) * 2)
	self.card.Visible = true
end

return StatusTips
