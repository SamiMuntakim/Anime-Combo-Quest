--!strict
-- A party getting ready: four spots, cheers, and one big button.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Boss = require("./Boss")
local Cheers = require("./Cheers")
local Kit = require("../../UI")
local Pay = require("./Pay")
local RaidNews = require("../../App/RaidNews")
local Router = require("../../App/Router")
local Text = require("../../App/Text")

local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)
local Raids = require(ReplicatedStorage.Shared.Data.Raids)

local Theme = Kit.Theme

local Lobby = {}

local WIDE = 576
local SPOT = Vector2.new(135, 244)

local function person(parent: Frame, member: Protocol.RaidMember, room: Protocol.RaidView, me: number)
	local mine, host = member.userId == me, member.userId == room.host
	local light = Kit.slant(parent, {
		tone = if member.ready then "green" else "violet",
		width = SPOT.X - 12,
		height = 92,
		lip = 0,
		halftone = true,
	}, { Name = "Light", Position = UDim2.fromOffset(6, 44), ZIndex = 1 })
	light.ImageTransparency = 0.1
	Kit.figure(parent, {
		unitId = member.unitId,
		skin = member.skin,
		Position = UDim2.fromOffset(SPOT.X / 2, 152),
		ZIndex = 2,
	})
	if host then
		Kit.icon(parent, "CROWN", { Name = "Host", Position = UDim2.fromOffset(6, 6), ZIndex = 3 })
	elseif room.host == me then
		Kit.iconButton(parent, "CLOSE", {
			Name = "Kick" .. member.userId,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -4, 0, 4),
			Size = UDim2.fromOffset(44, 44),
			ZIndex = 4,
			onPress = function(button)
				if
					Kit.confirm({
						title = "CLOSE THIS SPOT?",
						text = `{member.name} leaves your party and can't join this raid again.`,
						yes = "CLOSE IT",
						no = "KEEP",
						danger = true,
					})
				then
					Act.run(button, "Raid.kick", { userId = member.userId })
				end
			end,
		})
	end
	Kit.heading(parent, if mine then "YOU" else member.name, {
		Name = "Who",
		Position = UDim2.fromOffset(6, 162),
		Size = UDim2.new(1, -12, 0, 20),
		TextSize = Theme.SMALL,
		TextColor3 = if mine then Theme.GOLD else Theme.TEXT,
		ZIndex = 3,
		fit = true,
	})
	Kit.heading(parent, `POWER {Text.number(member.power)}`, {
		Name = "Power",
		Position = UDim2.fromOffset(6, 182),
		Size = UDim2.new(1, -12, 0, 18),
		TextSize = Theme.SMALL,
		TextColor3 = Theme.MUTED,
		ZIndex = 3,
		fit = true,
	})
	Kit.plate(parent, {
		Name = "State",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 204),
		width = SPOT.X - 14,
		height = 32,
		tone = if host then "gold" elseif member.ready then "green" else "quiet",
		text = if host then "HOST" elseif member.ready then "READY" else "NOT YET",
		textSize = Theme.SMALL,
		ZIndex = 3,
	})
end

-- The main button, for the host and for everyone else.
local function mainButton(parent: Frame, room: Protocol.RaidView, me: number)
	local host = room.host == me
	local ready, mine = 0, false
	for _, member in room.members do
		ready += if member.ready then 1 else 0
		mine = mine or (member.userId == me and member.ready)
	end
	local all = ready == #room.members
	local props: { [string]: any } = {
		Name = if host then "Start" else "Ready",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromScale(1, 1),
		Size = UDim2.fromOffset(330, 92),
		textSize = Theme.HEADING,
		kind = "primary",
		icon = if host then "PLAY" else "CHECK",
	}
	if host then
		props.text = if #room.members == 1 then "GO ALONE" else "START"
		props.note = if #room.members == 1
			then "Or wait for friends to join"
			elseif all then "Everyone is ready!"
			else `{ready} of {#room.members} are ready`
		props.enabled = all
		props.onDenied = function()
			Kit.toast(Text.error("NOT_ALL_READY"), "info")
		end
		props.onPress = function(button)
			Act.run(button, "Raid.start")
		end
	else
		props.text = if mine then "READY!" else "I'M READY"
		props.note = if mine then "Waiting for the host" else "Tap when your teams are set"
		props.kind = if mine then "good" else "primary"
		props.onPress = function(button)
			Act.run(button, "Raid.ready")
		end
	end
	Kit.focus(Kit.hero(parent, props).root)
