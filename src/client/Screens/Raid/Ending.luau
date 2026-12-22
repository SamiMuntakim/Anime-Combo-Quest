--!strict
-- After a raid: how it went, what everyone did for it, and the reward. Every
-- player gets a word of praise, and nobody is ranked.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Boss = require("./Boss")
local Cheers = require("./Cheers")
local Kit = require("../../UI")
local RaidNews = require("../../App/RaidNews")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Gear = require(ReplicatedStorage.Shared.Data.Gear)
local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)
local Raid = require(ReplicatedStorage.Shared.Meta.Domains.Raid)
local Raids = require(ReplicatedStorage.Shared.Data.Raids)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

local Ending = {}

local LEFT, WIDE = 372, 576
local PERSON = 58

type Praise = { text: string, tone: string }

-- One for each player. The best at something is named for it.
local function praises(members: { Protocol.RaidMember }): { Praise }
	local out: { Praise } = {}
	local function best(value: (Protocol.RaidMember) -> number): number
		local index, most = 0, 0
		for i, member in members do
			if not out[i] and value(member) > most then
				index, most = i, value(member)
			end
		end
		return index
	end
	local titles = {
		{ text = "BIGGEST HITTER", tone = "red", of = "damage" },
		{ text = "CHAIN STAR", tone = "violet", of = "best" },
		{ text = "NEVER STOPPED", tone = "blue", of = "battles" },
	}
	for _, title in if #members > 1 then titles else {} do
		local index = best(function(member)
			return (member :: any)[title.of]
		end)
		if index > 0 then
			out[index] = { text = title.text, tone = title.tone }
		end
	end
	if #members == 1 then
		out[1] = { text = "BRAVE SOLO", tone = "gold" }
	end
	for i, member in members do
		out[i] = out[i]
			or (
				if member.battles > 0
					then { text = "GREAT TEAMWORK", tone = "green" }
					else { text = "GOOD COMPANY", tone = "teal" }
			)
	end
	return out
end

