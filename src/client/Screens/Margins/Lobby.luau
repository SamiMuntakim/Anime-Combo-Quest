--!strict
-- Before a run: the team, how many smudges, what this week still pays, and what there
-- is to reach. After a run: how it went.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Kit = require("../../UI")
local Pieces = require("./Pieces")
local Router = require("../../App/Router")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Calendar = require(ReplicatedStorage.Shared.Meta.Calendar)
local Cosmetics = require(ReplicatedStorage.Shared.Data.Cosmetics)
local Data = require(ReplicatedStorage.Shared.Data.Margins)
local Margins = require(ReplicatedStorage.Shared.Meta.Domains.Margins)
local Snapshot = require(ReplicatedStorage.Shared.Content.Snapshot)
local State = require(ReplicatedStorage.Shared.Meta.State.Margins)
local Teams = require(ReplicatedStorage.Shared.Meta.Domains.Teams)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

local Lobby = {}

---------------------------------------------------------------------------
-- The right half
---------------------------------------------------------------------------

local function week(root: Frame)
	local left = Margins.pagesLeft(Store.profile, Store.ctx())
	local panel = Kit.panel(root, {
		Name = "Week",
		Position = UDim2.fromOffset(504, 6),
		Size = UDim2.fromOffset(448, 122),
		title = "PAGES THIS WEEK",
	})
	Kit.bar(panel, {
		Name = "Pages",
		Position = UDim2.fromOffset(226, 11),
		Size = UDim2.fromOffset(206, 26),
		value = Data.PAGES_A_WEEK - left,
		max = Data.PAGES_A_WEEK,
		tone = if left == 0 then "gold" else "green",
	})
	Kit.body(panel, "Each page:", {
		Name = "Each",
		Position = UDim2.fromOffset(16, 46),
		Size = UDim2.fromOffset(90, 32),
		TextYAlignment = Enum.TextYAlignment.Center,
	})
	local x = 106
	for _, id in { "GOLD", "UNIT_XP", "GEAR_ORE", "AWAKEN_MAT" } do
		local amount = (Data.PAGE :: { [string]: number })[id]
		Kit.icon(panel, id, { Position = UDim2.fromOffset(x, 46) })
		Kit.heading(panel, tostring(amount), {
			Name = "Amount" .. id,
			Position = UDim2.fromOffset(x + 34, 46),
			Size = UDim2.fromOffset(46, 32),
			TextSize = Theme.SMALL,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		x += 82
	end
	Kit.countdown(panel, {
		Name = "Next",
		Position = UDim2.fromOffset(16, 84),
		Size = UDim2.new(1, -32, 0, 28),
		endsAt = Calendar.nextWeek(Store.now()),
		now = Store.now,
		prefix = if left == 0 then "All paid! Runs are for fun until then: " else "Win fights for pages. New ones in ",
		fit = true,
	})
end

local function prize(milestone: Data.Milestone): string
	local out = {}
	for _, id in milestone.reward.cosmetics or {} do
		local def = Cosmetics.byId[id]
		table.insert(out, if def.kind == "TITLE" then `"{def.name}"` else def.name)
	end
	local gold = if milestone.reward.resources then milestone.reward.resources.GOLD else nil
	if #out == 0 and gold then
		table.insert(out, `{Text.number(gold)} Gold`)
	end
	return table.concat(out, ", ")
end

local function milestones(root: Frame)
	local state = Store.profile.margins
	local panel = Kit.panel(root, {
		Name = "Milestones",
		Position = UDim2.fromOffset(504, 134),
		Size = UDim2.fromOffset(448, 236),
		title = "THINGS TO REACH",
	})
	for i, milestone in Data.MILESTONES do
		local y = 42 + (i - 1) * 31
		local done = state.claimed[milestone.id]
		Kit.icon(panel, if done then "STAR" else "STAR_EMPTY", {
			Name = "State" .. i,
			Position = UDim2.fromOffset(12, y + 1),
			Size = UDim2.fromOffset(28, 28),
		})
		Kit.body(panel, milestone.text, {
			Name = "Task" .. i,
			Position = UDim2.fromOffset(48, y),
			Size = UDim2.fromOffset(200, 30),
			TextColor3 = if done then Theme.MUTED else Theme.TEXT,
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
		Kit.body(panel, prize(milestone), {
			Name = "Prize" .. i,
			Position = UDim2.fromOffset(252, y),
			Size = UDim2.fromOffset(182, 30),
			TextColor3 = if done then Theme.MUTED else Theme.GOLD,
			TextXAlignment = Enum.TextXAlignment.Right,
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
	end
end

local function bosses(root: Frame)
	local state = Store.profile.margins
	local panel = Kit.panel(root, {
		Name = "Bosses",
		Position = UDim2.fromOffset(504, 376),
		Size = UDim2.fromOffset(448, 94),
	})
	for i, id in Data.bosses.order do
		local def = Data.bosses.byId[id]
		local beaten = state.bosses[id]
		local tile: Kit.Button
		tile = Kit.button(panel, {
			Name = "Boss_" .. id,
			Position = UDim2.fromOffset(12 + (i - 1) * 71, 11),
			Size = UDim2.fromOffset(67, 72),
			kind = if beaten then "secondary" else "quiet",
			text = if beaten then "" else "?",
			onPress = function()
				Kit.tip(
					tile.root,
					if beaten then def.name else "Somebody big",
					if beaten
						then `{def.text} Beaten {Text.plural(beaten, "time")}.`
						else "You haven't beaten this one yet. New bosses come first!"
				)
			end,
		})
		if beaten then
			Kit.portrait(tile.face, def.face or Store.profile.teams.showcase, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(56, 56),
			})
		end
	end
end

---------------------------------------------------------------------------
-- The left half
---------------------------------------------------------------------------

-- What a run with this many smudges is like. Every one adds to those before.
local function heatText(heat: number): string
	if heat == 0 then
		return "A clean page. A good start!"
	end
	local lines = {}
	for i = heat, math.max(1, heat - 2), -1 do
		table.insert(lines, `{i}. {Data.HEATS[i].name}: {Data.HEATS[i].text}`)
	end
	if heat > 3 then
		table.insert(lines, `And everything from 1 to {heat - 3}.`)
	end
	return table.concat(lines, "\n")
end

local chosenHeat: number? = nil -- for this visit

local function smudges(panel: Frame)
	local top = Store.profile.margins.heat
	local heat = math.min(chosenHeat or top, top)
	local title = Kit.heading(panel, "", {
		Name = "HeatName",
		Position = UDim2.fromOffset(68, 200),
		Size = UDim2.fromOffset(344, 44),
		fit = true,
	})
	local text = Kit.body(panel, "", {
		Name = "HeatText",
		Position = UDim2.fromOffset(18, 248),
		Size = UDim2.fromOffset(444, 118),
		TextSize = Theme.NOTE,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	local less: Kit.Button, more: Kit.Button
	local function show(to: number)
		heat = to
		chosenHeat = to
		title.Text = if to == 0 then "NO SMUDGES" else string.upper(Text.plural(to, "smudge"))
		title.TextColor3 = if to == 0 then Theme.TEXT else Theme.BAD
		text.Text = if to == top and top < #Data.HEATS
			then `{heatText(to)}\nWin this to open smudge {to + 1}: harder, and more to win.`
			else heatText(to)
		less:setEnabled(to > 0)
		more:setEnabled(to < top)
	end
	less = Kit.iconButton(panel, "MINUS", {
		Name = "Less",
		Position = UDim2.fromOffset(14, 198),
		onPress = function()
			show(heat - 1)
		end,
	})
	more = Kit.iconButton(panel, "PLUS", {
		Name = "More",
		Position = UDim2.fromOffset(418, 198),
		onPress = function()
			show(heat + 1)
		end,
		onDenied = function()
			Kit.toast(
				if top < #Data.HEATS then "Win a run at this many smudges first." else "That's all the ink there is.",
				"info"
			)
		end,
	})
	show(heat)
	return function(): number
		return heat
	end
end

local function ready(root: Frame)
	local p = Store.profile
	local panel = Kit.panel(root, {
		Name = "Run",
		Position = UDim2.fromOffset(8, 6),
		Size = UDim2.fromOffset(486, 464),
		edge = Theme.tone("pink").light,
	})
	Kit.body(
		panel,
		"Every page has messy edges. Walk ten steps, pick boons that bend your chains, and find out who scribbled there.",
		{
			Name = "Intro",
			Position = UDim2.fromOffset(18, 8),
			Size = UDim2.new(1, -36, 0, 64),
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		}
	)
	local x, power = 16, 0
	for _, id in Teams.active(p).slots do
		local own = p.roster[id]
		if own then
			local tile = Kit.panel(panel, {
				Name = "Mine_" .. id,
				tone = "raised",
				edge = Theme.tone(Units.byId[id].rarity).light,
				Position = UDim2.fromOffset(x, 80),
				Size = UDim2.fromOffset(78, 78),
			})
			Kit.portrait(
				tile,
				id,
				{ Position = UDim2.fromOffset(5, 4), Size = UDim2.fromOffset(68, 68) },
				Kit.skin(own.skin)
			)
			power += Snapshot.unitPower(p, id)
			x += 84
		end
	end
	Kit.button(panel, {
		Name = "Team",
		Position = UDim2.fromOffset(358, 80),
		Size = UDim2.fromOffset(112, 44),
		kind = "secondary",
		text = "TEAM",
		textSize = Theme.LABEL,
		onPress = function()
			Router.open("Team")
		end,
	})
	Kit.body(panel, `Power {Text.number(math.floor(power))}`, {
		Name = "Power",
		Position = UDim2.fromOffset(358, 128),
		Size = UDim2.fromOffset(112, 28),
		TextColor3 = Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	Kit.body(panel, "The enemies fit your team, and the team stays the same for the whole run.", {
		Name = "Fair",
		Position = UDim2.fromOffset(18, 162),
		Size = UDim2.new(1, -36, 0, 30),
		TextSize = Theme.NOTE,
		TextColor3 = Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	local heat = smudges(panel)
	local start = Kit.button(panel, {
		Name = "Start",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -14),
		Size = UDim2.fromOffset(420, 72),
		kind = "primary",
		icon = "PLAY",
		text = "START A RUN",
		textSize = Theme.HEADING,
		onPress = function(button)
			Act.run(button, "Margins.start", { heat = heat() })
		end,
	})
	Kit.focus(start.root)
end

---------------------------------------------------------------------------

local function ending(root: Frame, last: State.Last)
	local boss = Data.bosses.byId[last.boss]
	local panel = Kit.panel(root, {
		Name = "Ending",
		Position = UDim2.fromOffset(8, 6),
		Size = UDim2.fromOffset(486, 464),
		edge = if last.won then Theme.GOLD else nil,
	})
	Kit.heading(panel, if last.won then "YOU MADE IT!" else "RUN OVER", {
		Name = "Headline",
		Position = UDim2.fromOffset(12, 12),
		Size = UDim2.new(1, -24, 0, 50),
		TextSize = Theme.TITLE,
		TextColor3 = if last.won then Theme.GOLD else Theme.TEXT,
		outline = 3,
		fit = true,
	})
	Kit.body(
		panel,
		if last.won and boss
			then `{boss.name} folds up and waves goodbye.`
			else `You got to step {last.row} of {#Data.ROWS}. The next page is always a new one!`,
		{
			Name = "Story",
			Position = UDim2.fromOffset(18, 62),
			Size = UDim2.new(1, -36, 0, 44),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		}
	)
	Kit.body(panel, `{Text.plural(last.fights, "fight")} won, {Text.plural(last.pages, "page")} for this week`, {
		Name = "Numbers",
		Position = UDim2.fromOffset(18, 106),
		Size = UDim2.new(1, -36, 0, 26),
		TextColor3 = Theme.GOLD,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	local lines = {}
	if last.opened then
		local heat = Data.HEATS[last.opened]
		table.insert(lines, `Smudge {last.opened} is open! {heat.name}: {heat.text}`)
	end
	for _, id in last.milestones do
		for _, milestone in Data.MILESTONES do
			if milestone.id == id then
				table.insert(lines, `{milestone.text}: done! You got {prize(milestone)}.`)
			end
		end
	end
	if #lines == 0 then
		table.insert(lines, if last.won then "What a run!" else "What a run! These were your boons:")
	end
	Kit.body(panel, table.concat(lines, "\n"), {
		Name = "Reached",
		Position = UDim2.fromOffset(18, 134),
		Size = UDim2.new(1, -36, 0, 84),
		TextColor3 = Theme.GOOD,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	-- Two columns of what it was made of; the rest is behind the button.
	local shown = math.min(#last.boons, 8)
	for i = 1, shown do
		Pieces.tag(panel, last.boons[i], {
			Position = UDim2.fromOffset(18 + (i - 1) % 2 * 228, 224 + (i - 1) // 2 * 43),
			width = 222,
		})
	end
	Kit.button(panel, {
		Name = "Boons",
		Position = UDim2.fromOffset(18, 402),
		Size = UDim2.fromOffset(170, 50),
		kind = "quiet",
		text = `ALL BOONS: {#last.boons}`,
		textSize = Theme.SMALL,
		onPress = function()
			Pieces.openBoons(last.boons)
		end,
	})
	local on = Kit.button(panel, {
		Name = "NewRun",
		Position = UDim2.fromOffset(200, 398),
		Size = UDim2.fromOffset(268, 56),
		kind = "primary",
		text = "NEW RUN",
		onPress = function(button)
			chosenHeat = nil
			Act.run(button, "Margins.seen", {})
		end,
	})
	Kit.focus(on.root)
end

function Lobby.draw(root: Frame)
	local last = Store.profile.margins.last
	if last then
		ending(root, last)
	else
		ready(root)
	end
	week(root)
	milestones(root)
	bosses(root)
end

return Lobby
