--!strict
-- An odd little story on the way: who is there, what can be done, and how it went.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Kit = require("../../UI")
local Pieces = require("./Pieces")
local Text = require("../../App/Text")

local Data = require(ReplicatedStorage.Shared.Data.Margins)
local Margins = require(ReplicatedStorage.Shared.Meta.Domains.Margins)
local State = require(ReplicatedStorage.Shared.Meta.State.Margins)

local Theme = Kit.Theme

local LEFT, WIDTH = 288, 664

local Odd = {}

-- Who it is about, on a bit of floor.
local function stage(root: Frame, who: string)
	local panel = Kit.panel(root, {
		Name = "Who",
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.fromOffset(268, 346),
	})
	Kit.slant(panel, { tone = "pink", width = 240, height = 96, halftone = true }, {
		Name = "Floor",
		Position = UDim2.fromOffset(14, 230),
		ZIndex = 1,
	})
	Kit.figure(panel, {
		unitId = who,
		scale = 1.5,
		look = 1,
		Position = UDim2.fromOffset(134, 290),
		ZIndex = 3,
	})
end

local function words(root: Frame, name: string, text: string, height: number)
	Kit.heading(root, string.upper(name), {
		Name = "EventName",
		Position = UDim2.fromOffset(LEFT, 8),
		Size = UDim2.fromOffset(WIDTH, 34),
		TextSize = Theme.HEADING,
		TextColor3 = Theme.GOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
		outline = 3,
		fit = true,
	})
	local panel = Kit.panel(root, {
		Name = "Words",
		Position = UDim2.fromOffset(LEFT, 46),
		Size = UDim2.fromOffset(WIDTH, height),
	})
	Kit.body(panel, text, {
		Name = "Text",
		Position = UDim2.fromOffset(18, 8),
		Size = UDim2.new(1, -36, 1, -16),
		TextSize = 20,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
end

local function option(root: Frame, run: State.Run, def: Data.Option, at: number, y: number)
	local can = Margins.allowed(run, def)
	local button: Kit.Button
	button = Kit.button(root, {
		Name = "Option" .. at,
		Position = UDim2.fromOffset(LEFT, y),
		Size = UDim2.fromOffset(WIDTH, 66),
		kind = if at == 1 then "primary" else "secondary",
		text = "",
		enabled = can,
		onPress = function()
			Act.run(button, "Margins.choose", { option = at })
		end,
		onDenied = function()
			Kit.toast(
				if def.needs and def.needs.stain
					then "You have no stains. Good for you!"
					else "You need more boons for that.",
				"info"
			)
		end,
	})
	Kit.body(button.face, def.text, {
		Name = "Choice",
		Position = UDim2.fromOffset(20, 5),
		Size = UDim2.new(1, -40, 0, 28),
		TextSize = 22,
		TextColor3 = Theme.tone(if at == 1 then "gold" else "blue").text,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	Kit.body(button.face, def.note, {
		Name = "Note",
		Position = UDim2.fromOffset(20, 33),
		Size = UDim2.new(1, -40, 0, 22),
		TextSize = Theme.NOTE,
		TextColor3 = Theme.tone(if at == 1 then "gold" else "blue").text,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	if at == 1 then
		Kit.focus(button.root)
	end
end

function Odd.draw(root: Frame, run: State.Run)
	local event = Data.events.byId[run.event or ""]
	stage(root, event.who)
	words(root, event.name, event.text, 94)
	for i, def in event.options do
		option(root, run, def, i, 146 + (i - 1) * 70)
	end
	Pieces.strip(root, run, 364)
end

function Odd.result(root: Frame, run: State.Run)
	local result = run.result :: any
	local event = Data.events.byId[run.event or ""]
	stage(root, event.who)
	words(root, event.name, result.text, 94)
	local lines: { { text: string, tone: Color3 } } = {}
	for _, boon in result.boons do
		local def = Data.boons.byId[boon.id]
		if def then
			table.insert(lines, {
				text = if def.bad
					then `A stain! {def.name}: {def.texts[1]}`
					elseif boon.level > 1 then `Better now: {def.name}. {def.texts[boon.level]}`
					else `{def.name}: {def.texts[boon.level]}`,
				tone = if def.bad then Theme.BAD else Theme.GOOD,
			})
		end
	end
	for _, id in result.lost do
		local def = Data.boons.byId[id]
		table.insert(lines, { text = `Gone: {if def then def.name else "a boon"}.`, tone = Theme.MUTED })
	end
	if (result.pages or 0) > 0 then
		table.insert(lines, { text = `{Text.plural(result.pages, "page")} more for this week!`, tone = Theme.GOLD })
	end
	if #lines > 0 then
		local panel = Kit.panel(root, {
			Name = "Changes",
			tone = "raised",
			Position = UDim2.fromOffset(LEFT, 146),
			Size = UDim2.fromOffset(WIDTH, 136),
		})
		local each = 124 / math.max(2, #lines)
		for i, line in lines do
			Kit.explained(panel, line.text, {
				Name = "Line" .. i,
				Position = UDim2.fromOffset(18, 6 + (i - 1) * each),
				Size = UDim2.new(1, -36, 0, each),
				TextColor3 = line.tone,
				TextYAlignment = Enum.TextYAlignment.Center,
				fit = true,
			})
		end
	end
	local on = Kit.button(root, {
		Name = "GoOn",
		Position = UDim2.fromOffset(LEFT + WIDTH - 280, 292),
		Size = UDim2.fromOffset(280, 60),
		kind = "primary",
		text = if run.fight then "UH-OH..." elseif run.offer then "PICK A BOON" else "GO ON",
		textSize = Theme.LABEL,
		onPress = function(button)
			Act.run(button, "Margins.go", {})
		end,
	})
	Kit.focus(on.root)
	Pieces.strip(root, run, 364)
end

-- A rest: heal, or make one boon better.
function Odd.rest(root: Frame, run: State.Run)
	local share = Data.rules(run.heat).rest
	local nap = Kit.panel(root, {
		Name = "Nap",
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.fromOffset(330, 346),
		title = "COCOA AND A NAP",
	})
	Kit.icon(nap, "REST", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 62),
		Size = UDim2.fromOffset(112, 112),
	})
	Kit.body(nap, `Everybody heals {math.round(share * 100)}%. Somebody brought marshmallows.`, {
		Name = "Text",
		Position = UDim2.fromOffset(20, 188),
		Size = UDim2.new(1, -40, 0, 60),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	local sleep = Kit.button(nap, {
		Name = "Heal",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -14),
		Size = UDim2.fromOffset(290, 62),
		kind = "primary",
		icon = "HEART",
		text = `HEAL {math.round(share * 100)}%`,
		onPress = function(button)
			Act.run(button, "Margins.rest", {})
		end,
	})
	Kit.focus(sleep.root)

	local desk = Kit.panel(root, {
		Name = "Desk",
		Position = UDim2.fromOffset(348, 8),
		Size = UDim2.fromOffset(604, 346),
		title = "OR TRACE OVER A BOON",
	})
	local growing = {}
	for _, boon in run.boons do
		local def = Data.boons.byId[boon.id]
		if def and not def.bad and boon.level < Data.boons.LEVELS then
			table.insert(growing, boon)
		end
	end
	if #growing == 0 then
		Kit.empty(desk, {
			icon = "STAR",
			title = "ALL TRACED",
			text = "There is no boon left to make better. Have a nap!",
		})
	else
		Kit.grid(desk, {
			Position = UDim2.fromOffset(10, 44),
			Size = UDim2.new(1, -20, 1, -54),
			cell = Vector2.new(572, 68),
			gap = 6,
			columns = 1,
			items = growing,
			render = function(parent: Instance, boon: any): GuiObject
				local def = Data.boons.byId[boon.id]
				local row = Kit.panel(parent, {
					Name = "Row_" .. boon.id,
					tone = "raised",
					Size = UDim2.fromOffset(572, 68),
				})
				Kit.icon(row, Pieces.icon(boon.id), { Position = UDim2.fromOffset(10, 18) })
				Kit.body(row, def.name .. " +", {
					Name = "BoonName",
					Position = UDim2.fromOffset(50, 4),
					Size = UDim2.fromOffset(390, 22),
					TextColor3 = Theme.tone(Pieces.tone(boon.id)).light,
					TextYAlignment = Enum.TextYAlignment.Center,
					fit = true,
				})
				Kit.explained(row, def.texts[boon.level + 1], {
					Name = "What",
					Position = UDim2.fromOffset(50, 26),
					Size = UDim2.fromOffset(390, 38),
					TextSize = Theme.NOTE,
					TextYAlignment = Enum.TextYAlignment.Center,
					fit = true,
				})
				Kit.button(row, {
					Name = "Trace_" .. boon.id,
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -10, 0.5, 0),
					Size = UDim2.fromOffset(112, 46),
					kind = "secondary",
					text = "TRACE",
					textSize = Theme.LABEL,
					onPress = function(button)
						Act.run(button, "Margins.rest", { grow = boon.id })
					end,
				})
				return row
			end,
		})
	end
	Pieces.strip(root, run, 364)
end

return Odd