local function person(parent: Frame, index: number, member: Protocol.RaidMember, praise: Praise, me: number): Frame
	local mine = member.userId == me
	local root = Kit.panel(parent, {
		Name = "Person" .. index,
		Position = UDim2.fromOffset(LEFT, 72 + (index - 1) * (PERSON + 6)),
		Size = UDim2.fromOffset(WIDE, PERSON),
		edge = if mine then Theme.GOLD else nil,
		ZIndex = 3,
	})
	local box = Instance.new("Frame")
	box.Name = "Face"
	box.BackgroundColor3 = Theme.elementTone(Units.byId[member.unitId].element).base
	box.BorderSizePixel = 0
	box.Position = UDim2.fromOffset(8, 7)
	box.Size = UDim2.fromOffset(44, 44)
	box.Parent = root
	Kit.portrait(box, member.unitId, { Size = UDim2.fromScale(1, 1) }, Kit.skin(member.skin))
	Kit.heading(root, if mine then "YOU" else member.name, {
		Name = "Who",
		Position = UDim2.fromOffset(64, 10),
		Size = UDim2.fromOffset(150, 20),
		TextSize = Theme.SMALL,
		TextColor3 = if mine then Theme.GOLD else Theme.TEXT,
		TextXAlignment = Enum.TextXAlignment.Left,
		fit = true,
	})
	Kit.body(root, if member.best > 0 then `Best chain: {member.best} hits` else "Was there for the team", {
		Name = "Chain",
		Position = UDim2.fromOffset(64, 30),
		Size = UDim2.fromOffset(160, 20),
		TextSize = Theme.NOTE,
		TextColor3 = Theme.MUTED,
		fit = true,
	})
	local plate = Kit.plate(root, {
		Name = "Praise",
		Position = UDim2.fromOffset(226, 11),
		width = 204,
		height = 36,
		tone = praise.tone,
		text = praise.text,
		textSize = Theme.SMALL,
	})
	Kit.Motion.slide(plate, 60, 0, 0.25 + index * 0.08)
	if member.battles == 0 then
		return root
	end
	Kit.heading(root, Text.number(member.damage), {
		Name = "Damage",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 8),
		Size = UDim2.fromOffset(120, 24),
		TextXAlignment = Enum.TextXAlignment.Right,
		fit = true,
	})
	Kit.heading(root, "DAMAGE", {
		Name = "Word",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 32),
		Size = UDim2.fromOffset(120, 16),
		TextSize = Theme.SMALL,
		TextColor3 = Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	return root
end

local function reward(parent: Frame, room: Protocol.RaidView, mine: Protocol.RaidMember)
	local data = room.reward
	local tier: Raids.TierDef? = nil
	for _, def in Raids.TIERS do
		tier = if data and def.id == data.tier then def else tier
	end
	local panel = Kit.panel(parent, {
		Name = "Reward",
		title = if tier then `YOUR REWARD: {string.upper(tier.name)}` else "YOUR REWARD",
		Position = UDim2.fromOffset(LEFT, 334),
		Size = UDim2.fromOffset(WIDE, 104),
		ZIndex = 3,
	})
	local function say(text: string)
		Kit.body(panel, text, {
			Name = "Say",
			Position = UDim2.fromOffset(18, 38),
			Size = UDim2.new(1, -36, 1, -46),
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
	end
	if mine.battles == 0 then
		say("You didn't fight in this one, so no reward was used up. Send a team next time!")
	elseif not data then
		say(if mine.fighting then "Finish your battle and your reward is ready." else "Counting your reward...")
	elseif not data.rewarded then
		say(`You already earned your {Raids.REWARDED} rewards today. Thank you for helping!`)
	else
		local entries = Kit.grantedEntries(data.granted, Store.profile.gear)
		local pitch = math.min(100, (WIDE - 24) / math.max(1, #entries))
		for i, entry in entries do
			local spot = Kit.group(panel, {
				Name = "Got" .. i,
				Position = UDim2.fromOffset(12 + (i - 1) * pitch, 34),
				Size = UDim2.fromOffset(pitch - 6, 64),
			})
			local special = entry.kind ~= "resource"
			local icon = "CROWN"
			if entry.kind == "resource" then
				icon = entry.id
			elseif entry.kind == "gear" then
				icon = Gear.byId[entry.id].slot
			end
			Kit.icon(spot, icon, {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0),
				Size = UDim2.fromOffset(36, 36),
			})
			Kit.heading(spot, if special then entry.name else `+{Text.number(entry.amount)}`, {
				Name = "Amount",
				Position = UDim2.fromOffset(0, 38),
				Size = UDim2.new(1, 0, 0, 20),
				TextSize = Theme.SMALL,
				TextColor3 = if special then Theme.GOLD else Theme.TEXT,
				fit = true,
			})
			Kit.Motion.slide(spot, 0, 20, 0.2 + i * 0.05)
		end
	end
end

local function headline(root: Frame, room: Protocol.RaidView)
	local boss = Raids.bosses[room.boss]
	local figure = Boss.stand(root, boss, 184, 408)
	if room.won then
		figure:setStance("KO", 1)
		Kit.Sound.play("launch")
	end
	local title = Kit.heading(root, if room.won then "VICTORY!" else "SO CLOSE!", {
		Name = "Title",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(184, 104),
		Size = UDim2.fromOffset(340, 64),
		TextSize = Theme.HUGE,
		TextColor3 = if room.won then Theme.GOLD else Theme.TEXT,
		outline = 4,
		ZIndex = 6,
		fit = true,
	})
	Kit.Motion.pop(title, 1.8, 0.3)
	local left = math.ceil(room.hp / math.max(1, room.max) * 100)
	Kit.body(
		root,
		if room.won
			then `{boss.name} is down! {if #room.members > 1 then "What a team." else "All by yourself!"}`
			else `{boss.name} got away with only {left}% HP left. One more try?`,
		{
			Name = "Story",
			Position = UDim2.fromOffset(16, 434),
			Size = UDim2.fromOffset(336, 44),
			TextSize = 20,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			ZIndex = 4,
			fit = true,
		}
	)
end

-- Returns what to call when the room changes.
function Ending.new(root: Frame, room: Protocol.RaidView): (room: Protocol.RaidView) -> ()
	local me = (Players.LocalPlayer :: Player).UserId
	headline(root, room)
	Cheers.row(root, { Position = UDim2.fromOffset(32, 482), ZIndex = 4 })
	local people = Kit.group(root, { Name = "People", Size = UDim2.fromScale(1, 1), ZIndex = 3 })
	local bottom = Kit.group(root, { Name = "Bottom", Size = UDim2.fromScale(1, 1), ZIndex = 3 })
	local pays = Raid.rewardsLeft(Store.profile, Store.ctx())
	Kit.focus(Kit.hero(root, {
		Name = "Next",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromOffset(948, 530),
		Size = UDim2.fromOffset(330, 84),
		kind = "primary",
		text = "NEXT RAID",
		textSize = Theme.HEADING,
		note = if pays > 0 then `{Text.plural(pays, "reward")} left today` else "Help a friend win",
		icon = "RAID",
		ZIndex = 5,
		onPress = function(button)
			Act.run(button, "Raid.leave")
		end,
	}).root)

	local fresh = RaidNews.feed(room)
	local cards: { Frame } = {}
	local drawn, rewarded = "", ""
	local function update(now: Protocol.RaidView)
		local key, mine = "", now.members[1]
		for _, member in now.members do
			key ..= `{member.damage} {member.battles} `
			mine = if member.userId == me then member else mine
		end
		if key ~= drawn then
			drawn = key
			people:ClearAllChildren()
			local words = praises(now.members)
			for i, member in now.members do
				cards[i] = person(people, i, member, words[i], me)
			end
		end
		local state = `{now.reward ~= nil} {mine.fighting} {mine.battles}`
		if state ~= rewarded then
			rewarded = state
			bottom:ClearAllChildren()
			reward(bottom, now, mine)
		end
		for _, item in fresh(now) do
			for i, member in now.members do
				if item.kind == "CHEER" and member.userId == item.userId then
					Cheers.bubble(cards[i], item.value, UDim2.new(0, 30, 0.5, 0))
				end
			end
		end
	end
	update(room)
	return update
end

return Ending
