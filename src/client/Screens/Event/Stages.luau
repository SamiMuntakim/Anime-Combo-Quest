--!strict
-- An event's five stages: the road on the left, and who is waiting at the
-- chosen one standing in the festival itself.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../../UI")
local Router = require("../../App/Router")
local Screens = require("../../Screens")
local Store = require("../../App/Store")
local TaskRow = require("../Quests/TaskRow")
local Text = require("../../App/Text")

local Events = require(ReplicatedStorage.Shared.Meta.Domains.Events)
local Snapshot = require(ReplicatedStorage.Shared.Content.Snapshot)
local Teams = require(ReplicatedStorage.Shared.Meta.Domains.Teams)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

local EventStages = {}

local ROW = Vector2.new(316, 70)

-- The first stage still to beat, else the last one.
function EventStages.nextUp(view: Events.View): number
	for i, entry in view.stages do
		if not entry.cleared then
			return i
		end
	end
	return #view.stages
end

local function drawRoad(parent: Frame, view: Events.View, chosen: number, tone: string, onChoose: (number) -> ())
	for i, entry in view.stages do
		local stage = entry.stage
		local on = i == chosen
		local row = Kit.button(parent, {
			Name = "Stage" .. i,
			Position = UDim2.fromOffset(24, (i - 1) * (ROW.Y + 6)),
			Size = UDim2.fromOffset(ROW.X, ROW.Y),
			tone = if on then tone else "quiet",
			onPress = function()
				onChoose(i)
			end,
		})
		local badge = Kit.panel(row.face, {
			Name = "Badge",
			Position = UDim2.fromOffset(10, 8),
			Size = UDim2.fromOffset(46, 46),
			tone = if entry.cleared then "green" elseif stage.boss then "red" else "panel",
		})
		if entry.cleared or not entry.open then
			Kit.icon(badge, if entry.cleared then "CHECK" else "LOCK", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
			})
		else
			Kit.heading(badge, tostring(i), { Size = UDim2.fromScale(1, 1) })
		end
		Kit.body(row.face, stage.name, {
			Name = "StageName",
			Position = UDim2.fromOffset(66, 6),
			Size = UDim2.new(1, -76, 0, 26),
			TextSize = 20,
			TextYAlignment = Enum.TextYAlignment.Center,
			TextTransparency = if entry.open then 0 else 0.35,
			fit = true,
		})
		Kit.icon(row.face, "EVENT_TOKENS", { Position = UDim2.fromOffset(66, 34), Size = UDim2.fromOffset(24, 24) })
		Kit.heading(row.face, `+{stage.tokens}`, {
			Name = "Tokens",
			Position = UDim2.fromOffset(94, 34),
			Size = UDim2.fromOffset(50, 24),
			TextSize = Theme.SMALL,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		if stage.boss then
			Kit.heading(row.face, "BOSS", {
				Name = "Boss",
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -14, 0, 34),
				Size = UDim2.fromOffset(70, 24),
				TextSize = Theme.SMALL,
				TextColor3 = Theme.GOLD,
				TextXAlignment = Enum.TextXAlignment.Right,
			})
		end
	end
end

local LEFT, WIDTH = 356, 580

local function drawEnemies(parent: Frame, stage: Events.Stage, open: boolean)
	local count = #stage.enemies
	local pitch = if count >= 4 then 132 elseif count == 3 then 166 else 200
	local feet = 252
	for i, enemy in stage.enemies do
		local x = LEFT + WIDTH / 2 + (i - (count + 1) / 2) * pitch
		local scale = if enemy.boss then 1.5 else 1
		local y = feet - (if count > 2 and i % 2 == 0 then 14 else 0)
		Kit.figure(parent, {
			unitId = enemy.unitId,
			scale = scale,
			look = -1,
			aura = if enemy.boss then Theme.tone("red").light else nil,
			Position = UDim2.fromOffset(x, y),
			ZIndex = 2 + i % 2,
		})
		local plate = Kit.panel(parent, {
			Name = "Enemy" .. i,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromOffset(x, y + 10),
			Size = UDim2.fromOffset(if enemy.boss then 92 else 76, 26),
			tone = if enemy.boss then "red" else "panel",
			ZIndex = 5,
		})
		Kit.heading(plate, `{if enemy.boss then "BOSS " else ""}Lv{enemy.level}`, {
			Size = UDim2.new(1, -8, 1, 0),
			Position = UDim2.fromOffset(4, 0),
			TextSize = Theme.SMALL,
			TextTransparency = if open then 0 else 0.3,
			fit = true,
		})
	end
end

local function names(stage: Events.Stage): string
	local seen, out = {}, {}
	for _, enemy in stage.enemies do
		if not seen[enemy.unitId] then
			seen[enemy.unitId] = true
			table.insert(out, Units.byId[enemy.unitId].name)
		end
	end
	return table.concat(out, ", ")
end

local function drawPrize(parent: Frame, view: Events.View, index: number)
	local entry = view.stages[index]
	local stage = entry.stage
	local card = Kit.panel(parent, {
		Name = "Prize",
		Position = UDim2.fromOffset(LEFT, 296),
		Size = UDim2.fromOffset(WIDTH, 100),
		ZIndex = 6,
	})
	local function column(x: number, title: string, reward: any?, done: string?)
		Kit.heading(card, title, {
			Position = UDim2.fromOffset(x, 10),
			Size = UDim2.fromOffset(160, 18),
			TextSize = Theme.SMALL,
			TextColor3 = Theme.GOLD,
			TextXAlignment = Enum.TextXAlignment.Left,
			fit = true,
		})
		if reward then
			TaskRow.chips(card, reward, { Position = UDim2.fromOffset(x - 6, 38) })
		else
			Kit.icon(card, "CHECK", { Position = UDim2.fromOffset(x, 42) })
			Kit.body(card, done or "", {
				Position = UDim2.fromOffset(x + 38, 44),
				Size = UDim2.fromOffset(100, 28),
				TextColor3 = Theme.GOOD,
				TextYAlignment = Enum.TextYAlignment.Center,
			})
		end
	end
	column(18, "EVERY WIN", stage.reward)
	if entry.cleared then
		column(210, "FIRST WIN", nil, "Got it!")
	else
		column(210, "FIRST WIN", stage.firstClear)
	end
	Kit.hero(card, {
		Name = "Fight",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(212, 80),
		text = if entry.open then "FIGHT" else "LOCKED",
		textSize = Theme.HEADING,
		icon = if entry.open then "PLAY" else "LOCK",
		kind = "primary",
		enabled = entry.open and Screens.canOpen("Stages"),
		onPress = function()
			Router.open("Stages", { stageId = stage.id })
		end,
		onDenied = function()
			Kit.toast(Text.error("STAGE_LOCKED"), "info")
		end,
	})
end

-- Fills `parent`, 960 wide, for the chosen stage.
function EventStages.draw(parent: Frame, view: Events.View, chosen: number, tone: string, onChoose: (number) -> ())
	drawRoad(parent, view, chosen, tone, onChoose)
	local entry = view.stages[chosen]
	local stage = entry.stage
	drawEnemies(parent, stage, entry.open)
	drawPrize(parent, view, chosen)
	local label = Kit.panel(parent, {
		Name = "About",
		Position = UDim2.fromOffset(LEFT, 0),
		Size = UDim2.fromOffset(WIDTH, 52),
		ZIndex = 6,
	})
	Kit.body(label, names(stage), {
		Name = "Names",
		Position = UDim2.fromOffset(16, 0),
		Size = UDim2.fromOffset(300, 52),
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	local mine = Snapshot.teamPower(Store.profile, Teams.active(Store.profile, Store.session.passes).slots)
	local strong = mine >= stage.recommendedPower
	Kit.heading(label, `POWER {Text.number(stage.recommendedPower)}`, {
		Name = "Power",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 7),
		Size = UDim2.fromOffset(240, 18),
		TextSize = Theme.SMALL,
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	Kit.heading(label, `YOUR TEAM {Text.number(mine)}`, {
		Name = "TeamPower",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 27),
		Size = UDim2.fromOffset(240, 18),
		TextSize = Theme.SMALL,
		TextColor3 = if strong then Theme.GOOD else Theme.GOLD,
		TextXAlignment = Enum.TextXAlignment.Right,
	})
end

return EventStages
