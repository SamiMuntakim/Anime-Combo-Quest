--!strict
-- Before a raid: the boss of the week, the difficulties with what they
-- pay, and the parties in this server that still have room.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Boss = require("./Boss")
local Kit = require("../../UI")
local Pay = require("./Pay")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Calendar = require(ReplicatedStorage.Shared.Meta.Calendar)
local Ftue = require(ReplicatedStorage.Shared.Meta.Domains.Ftue)
local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)
local Raid = require(ReplicatedStorage.Shared.Meta.Domains.Raid)
local Raids = require(ReplicatedStorage.Shared.Data.Raids)
local Snapshot = require(ReplicatedStorage.Shared.Content.Snapshot)
local Teams = require(ReplicatedStorage.Shared.Meta.Domains.Teams)

local Theme = Kit.Theme

local Hall = {}

local WIDE = 576
local GAP = 8
local CARD = Vector2.new((WIDE + GAP) // #Raids.DIFFICULTIES - GAP, 262)
local ROW = Vector2.new(536, 42)

-- Ultra is for the end of the story; joining a friend's always works.
function Hall.canOpen(difficulty: string): boolean
	return difficulty ~= "ULTRA" or Ftue.unlocked(Store.profile, "RAID_ULTRA")
end

-- The hardest one the player's team is ready for, or else the first.
local function suggested(power: number): string
	local best = Raids.DIFFICULTIES[1].id
	for _, difficulty in Raids.DIFFICULTIES do
		if power >= difficulty.power and Hall.canOpen(difficulty.id) then
			best = difficulty.id
		end
	end
	return best
end

local function card(parent: Frame, index: number, difficulty: Raids.DifficultyDef, boss: Raids.BossDef, power: number)
	local best = suggested(power) == difficulty.id
	local root = Kit.panel(parent, {
		Name = difficulty.id,
		Position = UDim2.fromOffset((index - 1) * (CARD.X + GAP), 52),
		Size = UDim2.fromOffset(CARD.X, CARD.Y),
		edge = if best then Theme.GOLD else nil,
	})
	Kit.plate(root, {
		Name = "Difficulty",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		width = CARD.X - 16,
		height = 38,
		tone = difficulty.tone,
		text = string.upper(difficulty.name),
	})
	local ready = power >= difficulty.power
	Kit.heading(root, `TEAM POWER {Text.number(difficulty.power)}`, {
		Name = "Power",
		Position = UDim2.fromOffset(8, 52),
		Size = UDim2.new(1, -16, 0, 18),
		TextSize = Theme.SMALL,
		TextColor3 = if ready then Theme.GOOD else Theme.MUTED,
		fit = true,
	})
	local payout = Pay.best(boss, difficulty)
	Kit.heading(root, "UP TO", {
		Name = "UpTo",
		Position = UDim2.fromOffset(12, 74),
		Size = UDim2.fromOffset(CARD.X - 24, 16),
		TextSize = Theme.SMALL,
		TextColor3 = Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	Pay.row(root, payout, 10, 92, (CARD.X - 16) // 2, 2)
	for i, extra in Pay.extras(payout) do
		if i > 3 then
			break
		end
		local y = 146 + (i - 1) * 19
		Kit.icon(root, extra.icon, { Position = UDim2.fromOffset(12, y), Size = UDim2.fromOffset(18, 18), ZIndex = 3 })
		Kit.body(root, extra.text, {
			Name = "Extra" .. i,
			Position = UDim2.fromOffset(36, y),
			Size = UDim2.new(1, -42, 0, 18),
			TextSize = Theme.NOTE,
			TextColor3 = Theme.GOLD,
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
	end
	local closed = not Hall.canOpen(difficulty.id)
	Kit.button(root, {
		Name = "Open",
		Position = UDim2.fromOffset(10, CARD.Y - 58),
		Size = UDim2.new(1, -20, 0, 50),
		text = if closed then "8-5" else "OPEN",
		icon = if closed then "LOCK" else nil,
		textSize = Theme.LABEL,
		kind = if closed then "quiet" elseif best then "primary" else "secondary",
		enabled = not closed,
		onDenied = function()
			Kit.toast(Text.error("RAID_ULTRA_LOCKED"), "info")
		end,
		onPress = function(button)
			Act.run(button, "Raid.create", { difficulty = difficulty.id })
		end,
	})
end

local function lobbyRow(parent: Instance, lobby: Protocol.RaidLobby): GuiObject
	local difficulty = Raids.difficulties[lobby.difficulty]
	local root = Kit.panel(parent, { Name = "Party", tone = "raised", Size = UDim2.fromOffset(ROW.X, ROW.Y) })
	for i = 1, Raids.SIZE do
		local person = lobby.people[i]
		local box = Instance.new("Frame")
		box.Name = "Face" .. i
		box.BackgroundColor3 = if person then Theme.PANEL else Theme.INK
		box.BackgroundTransparency = if person then 0 else 0.5
		box.BorderSizePixel = 0
		box.Position = UDim2.fromOffset(6 + (i - 1) * 38, 4)
		box.Size = UDim2.fromOffset(34, 34)
		box.ZIndex = 2
		box.Parent = root
		if person then
			Kit.portrait(box, person.unitId, { Size = UDim2.fromScale(1, 1) }, Kit.skin(person.skin))
		end
	end
	Kit.body(root, `{lobby.people[1].name}'s party`, {
		Name = "Host",
		Position = UDim2.fromOffset(170, 1),
		Size = UDim2.fromOffset(220, 22),
		fit = true,
	})
	Kit.heading(root, `{string.upper(difficulty.name)}   {#lobby.people} OF {Raids.SIZE} PLAYERS`, {
		Name = "What",
		Position = UDim2.fromOffset(170, 23),
		Size = UDim2.fromOffset(220, 16),
		TextSize = Theme.SMALL,
		TextColor3 = Theme.tone(difficulty.tone).light,
		TextXAlignment = Enum.TextXAlignment.Left,
		fit = true,
	})
	local full = #lobby.people >= Raids.SIZE
	Kit.button(root, {
		Name = "Join",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -2, 0, 0),
		Size = UDim2.fromOffset(120, 42),
		text = if full then "FULL" else "JOIN",
		textSize = Theme.LABEL,
		kind = "good",
		enabled = not full,
		onPress = function(button)
			Act.run(button, "Raid.join", { raidId = lobby.id })
		end,
	})
	return root
end

local function lobbies(parent: Frame): () -> ()
	local panel = Kit.panel(parent, {
		Name = "Parties",
		title = "JOIN A PARTY",
		Position = UDim2.fromOffset(0, 322),
		Size = UDim2.fromOffset(WIDE, 134),
	})
	local list = Kit.grid(panel, {
		Name = "List",
		Position = UDim2.fromOffset(8, 36),
		Size = UDim2.new(1, -12, 0, 92),
		cell = ROW,
		gap = 4,
		columns = 1,
		items = {},
		render = function(spot, lobby)
			return lobbyRow(spot, lobby)
		end,
	})
	local none = Kit.body(panel, "No party is waiting right now. Open a raid and others can join you, or go alone!", {
		Name = "NoParties",
		Position = UDim2.fromOffset(20, 44),
		Size = UDim2.new(1, -40, 1, -56),
		TextColor3 = Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	return function()
		local open = Store.raid.lobbies
		none.Visible = #open == 0
		list.set(open, true)
	end
end

local function rewardsLeft(parent: Frame, onNewDay: () -> ())
	local ctx = Store.ctx()
	local left = Raid.rewardsLeft(Store.profile, ctx)
	local strip = Kit.panel(parent, { Name = "Today", Size = UDim2.fromOffset(WIDE, 44) })
	for i = 1, Raids.REWARDED do
		Kit.icon(strip, "CHEST", {
			Name = "Chest" .. i,
			Position = UDim2.fromOffset(12 + (i - 1) * 34, 6),
			ImageTransparency = if i <= left then 0 else 0.7,
		})
	end
	Kit.heading(
		strip,
		if left > 0 then `{Text.plural(left, "REWARD", "REWARDS")} LEFT TODAY` else "ALL REWARDS EARNED TODAY!",
		{
			Name = "Left",
			Position = UDim2.fromOffset(122, 14),
			Size = UDim2.fromOffset(236, 18),
			TextSize = Theme.SMALL,
			TextColor3 = if left > 0 then Theme.TEXT else Theme.GOOD,
			TextXAlignment = Enum.TextXAlignment.Left,
			fit = true,
		}
	)
	Kit.countdown(strip, {
		Name = "Fresh",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 13),
		Size = UDim2.fromOffset(196, 18),
		TextColor3 = Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Right,
		endsAt = Calendar.nextDay(ctx.now),
		now = Store.now,
		prefix = `{Raids.REWARDED} fresh ones in `,
		onDone = onNewDay,
		fit = true,
	})
end

-- Returns what to call when the parties change.
function Hall.new(left: Frame, right: Frame): () -> ()
	local boss = Raids.boss(Store.now())
	Boss.column(left, boss)
	local top = Kit.group(right, { Name = "Top", Size = UDim2.fromOffset(WIDE, 314) })
	local function draw()
		top:ClearAllChildren()
		rewardsLeft(top, function()
			task.defer(draw)
		end)
		local profile = Store.profile
		local power = Snapshot.teamPower(profile, Teams.active(profile).slots)
		for i, difficulty in Raids.DIFFICULTIES do
			card(top, i, difficulty, boss, power)
		end
	end
	draw()
	local refresh = lobbies(right)
	refresh()
	return refresh
end

return Hall
