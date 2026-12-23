--!strict
-- Combo Trials: five sets of puzzles on the left, the trials of one in the
-- middle, and the chosen one on the right with its goal, its enemies, the
-- borrowed team, two hints and START. Params: trial (which one to show).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Desk = require("@self/Desk")
local Kit = require("../UI")
local MoveText = require("../Battle/MoveText")
local Order = require("@self/Order")
local Press = require("../UI/Press")
local Screens = require("../Screens")
local Store = require("../App/Store")
local Text = require("../App/Text")

local Cosmetics = require(ReplicatedStorage.Shared.Data.Cosmetics)
local Data = require(ReplicatedStorage.Shared.Data.Trials)
local Mobs = require(ReplicatedStorage.Shared.Data.Mobs)
local TrialFight = require(ReplicatedStorage.Shared.Content.TrialFight)
local Trials = require(ReplicatedStorage.Shared.Meta.Domains.Trials)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

local HEIGHT = 464
local SETS = { x = 10, width = 176 }
local LIST = { x = 194, width = 252 }
local DETAIL = { x = 454, width = 496 }

local PICKS = { ORDER = "PICK THE ORDER", MOVES = "PICK THE MOVES", BOTH = "ORDER AND MOVES" }

-- "1-10", as the story map writes it.
local function stageName(stageId: string): string
	local chapter, index = string.match(stageId, "^s(%d+)%-0*(%d+)$")
	return `{chapter}-{index}`
end

-- A panel that can be tapped.
local function card(parent: Frame, name: string, props: { [string]: any }, onPress: (() -> ())?): GuiButton
	local button = Press.button(name)
	button.Position, button.Size = props.Position, props.Size
	button.Parent = parent
	Kit.panel(button, { Name = "Back", tone = props.tone, edge = props.edge, Size = UDim2.fromScale(1, 1), ZIndex = 0 })
	Press.bind(button, { press = onPress or function() end })
	return button
end

local function drawSets(parent: Frame, chosen: Data.Trial, choose: (id: string) -> ())
	local p = Store.profile
	local pitch = (HEIGHT + 6) / #Data.sets
	for i, set in Data.sets do
		local open = Trials.setOpen(p, i)
		local solved = Trials.count(p, i)
		local here = chosen.set == i
		local plate = card(parent, "Set" .. i, {
			Position = UDim2.fromOffset(0, (i - 1) * pitch),
			Size = UDim2.fromOffset(SETS.width, pitch - 6),
			tone = if here then "violet" elseif open then "raised" else "quiet",
			edge = if here then Theme.GOLD else nil,
		}, function()
			if not open then
				Kit.toast(`Beat Stage {stageName(set.after)} to open this set.`, "info")
				return
			end
			for _, id in set.trials do
				if not Trials.isSolved(p, id) then
					choose(id)
					return
				end
			end
			choose(set.trials[1])
		end)
		Kit.heading(plate, string.upper(set.name), {
			Name = "SetName",
			Position = UDim2.fromOffset(10, 8),
			Size = UDim2.new(1, -20, 0, 42),
			TextSize = Theme.SMALL,
			TextColor3 = if open then Theme.TEXT else Theme.MUTED,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Center,
		})
		if open then
			Kit.bar(plate, {
				Name = "Solved",
				Position = UDim2.fromOffset(10, pitch - 36),
				Size = UDim2.new(1, -20, 0, 22),
				value = solved,
				max = #set.trials,
				tone = if solved == #set.trials then "gold" else "green",
				text = if solved == #set.trials then "ALL SOLVED" else `{solved} / {#set.trials}`,
			})
		else
			Kit.icon(plate, "LOCK", { Position = UDim2.fromOffset(6, pitch - 42) })
			Kit.body(plate, `After Stage {stageName(set.after)}`, {
				Name = "After",
				Position = UDim2.fromOffset(42, pitch - 40),
				Size = UDim2.new(1, -48, 0, 28),
				TextSize = Theme.NOTE,
				TextColor3 = Theme.MUTED,
				TextYAlignment = Enum.TextYAlignment.Center,
				fit = true,
			})
		end
	end
end