end

local function facts(parent: Frame, room: Protocol.RaidView)
	local boss, difficulty = Raids.bosses[room.boss], Raids.difficulties[room.difficulty]
	local panel = Kit.panel(parent, {
		Name = "Facts",
		Position = UDim2.fromOffset(0, 256),
		Size = UDim2.fromOffset(WIDE, 48),
	})
	Kit.heading(panel, `BOSS HP {Text.number(Raids.pool(boss, difficulty, #room.members))}`, {
		Name = "BossHp",
		Position = UDim2.fromOffset(14, 15),
		Size = UDim2.fromOffset(170, 18),
		TextSize = Theme.SMALL,
		TextXAlignment = Enum.TextXAlignment.Left,
		fit = true,
	})
	Kit.heading(panel, "WIN UP TO", {
		Name = "UpTo",
		Position = UDim2.fromOffset(190, 15),
		Size = UDim2.fromOffset(84, 18),
		TextSize = Theme.SMALL,
		TextColor3 = Theme.MUTED,
		fit = true,
	})
	Pay.row(panel, Pay.best(boss, difficulty), 282, 11, 72)
end

-- Returns what to call when the room changes.
function Lobby.new(left: Frame, right: Frame, room: Protocol.RaidView): (room: Protocol.RaidView) -> ()
	local me = (Players.LocalPlayer :: Player).UserId
	Boss.column(left, Raids.bosses[room.boss])
	local spots: { Frame } = {}
	for i = 1, Raids.SIZE do
		spots[i] = Kit.group(right, {
			Name = "Spot" .. i,
			Position = UDim2.fromOffset((i - 1) * (SPOT.X + 12), 0),
			Size = UDim2.fromOffset(SPOT.X, SPOT.Y),
		})
	end
	local bottom = Kit.group(right, { Name = "Bottom", Size = UDim2.fromScale(1, 1) })
	Kit.heading(right, "SAY HI!", {
		Name = "SayHi",
		Position = UDim2.fromOffset(0, 326),
		Size = UDim2.fromOffset(90, 18),
		TextSize = Theme.SMALL,
		TextColor3 = Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	Cheers.row(right, { Position = UDim2.fromOffset(92, 312) })
	Kit.button(right, {
		Name = "Leave",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromOffset(104, 56),
		text = "LEAVE",
		textSize = Theme.SMALL,
		kind = "quiet",
		onPress = function(button)
			Act.run(button, "Raid.leave")
		end,
	})
	Kit.button(right, {
		Name = "MyTeams",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 112, 1, 0),
		Size = UDim2.fromOffset(126, 56),
		text = "MY TEAMS",
		textSize = Theme.SMALL,
		kind = "quiet",
		onPress = function()
			Router.open("Team")
		end,
	})

	local fresh = RaidNews.feed(room)
	local shown: { [number]: string } = {}
	local function update(now: Protocol.RaidView)
		for i, spot in spots do
			local member = now.members[i]
			local key = if member then `{member.userId} {member.ready} {now.host} {member.unitId}` else "open"
			if shown[i] == key then
				continue
			end
			local arrived = shown[i] == "open" and member ~= nil
			shown[i] = key
			spot:ClearAllChildren()
			local card = Kit.panel(spot, {
				Name = "Card",
				Size = UDim2.fromScale(1, 1),
				edge = if member and member.userId == me then Theme.GOLD else nil,
			})
			if member then
				person(card, member, now, me)
				if arrived then
					Kit.Motion.slide(card, 0, 40, 0.2)
				end
			else
				Kit.icon(card, "PLUS", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.new(0.5, 0, 0.5, -16),
					Size = UDim2.fromOffset(48, 48),
					ImageTransparency = 0.5,
				})
				Kit.body(card, "Open spot", {
					Name = "OpenSpot",
					Position = UDim2.new(0, 8, 0.5, 18),
					Size = UDim2.new(1, -16, 0, 24),
					TextColor3 = Theme.MUTED,
					TextXAlignment = Enum.TextXAlignment.Center,
				})
			end
		end
		for _, item in fresh(now) do
			for i, member in now.members do
				if item.kind == "CHEER" and member.userId == item.userId then
					Cheers.bubble(spots[i], item.value, UDim2.fromOffset(SPOT.X / 2, 26))
				end
			end
		end
		bottom:ClearAllChildren()
		facts(bottom, now)
		mainButton(bottom, now, me)
	end
	update(room)
	return update
end

return Lobby
