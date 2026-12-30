--!strict
-- Pieces that the pages of The Margins share: what a boon looks like, and the strip
-- with the team, its HP and the boons it has.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Kit = require("../../UI")
local Press = require("../../UI/Press")
local Text = require("../../App/Text")

local ArenaTeam = require(ReplicatedStorage.Shared.Content.ArenaTeam)
local Data = require(ReplicatedStorage.Shared.Data.Margins)
local State = require(ReplicatedStorage.Shared.Meta.State.Margins)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

local Pieces = {}

Pieces.STRIP = Vector2.new(944, 104)

local ICONS: { [string]: string } = {
	CHAIN = "LINK",
	LAUNCH = "HIGH_FLOAT",
	MARK = "MARK",
	MESS = "BURN",
	HEART = "HEART",
	ULT = "BOLT",
	TEAM = "TEAM",
}
local TONES: { [string]: string } = { PENCIL = "teal", INK = "violet", GOLD = "gold" }
local RARITY: { [string]: string } = { PENCIL = "PENCIL", INK = "INK", GOLD = "GOLDEN" }

function Pieces.tone(id: string): string
	local def = Data.boons.byId[id]
	return if def.bad then "red" else TONES[def.rarity]
end

function Pieces.rarity(id: string): string
	local def = Data.boons.byId[id]
	return if def.bad then "STAIN" else RARITY[def.rarity]
end

function Pieces.icon(id: string): string
	local def = Data.boons.byId[id]
	return if def.bad then "TRICK" else ICONS[def.theme]
end

-- A slanted tag with the boon's picture and name; tapping it tells what it does.
function Pieces.tag(parent: Instance, boon: State.Boon, props: { [string]: any }): GuiObject?
	local def = Data.boons.byId[boon.id]
	if not def then
		return nil -- taken out of the game since
	end
	local width = props.width or 210
	local root = Press.button("Boon_" .. boon.id)
	root.Size = UDim2.fromOffset(width, 40)
	root.Position = props.Position or UDim2.new()
	root.LayoutOrder = props.LayoutOrder or 0
	root.Parent = parent
	Kit.panel(root, {
		Name = "Back",
		tone = Pieces.tone(boon.id),
		Size = UDim2.fromScale(1, 1),
		ZIndex = 0,
	})
	Kit.icon(root, Pieces.icon(boon.id), { Position = UDim2.fromOffset(6, 4) })
	Kit.body(root, def.name .. (if boon.level > 1 then " +" else ""), {
		Name = "BoonName",
		Position = UDim2.fromOffset(43, 2),
		Size = UDim2.new(1, -50, 1, -4),
		TextColor3 = Theme.tone(Pieces.tone(boon.id)).text,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	Press.bind(root, {
		press = function()
			Kit.tip(root, def.name, def.texts[boon.level], true)
		end,
	})
	return root
end

-- Everything the run has, with what it does.
function Pieces.openBoons(boons: { State.Boon })
	local window = Kit.window({
		title = "YOUR BOONS",
		tone = "pink",
		size = Vector2.new(760, 430),
	})
	if #boons == 0 then
		Kit.empty(window.body, {
			icon = "MARGINS",
			title = "NONE YET",
			text = "Win a fight and pick your first one. They last until the run is over.",
		})
		return
	end
	Kit.grid(window.body, {
		Size = UDim2.fromScale(1, 1),
		cell = Vector2.new(window.size.X - 16, 60),
		gap = 6,
		columns = 1,
		items = boons,
		render = function(parent: Instance, boon: any): GuiObject
			local row = Kit.panel(parent, { Name = "Row_" .. boon.id, Size = UDim2.new(1, -8, 0, 60) })
			Pieces.tag(row, boon, { Position = UDim2.fromOffset(10, 10), width = 216 })
			Kit.explained(row, Data.boons.byId[boon.id].texts[boon.level], {
				Name = "What",
				Position = UDim2.fromOffset(238, 6),
				Size = UDim2.new(1, -250, 1, -12),
				TextYAlignment = Enum.TextYAlignment.Center,
				fit = true,
			})
			return row
		end,
	})
end

-- One hero of the run with the HP it has left, `width` wide and 96 high.
function Pieces.hero(parent: Instance, look: ArenaTeam.Look, hp: number, position: UDim2, width: number)
	local share = hp / 1000
	local tile = Kit.panel(parent, {
		Name = "Hero_" .. look.unitId,
		tone = "raised",
		Position = position,
		Size = UDim2.fromOffset(width, 96),
	})
	Kit.portrait(tile, look.unitId, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 2),
		Size = UDim2.fromOffset(68, 68),
	}, Kit.skin(look.skin))
	Kit.bar(tile, {
		Name = "Hp",
		Position = UDim2.fromOffset(4, 70),
		Size = UDim2.new(1, -8, 0, 22),
		value = share,
		max = 1,
		tone = if share > 0.5 then "green" elseif share > 0.25 then "gold" else "red",
		text = `{math.max(1, math.floor(share * 100 + 0.5))}%`,
	})
end

function Pieces.heroes(parent: Instance, team: { string }, hp: { number }, x: number, y: number)
	for i, look in ArenaTeam.looks(team) do
		Pieces.hero(parent, look, hp[i] or 1000, UDim2.fromOffset(x + (i - 1) * 82, y), 78)
	end
end

-- Along the bottom of most pages.
function Pieces.strip(parent: Frame, run: State.Run, y: number): Frame
	local root = Kit.panel(parent, {
		Name = "Team",
		Position = UDim2.fromOffset(8, y),
		Size = UDim2.fromOffset(Pieces.STRIP.X, Pieces.STRIP.Y),
	})
	Pieces.heroes(root, run.team, run.hp, 6, 4)
	local held = #run.boons
	Kit.button(root, {
		Name = "Boons",
		Position = UDim2.fromOffset(344, 8),
		Size = UDim2.fromOffset(190, 46),
		kind = "secondary",
		icon = "MARGINS",
		text = `BOONS: {held}`,
		textSize = Theme.LABEL,
		onPress = function()
			Pieces.openBoons(run.boons)
		end,
	})
	Kit.body(
		root,
		if run.heat > 0
			then `Step {run.row} of {#run.map}, {Text.plural(run.heat, "smudge")}`
			else `Step {run.row} of {#run.map}`,
		{
			Name = "Where",
			Position = UDim2.fromOffset(344, 58),
			Size = UDim2.fromOffset(190, 36),
			TextColor3 = Theme.MUTED,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		}
	)
	return root
end

function Pieces.quit(button: Kit.Button)
	if
		Kit.confirm({
			title = "END THIS RUN?",
			text = "Your boons stay here in the Margins. The pages you won are yours.",
			yes = "END RUN",
			no = "KEEP GOING",
			danger = true,
		})
	then
		Act.run(button, "Margins.quit", {})
	end
end

function Pieces.unitName(text: string): string
	local look = ArenaTeam.looks({ text })[1]
	return if look then Units.byId[look.unitId].name else ""
end

return Pieces