local function drawList(parent: Frame, chosen: Data.Trial, choose: (id: string) -> ())
	local p = Store.profile
	local set = Data.sets[chosen.set]
	for i, id in set.trials do
		local trial = Data.byId[id]
		local solved = Trials.isSolved(p, id)
		local row = card(parent, "Trial_" .. id, {
			Position = UDim2.fromOffset(0, (i - 1) * 48),
			Size = UDim2.fromOffset(LIST.width, 44),
			tone = if id == chosen.id then "violet" else "raised",
			edge = if id == chosen.id then Theme.GOLD else nil,
		}, function()
			choose(id)
		end)
		Kit.icon(row, if solved then "STAR" else "STAR_EMPTY", {
			Name = if solved then "Solved" else "Open",
			Position = UDim2.fromOffset(6, 6),
			Size = UDim2.fromOffset(32, 32),
		})
		Kit.body(row, trial.name, {
			Name = "TrialName",
			Position = UDim2.fromOffset(46, 0),
			Size = UDim2.new(1, -54, 1, 0),
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
	end

	-- What the whole set brings on top.
	local done = Trials.count(p, set.id) == #set.trials
	local bonus = Kit.panel(parent, {
		Name = "Bonus",
		Position = UDim2.fromOffset(0, #set.trials * 48 + 4),
		Size = UDim2.fromOffset(LIST.width, HEIGHT - #set.trials * 48 - 4),
		edge = if done then Theme.GOLD else nil,
	})
	local gems = if set.all.resources then set.all.resources.FREE_GEMS or 0 else 0
	local look = (set.all.cosmetics or {})[1]
	Kit.heading(bonus, if done then "SET BONUS: YOURS!" else "SET BONUS", {
		Name = "BonusTitle",
		Position = UDim2.fromOffset(12, 7),
		Size = UDim2.new(1, -24, 0, 18),
		TextSize = Theme.SMALL,
		TextColor3 = Theme.GOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	Kit.icon(bonus, "FREE_GEMS", { Position = UDim2.fromOffset(8, 28), Size = UDim2.fromOffset(32, 32) })
	Kit.body(bonus, if look then `{gems}  +  {Cosmetics.byId[look].name}` else `{gems} Gems`, {
		Name = "BonusText",
		Position = UDim2.fromOffset(46, 28),
		Size = UDim2.new(1, -54, 0, 32),
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
end

-- The enemies, in the order they stand. Tapping one says what it does.
local function drawEnemies(parent: Frame, trial: Data.Trial)
	local ticket = TrialFight.ticket(trial, TrialFight.order(trial))
	Kit.heading(parent, "AGAINST", {
		Name = "Against",
		Position = UDim2.fromOffset(14, 104),
		Size = UDim2.fromOffset(90, 18),
		TextSize = Theme.SMALL,
		TextColor3 = Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local x = 108
	local names = {}
	for i, enemy in trial.enemies do
		local name = if Mobs.byId[enemy.id] then Mobs.byId[enemy.id].name else Units.byId[enemy.id].name
		table.insert(names, name)
		local face: GuiButton
		face = card(parent, "Enemy" .. i, {
			Position = UDim2.fromOffset(x, 88),
			Size = UDim2.fromOffset(52, 52),
			tone = "raised",
			edge = Theme.BAD,
		}, function()
			local kit: any = ticket.teamB[i].kit
			local lines = { MoveText.describe(kit.ATTACK) }
			if kit.SKILL then
				table.insert(lines, `{kit.SKILL.name}: {MoveText.describe(kit.SKILL)}`)
			end
			Kit.tip(face, name, table.concat(lines, "\n"))
		end)
		Kit.portrait(face, enemy.id, { Position = UDim2.fromOffset(4, 3), Size = UDim2.fromOffset(44, 44) })
		if trial.shield then
			Kit.icon(face, "SHIELD", {
				Name = "Shield",
				AnchorPoint = Vector2.new(1, 1),
				Position = UDim2.new(1, 6, 1, 6),
				Size = UDim2.fromOffset(32, 32),
				ZIndex = 4,
			})
		end
		x += 58
	end
	Kit.body(parent, table.concat(names, ", ") .. (if trial.shield then ", behind Shields" else ""), {
		Name = "EnemyNames",
		Position = UDim2.fromOffset(x + 6, 88),
		Size = UDim2.new(1, -x - 18, 0, 52),
		TextSize = Theme.NOTE,
		TextColor3 = Theme.MUTED,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
end

local function drawHints(parent: Frame, trial: Data.Trial, redraw: () -> ())
	local shown = Desk.hints(trial)
	local box = Kit.panel(parent, {
		Name = "Hints",
		tone = "raised",
		Position = UDim2.fromOffset(10, 378),
		Size = UDim2.fromOffset(264, 78),
	})
	if shown == 0 then
		Kit.button(box, {
			Name = "ShowHint",
			Position = UDim2.fromOffset(10, 12),
			Size = UDim2.new(1, -20, 0, 54),
			kind = "secondary",
			icon = "INFO",
			text = "HINT",
			onPress = function()
				Desk.showHint(trial)
				redraw()
			end,
		})
		return
	end
	local more = shown < #trial.hints
	Kit.body(box, trial.hints[shown], {
		Name = "HintText",
		Position = UDim2.fromOffset(10, 4),
		Size = UDim2.new(1, if more then -76 else -20, 1, -8),
		TextSize = Theme.NOTE,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	if more then
		Kit.button(box, {
			Name = "ShowHint",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, 0),
			Size = UDim2.fromOffset(54, 54),
			kind = "secondary",
			text = "MORE",
			textSize = 13,
			onPress = function()
				Desk.showHint(trial)
				redraw()
			end,
		})
	end
end

local function drawDetail(parent: Frame, trial: Data.Trial, redraw: () -> ())
	local solved = Trials.isSolved(Store.profile, trial.id)
	local panel = Kit.panel(parent, { Name = "Back", Size = UDim2.fromScale(1, 1) })
	Kit.heading(panel, string.upper(trial.name), {
		Name = "Name",
		Position = UDim2.fromOffset(14, 8),
		Size = UDim2.new(1, -196, 0, 30),
		TextSize = Theme.LABEL,
		TextXAlignment = Enum.TextXAlignment.Left,
		fit = true,
	})
	Kit.pill(panel, {
		Name = "Pick",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 10),
		tone = "blue",
		text = PICKS[trial.pick],
	})
	local goal = Kit.panel(panel, {
		Name = "GoalBar",
		tone = "raised",
		edge = Theme.GOLD,
		Position = UDim2.fromOffset(10, 42),
		Size = UDim2.new(1, -20, 0, 40),
	})
	Kit.icon(goal, if solved then "STAR" else "STAR_EMPTY", { Position = UDim2.fromOffset(6, 4) })
	Kit.body(goal, trial.goal.text, {
		Name = "Goal",
		Position = UDim2.fromOffset(46, 0),
		Size = UDim2.new(1, -150, 1, 0),
		TextSize = 20,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	Kit.heading(goal, string.upper(Text.plural(trial.rounds, "round")), {
		Name = "Rounds",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 0),
		Size = UDim2.new(0, 92, 1, 0),
		TextSize = Theme.SMALL,
		TextColor3 = Theme.GOLD,
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	drawEnemies(panel, trial)

	Kit.body(panel, Order.help(trial) .. (if trial.ults then ". Ults are ready!" else "."), {
		Name = "Help",
		Position = UDim2.fromOffset(12, 144),
		Size = UDim2.new(1, -24, 0, 22),
		TextSize = Theme.NOTE,
		TextColor3 = Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Center,
		fit = true,
	})
	local team = Kit.group(panel, {
		Name = "TeamRow",
		Position = UDim2.fromOffset((DETAIL.width - Order.SIZE.X) / 2, 172),
		Size = UDim2.fromOffset(Order.SIZE.X, Order.SIZE.Y),
	})
	Order.draw(team, trial)
	drawHints(panel, trial, redraw)

	local each = Data.sets[trial.set].each.resources or {}
	local parts = {}
	for _, id in { "GOLD", "UNIT_XP", "GEAR_ORE", "AWAKEN_MAT" } do
		if each[id] then
			table.insert(parts, { id = id, amount = each[id] })
		end
	end
	local start = Kit.hero(panel, {
		Name = "Start",
		Position = UDim2.fromOffset(276, 378),
		Size = UDim2.fromOffset(212, 78),
		text = if solved then "AGAIN" else "START",
		textSize = Theme.HEADING,
		note = if solved then "Just for fun" else "",
		onPress = function()
			Desk.start(trial)
		end,
	})
	if not solved then
		local row = Kit.stack(start.face, {
			Name = "Pays",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -6),
			Size = UDim2.fromOffset(190, 22),
			across = true,
			alignX = "Center",
			gap = 2,
		})
		for i, part in parts do
			Kit.icon(row, part.id, { LayoutOrder = i * 2 - 1, Size = UDim2.fromOffset(20, 20) })
			Kit.heading(row, tostring(part.amount), {
				LayoutOrder = i * 2,
				Size = UDim2.fromOffset(if part.amount > 99 then 36 else 24, 20),
				TextSize = Theme.SMALL,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
		end
	end
	Kit.focus(start.root)
end

local function build(ctx: Screens.Ctx): Screens.Built
	local root = Kit.group(nil :: any, { Name = "Trials", Size = UDim2.fromScale(1, 1) })
	local function column(name: string, at: { x: number, width: number }): Frame
		return Kit.group(root, {
			Name = name,
			Position = UDim2.fromOffset(at.x, 6),
			Size = UDim2.fromOffset(at.width, HEIGHT),
		})
	end
	local sets, list, detail = column("Sets", SETS), column("List", LIST), column("Detail", DETAIL)
	if ctx.params.trial and Data.byId[ctx.params.trial] then
		Desk.choose(ctx.params.trial)
		ctx.params.trial = nil -- from here on the desk remembers
	end

	local draw: () -> ()
	local function choose(trialId: string)
		if Desk.trial().id ~= trialId then
			Desk.choose(trialId)
			draw()
			Kit.Motion.slide(detail, 24, 0, 0.12)
		end
	end
	local function drawChosen()
		detail:ClearAllChildren()
		drawDetail(detail, Desk.trial(), drawChosen)
	end
	function draw()
		sets:ClearAllChildren()
		list:ClearAllChildren()
		local trial = Desk.trial()
		drawSets(sets, trial, choose)
		drawList(list, trial, choose)
		drawChosen()
	end
	ctx.scope:add(Store.watch({ "trials", "story", "session" }, draw))
	return {
		root = root,
		destroy = function()
			root:Destroy()
		end,
	}
end

return {
	title = "COMBO TRIALS",
	tone = "teal",
	backdrop = "STUDY",
	build = build,
} :: Screens.Screen
