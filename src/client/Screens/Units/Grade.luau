--!strict
-- A unit's + (its `grade` in the save), from using extra copies of it: the row on the
-- unit's card, and the window that says what it gives and spends the next copy.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Kit = require("../../UI")
local Screens = require("../../Screens")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Economy = require(ReplicatedStorage.Shared.Data.Economy)
local Units = require(ReplicatedStorage.Shared.Data.Units)
local Upgrades = require(ReplicatedStorage.Shared.Meta.Upgrades)

local Theme = Kit.Theme

local Grade = {}

function Grade.bonus(grade: number): string
	return "+" .. Text.percent(grade * Economy.GRADE_STATS)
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

-- `cheer` celebrates on the screen behind, once the window is closed.
function Grade.open(unitId: string, cheer: ((string?) -> ())?)
	local def = Units.byId[unitId]
	local gold = (Economy.DUPLICATE_GOLD :: any)[def.rarity]
	local used = false
	local window = Kit.window({
		title = "EXTRA COPIES",
		tone = "teal",
		size = Vector2.new(560, 424),
		onClose = function()
			if used and cheer then
				cheer("levelup")
			end
		end,
	})
	local body = window.body
	local function draw(fresh: boolean)
		body:ClearAllChildren()
		local unit = Store.profile.roster[unitId]
		local copies = Upgrades.copies(Store.profile, unitId)
		local top = unit.grade >= Economy.GRADE_MAX
		Kit.pips(body, {
			grade = unit.grade,
			fresh = fresh,
			size = 44,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 2),
		})
		Kit.body(body, `{def.name} is +{unit.grade}{if top then ", the highest!" else ""}`, {
			Name = "Plus",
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
			if top then `+{Economy.GRADE_MAX} is the highest` else `{Grade.bonus(unit.grade + 1)} {stats}`,
			if top then Theme.GOLD else Theme.GOOD
		)
		line(card, 78, "COPIES", if copies > 0 then `{copies} in your bag` else "None in your bag", Theme.TEXT)
		Kit.body(
			body,
			if gold
				then `Summon {def.name} again to get copies. Ones you can't use turn into {gold} Gold.`
				elseif
					Screens.canOpen("Auction")
				then `Summon {def.name} again to get copies. Use them here, or sell them in the Auction. A used copy is gone.`
				else `Summon {def.name} again to get copies. A used copy is gone.`,
			{
				Name = "How",
				Position = UDim2.fromOffset(4, 214),
				Size = UDim2.new(1, -8, 0, 44),
				TextSize = Theme.NOTE,
				TextColor3 = Theme.MUTED,
				TextXAlignment = Enum.TextXAlignment.Center,
			}
		)
		if top then
			return
		end
		-- All that still fit, at once.
		local many = math.min(copies, Economy.GRADE_MAX - unit.grade)
		local function use(button: Kit.Button, count: number)
			if Act.run(button, "Roster.useCopy", { unitId = unitId, count = count }).ok then
				used = true
				Kit.Sound.play("levelup")
				if body.Parent then
					draw(true)
				end
			end
		end
		if many > 1 then
			local to = unit.grade + many
			Kit.button(body, {
				Name = "UseMany",
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, 0, 0, 268),
				Size = UDim2.new(0.5, -6, 0, 60),
				kind = "primary",
				text = `USE {many} FOR +{to}`,
				onPress = function(button)
					local sure = Kit.confirm({
						title = `USE {many} COPIES?`,
						text = `{def.name} goes from +{unit.grade} to +{to}: {Grade.bonus(to)} {stats}. Used copies are gone.`,
						yes = `USE {many}`,
					})
					if sure then
						use(button, many)
					end
				end,
			})
		end
		Kit.button(body, {
			Name = "UseCopy",
			AnchorPoint = Vector2.new(if many > 1 then 0 else 0.5, 0),
			Position = UDim2.new(if many > 1 then 0 else 0.5, 0, 0, 268),
			Size = if many > 1 then UDim2.new(0.5, -6, 0, 60) else UDim2.fromOffset(320, 60),
			kind = if many > 1 then "secondary" else "primary",
			enabled = copies > 0,
			onDenied = function()
				Kit.toast(Text.error("NO_COPY"), "info")
			end,
			text = if copies > 0 then `USE 1 COPY FOR +{unit.grade + 1}` else "NO COPIES",
			onPress = function(button)
				use(button, 1)
			end,
		})
	end
	draw(false)
end

-- The row on the card. Tap it to read more; it lights up with a copy to use.
function Grade.row(parent: Instance, unitId: string, props: { [string]: any })
	local grade = Store.profile.roster[unitId].grade
	local usable = grade < Economy.GRADE_MAX and Upgrades.copies(Store.profile, unitId) > 0
	local button = Kit.button(parent, {
		Name = "Grade",
		kind = if usable then "primary" else "quiet",
		ready = usable,
		AnchorPoint = props.AnchorPoint,
		Position = props.Position,
		Size = props.Size,
		ZIndex = props.ZIndex,
		onPress = function()
			Grade.open(unitId, props.cheer)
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
