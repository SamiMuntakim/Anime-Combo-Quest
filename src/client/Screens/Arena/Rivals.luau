--!strict
-- Three rivals to pick from, or the battle that is still open.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Badge = require("./Badge")
local Faces = require("./Faces")
local Kit = require("../../UI")
local Router = require("../../App/Router")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Arena = require(ReplicatedStorage.Shared.Meta.Domains.Arena)
local ArenaTeam = require(ReplicatedStorage.Shared.Content.ArenaTeam)
local Data = require(ReplicatedStorage.Shared.Data.Arena)
local Snapshot = require(ReplicatedStorage.Shared.Content.Snapshot)
local State = require(ReplicatedStorage.Shared.Meta.State.Arena)
local Teams = require(ReplicatedStorage.Shared.Meta.Domains.Teams)

local Theme = Kit.Theme

local Rivals = {}

local CARD = Vector2.new(216, 346)
local STEPS = {
	{ text = "EASIER", tone = "green" },
	{ text = "EVEN MATCH", tone = "blue" },
	{ text = "HARDER", tone = "red" },
}

local function fight(stageId: string): () -> ()
	return function()
		Router.open("Battle", { stageId = stageId })
	end
end

-- The top of a card: a word on a plate, the team's first unit in the light, and
-- who they are.
local function face(card: Frame, rival: State.Rival, word: string, tone: string)
	Kit.slant(card, {
		tone = tone,
		width = CARD.X - 16,
		height = 100,
		lip = 0,
		halftone = true,
	}, { Name = "Light", Position = UDim2.fromOffset(8, 44), ZIndex = 1 })
	Kit.plate(card, {
		Name = "Step",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 6),
		width = CARD.X - 20,
		height = 34,
		tone = tone,
		text = word,
		textSize = Theme.LABEL,
		ZIndex = 3,
	})
	local looks = ArenaTeam.looks(rival.team)
	if looks[1] then
		Kit.figure(card, {
			unitId = looks[1].unitId,
			skin = looks[1].skin,
			look = -1,
			Position = UDim2.fromOffset(CARD.X / 2, 154),
			ZIndex = 2,
		})
	end
	Kit.heading(card, rival.name, {
		Name = "RivalName",
		Position = UDim2.fromOffset(10, 162),
		Size = UDim2.new(1, -20, 0, 22),
		ZIndex = 3,
		fit = true,
	})
	Kit.body(card, if rival.userId == 0 then "Training rival" else "Another player's team", {
		Name = "Kind",
		Position = UDim2.fromOffset(10, 183),
		Size = UDim2.new(1, -20, 0, 18),
		TextSize = Theme.NOTE,
		TextColor3 = Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 3,
		fit = true,
	})
	local facts = Kit.group(card, {
		Name = "Facts",
		Position = UDim2.fromOffset(12, 203),
		Size = UDim2.new(1, -24, 0, 26),
		ZIndex = 3,
	})
	Badge.new(facts, Data.tier(rival.rating), 30, { Position = UDim2.fromOffset(0, -1) })
	Kit.heading(facts, Text.number(rival.rating), {
		Name = "Rating",
		Position = UDim2.fromOffset(34, 4),
		Size = UDim2.fromOffset(54, 18),
		TextSize = Theme.SMALL,
		TextXAlignment = Enum.TextXAlignment.Left,
		fit = true,
	})
	Kit.heading(facts, `POWER {Text.number(rival.power)}`, {
		Name = "Power",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 4),
		Size = UDim2.fromOffset(102, 18),
		TextSize = Theme.SMALL,
		TextColor3 = Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Right,
		fit = true,
	})
	Faces.row(card, rival.team, 42, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 232),
		ZIndex = 3,
	})
end

local function drawCard(parent: Frame, index: number, rival: State.Rival, tickets: number, fresh: boolean)
	local step = STEPS[index]
	local even = index == 2
	local card = Kit.panel(parent, {
		Name = "Rival" .. index,
		Position = UDim2.fromOffset((index - 1) * (CARD.X + 12), 0),
		Size = UDim2.fromOffset(CARD.X, CARD.Y),
		edge = if even then Theme.GOLD else nil,
	})
	face(card, rival, step.text, step.tone)
	local win, loss = Arena.stakes(Store.profile.arena.rating, rival.rating)
	Kit.button(card, {
		Name = "Fight",
		Position = UDim2.fromOffset(10, 282),
		Size = UDim2.new(1, -20, 0, 56),
		text = "FIGHT",
		note = `Win +{win}  /  Lose -{loss}`,
		kind = if even then "primary" else "secondary",
		enabled = tickets > 0,
		onDenied = function()
			Kit.toast(Text.error("NO_TICKETS"), "info")
		end,
		onPress = fight(`arena-{index}`),
		ZIndex = 3,
	})
	if fresh then
		Kit.Motion.slide(card, 0, 40 + index * 30, 0.2 + index * 0.06)
	end
