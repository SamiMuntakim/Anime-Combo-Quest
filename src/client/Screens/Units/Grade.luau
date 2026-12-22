--!strict
-- A unit's grade, from getting it more than once: the row on the unit's card,
-- and the window that says what it gives and what comes next.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../../UI")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Economy = require(ReplicatedStorage.Shared.Data.Economy)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

local Grade = {}

function Grade.bonus(grade: number): string
	return "+" .. Text.percent(grade * Economy.GRADE_STATS)
end

-- Spare copies of this unit: what the grades had no room for.
function Grade.spares(unitId: string): number
	local count = 0
	for _, copy in Store.profile.copies do
		count += if copy.unitId == unitId then 1 else 0
	end
	return count
end

local function line(parent: Instance, y: number, title: string, text: string, color: Color3)
	Kit.heading(parent, title, {
		Position = UDim2.fromOffset(16, y),
		Size = UDim2.fromOffset(112, 28),
		TextSize = Theme.SMALL,
		TextColor3 = Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	Kit.body(parent, text, {
		Name = title,
		Position = UDim2.fromOffset(132, y),
		Size = UDim2.new(1, -148, 0, 28),
		TextSize = 20,
		TextColor3 = color,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
end

function Grade.open(unitId: string)
	local def, unit = Units.byId[unitId], Store.profile.roster[unitId]
	local top = unit.grade >= Economy.GRADE_MAX
	local gold = (Economy.DUPLICATE_GOLD :: any)[def.rarity]
	local window = Kit.window({
		title = `GRADE {unit.grade}`,
		tone = "teal",
		size = Vector2.new(560, 346),
	})
	local body = window.body
	Kit.pips(body, {
		grade = unit.grade,
		size = 44,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 2),
	})
	Kit.body(body, if top then `{def.name} can't go higher.` else `Get {def.name} again to raise the grade.`, {
		Position = UDim2.fromOffset(0, 54),
		Size = UDim2.new(1, 0, 0, 26),
		TextXAlignment = Enum.TextXAlignment.Center,
		fit = true,
	})
	local card = Kit.panel(body, {
		Name = "Facts",
		tone = "raised",
		Position = UDim2.fromOffset(0, 90),
		Size = UDim2.new(1, 0, 0, 116),
	})
	local stats = "HP, ATK and DEF"
	line(
		card,
		10,
		"NOW",
		if unit.grade == 0 then "No bonus yet" else `{Grade.bonus(unit.grade)} {stats}`,
		if unit.grade == 0 then Theme.MUTED else Theme.TEXT
	)
	line(
		card,
		44,
		"NEXT",
		if top then "This is the top grade!" else `{Grade.bonus(unit.grade + 1)} {stats}`,
		if top then Theme.GOLD else Theme.GOOD
	)
	if gold then
		line(card, 78, "AFTER 5", `{Text.number(gold)} Gold each time`, Theme.TEXT)
	else
		line(card, 78, "SPARES", tostring(Grade.spares(unitId)), Theme.TEXT)
	end
	Kit.body(
		body,
		if gold
			then `Grade {Economy.GRADE_MAX} is the top. After that, every new one turns into Gold.`
			else `Grade {Economy.GRADE_MAX} is the top. After that, every new one is kept as a spare copy.`,
		{
			Position = UDim2.fromOffset(4, 216),
			Size = UDim2.new(1, -8, 0, 44),
			TextSize = Theme.NOTE,
			TextColor3 = Theme.MUTED,
			TextXAlignment = Enum.TextXAlignment.Center,
		}
	)
end

-- The row on the card. Tap it to read more.
function Grade.row(parent: Instance, unitId: string, props: { [string]: any })
	local grade = Store.profile.roster[unitId].grade
	local button = Kit.button(parent, {
		Name = "Grade",
		kind = "quiet",
		AnchorPoint = props.AnchorPoint,
		Position = props.Position,
		Size = props.Size,
		ZIndex = props.ZIndex,
		onPress = function()
			Grade.open(unitId)
		end,
	})
	Kit.pips(button.face, {
		grade = grade,
		size = 22,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 8, 0.5, 0),
	})
	Kit.heading(button.face, Grade.bonus(grade), {
		Name = "Bonus",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.new(1, -152, 0, 22),
		TextSize = Theme.SMALL,
		TextColor3 = if grade > 0 then Theme.TEXT else Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Right,
	})
end

return Grade