end

-- A battle that broke off: it goes on before anything else.
local function drawOpen(parent: Frame, battle: State.Battle)
	local card = Kit.panel(parent, {
		Name = "Open",
		Size = UDim2.fromOffset(CARD.X, CARD.Y),
		edge = Theme.GOLD,
	})
	face(card, battle.rival, if battle.revenge then "REVENGE" else "YOUR RIVAL", "violet")
	local side = Kit.panel(parent, {
		Name = "OpenText",
		title = "YOUR FIGHT IS WAITING",
		Position = UDim2.fromOffset(CARD.X + 12, 0),
		Size = UDim2.fromOffset(444, CARD.Y),
	})
	Kit.body(
		side,
		`Your fight against {battle.rival.name} stopped in the middle. No problem: your ticket still counts. Start the same fight again from the first turn. If it stops once more, it counts as a loss.`,
		{
			Name = "Why",
			Position = UDim2.fromOffset(18, 48),
			Size = UDim2.new(1, -36, 0, 100),
			TextSize = 20,
			TextYAlignment = Enum.TextYAlignment.Top,
			fit = true,
		}
	)
	local win, loss = Arena.stakes(Store.profile.arena.rating, battle.rival.rating)
	Kit.hero(side, {
		Name = "Continue",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -24),
		Size = UDim2.fromOffset(360, 96),
		kind = "primary",
		text = "FIGHT ON",
		textSize = Theme.HEADING,
		note = `Win +{win}  /  Lose -{loss}`,
		icon = "PLAY",
		onPress = fight(battle.stageId),
	})
end

local function bottom(parent: Frame, open: boolean)
	local profile = Store.profile
	local bar = Kit.panel(parent, {
		Name = "Bottom",
		Position = UDim2.fromOffset(0, 354),
		Size = UDim2.fromOffset(672, 52),
	})
	Kit.heading(bar, `YOUR TEAM: {Text.number(Snapshot.teamPower(profile, Teams.active(profile).slots))}`, {
		Name = "MyPower",
		Position = UDim2.fromOffset(14, 6),
		Size = UDim2.fromOffset(212, 20),
		TextSize = Theme.SMALL,
		TextXAlignment = Enum.TextXAlignment.Left,
		fit = true,
	})
	local pays = {}
	for _, entry in Kit.rewardEntries(Data.WIN_REWARD) do
		table.insert(pays, `{entry.amount} {entry.name}`)
	end
	local spent = not open and Arena.ticketsLeft(profile, Store.ctx()) == 0
	Kit.body(
		bar,
		if spent then "All tickets used. Come back tomorrow!" else `A win also pays {table.concat(pays, " and ")}.`,
		{
			Name = "Pays",
			Position = UDim2.fromOffset(14, 27),
			Size = UDim2.fromOffset(290, 20),
			TextSize = Theme.NOTE,
			TextColor3 = Theme.MUTED,
			fit = true,
		}
	)
	Kit.button(bar, {
		Name = "EditTeam",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, if open then -4 else -196, 0, 4),
		Size = UDim2.fromOffset(150, 46),
		text = "MY TEAM",
		textSize = Theme.SMALL,
		icon = "TEAM",
		kind = "quiet",
		onPress = function()
			Router.open("Team")
		end,
	})
	if open then
		return
	end
	Kit.button(bar, {
		Name = "Refresh",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -4, 0, 4),
		Size = UDim2.fromOffset(186, 46),
		text = "NEW RIVALS",
		textSize = Theme.SMALL,
		icon = "SWAP",
		kind = "quiet",
		onPress = function(button)
			Act.run(button, "Arena.find")
		end,
	})
end

-- `fresh`: these rivals haven't been on screen yet.
function Rivals.draw(parent: Frame, fresh: boolean)
	local arena = Store.profile.arena
	if arena.battle then
		drawOpen(parent, arena.battle)
		bottom(parent, true)
		return
	end
	local tickets = Arena.ticketsLeft(Store.profile, Store.ctx())
	for i, rival in arena.opponents do
		drawCard(parent, i, rival, tickets, fresh)
	end
	bottom(parent, false)
end

return Rivals
