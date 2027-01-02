--!strict
-- Who is in the guild, what they did this week, and what the leader and officers can do.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Design = require("./Design")
local Kit = require("../../UI")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Guilds = require(ReplicatedStorage.Shared.Data.Guilds)
local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)

local Theme = Kit.Theme

local Members = {}

local SIDE, GAP, ROW = 250, 12, 60
local ROLE = { LEADER = "Leader", OFFICER = "Officer", MEMBER = "Member" }

type Choice = {
	name: string,
	text: string,
	request: string,
	good: string, -- once it is done
	title: string?, -- with `ask`: asked first
	ask: string?,
	danger: boolean?,
}

local function seen(at: number): string
	local hours = (Store.now() - at) // 3600
	if hours < 2 then
		return "here now"
	elseif hours < 24 then
		return "here today"
	end
	return `{Text.plural(hours // 24, "day")} ago`
end

-- What can be done about a member, in a window.
local function manage(member: Protocol.GuildMember, leader: boolean)
	local choices: { Choice } = {}
	local function add(choice: Choice)
		table.insert(choices, choice)
	end
	if leader then
		local officer = member.role == "OFFICER"
		add({
			name = "Officer",
			text = if officer then "MAKE A MEMBER AGAIN" else "MAKE AN OFFICER",
			request = "Guild.officer",
			good = if officer then `{member.name} is a member again.` else `{member.name} is an officer now!`,
		})
		add({
			name = "Lead",
			text = "HAND OVER THE GUILD",
			request = "Guild.lead",
			good = `{member.name} leads the guild now.`,
			title = "HAND IT OVER?",
			ask = `{member.name} becomes the leader, and only they can give it back.`,
		})
	end
	add({
		name = "Remove",
		text = "REMOVE",
		request = "Guild.remove",
		good = `{member.name} is no longer in the guild.`,
		title = "REMOVE THEM?",
		ask = `{member.name} leaves the guild. Everything they have earned so far is paid to them.`,
		danger = true,
	})
	local window = Kit.window({ title = string.upper(member.name), size = Vector2.new(440, 84 + #choices * 64) })
	for i, choice in choices do
		Kit.button(window.body, {
			Name = choice.name,
			Position = UDim2.fromOffset(0, (i - 1) * 64),
			Size = UDim2.new(1, 0, 0, 54),
			text = choice.text,
			kind = if choice.danger then "danger" else "quiet",
			onPress = function(button)
				if
					choice.ask
					and not Kit.confirm({
						title = choice.title or "",
						text = choice.ask :: string,
						yes = "YES",
						danger = choice.danger,
					})
				then
					return
				end
				local result = Act.run(button, choice.request, { userId = member.userId }, { good = choice.good })
				if result.ok and not window.closed then
					window.close()
				end
			end,
		})
	end
end

local function number(line: Frame, name: string, icon: string, value: number, x: number)
	Kit.icon(line, icon, { Name = name .. "Icon", Position = UDim2.fromOffset(x, 12) })
	Kit.heading(line, Text.short(value), {
		Name = name,
		Position = UDim2.fromOffset(x + 36, 0),
		Size = UDim2.new(0, 64, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = if value > 0 then Theme.GOLD else Theme.MUTED,
		fit = true,
	})
end

local function memberRow(parent: Instance, member: Protocol.GuildMember, me: string, width: number): GuiObject
	local mine = member.userId == Players.LocalPlayer.UserId
	local line = Kit.panel(parent, {
		Name = "Member" .. member.userId,
		tone = if mine then "blue" else "raised",
		Size = UDim2.fromOffset(width, ROW),
	})
	Kit.portrait(
		line,
		member.unitId,
		{ Position = UDim2.fromOffset(6, 4), Size = UDim2.fromOffset(52, 52) },
		Kit.skin(member.skin)
	)
	Kit.heading(line, if mine then "You" else member.name, {
		raw = true,
		Name = "Who",
		Position = UDim2.fromOffset(68, 7),
		Size = UDim2.fromOffset(width - 68 - 290, 24),
		TextXAlignment = Enum.TextXAlignment.Left,
		fit = true,
	})
	if member.role ~= "MEMBER" then
		Kit.icon(line, if member.role == "LEADER" then "CROWN" else "STAR", {
			Name = "Role",
			Position = UDim2.fromOffset(66, 32),
			Size = UDim2.fromOffset(22, 22),
		})
	end
	local left = if member.role == "MEMBER" then 68 else 92
	Kit.body(line, `{ROLE[member.role]}, {seen(member.seenAt)}`, {
		Name = "Seen",
		Position = UDim2.fromOffset(left, 33),
		Size = UDim2.fromOffset(width - left - 290, 20),
		TextSize = Theme.NOTE,
		TextColor3 = Theme.MUTED,
		fit = true,
	})
	number(line, "Points", "CHEST", member.points, width - 278)
	if Store.flag("GUILD_BOSS") then
		number(line, "Damage", "RAID", member.damage, width - 172)
	end
	local may = me == "LEADER" and not mine or me == "OFFICER" and member.role == "MEMBER"
	if may then
		Kit.iconButton(line, "SETTINGS", {
			Name = "Manage",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, 0),
			onPress = function()
				manage(member, me == "LEADER")
			end,
		})
	end
	return line
end

local function requestRow(parent: Instance, request: Protocol.GuildRequest, width: number): GuiObject
	local line =
		Kit.panel(parent, { Name = "Request" .. request.userId, Size = UDim2.fromOffset(width, ROW), tone = "teal" })
	Kit.portrait(
		line,
		request.unitId,
		{ Position = UDim2.fromOffset(6, 4), Size = UDim2.fromOffset(52, 52) },
		Kit.skin(request.skin)
	)
	Kit.body(line, `{request.name} wants to join`, {
		Name = "Who",
		Position = UDim2.fromOffset(68, 0),
		Size = UDim2.new(1, -68 - 236, 1, 0),
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	for i, answer in { "YES", "NO" } do
		Kit.button(line, {
			Name = "Say" .. answer,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8 - (2 - i) * 112, 0.5, 0),
			Size = UDim2.fromOffset(102, 48),
			text = answer,
			kind = if answer == "YES" then "good" else "quiet",
			onPress = function(button)
				Act.run(button, "Guild.answer", { userId = request.userId, answer = answer })
			end,
		})
	end
	return line
end

function Members.new(page: Frame, size: Vector2, guild: Protocol.GuildView)
	local me = "MEMBER"
	for _, member in guild.members do
		if member.userId == Players.LocalPlayer.UserId then
			me = member.role
		end
	end
	local wide = size.X - SIDE - GAP
	local items: { any } = {}
	for _, request in guild.requests do
		table.insert(items, { request = request })
	end
	for _, member in guild.members do
		table.insert(items, { member = member })
	end
	Kit.grid(page, {
		Name = "People",
		Size = UDim2.fromOffset(wide, size.Y),
		cell = Vector2.new(wide - 24, ROW),
		gap = 6,
		columns = 1,
		items = items,
		render = function(parent, item)
			return if item.request
				then requestRow(parent, item.request, wide - 24)
				else memberRow(parent, item.member, me, wide - 24)
		end,
	})

	local side = Kit.panel(page, {
		Name = "Side",
		title = `{#guild.members} OF {Guilds.SIZE}`,
		Position = UDim2.fromOffset(wide + GAP, 0),
		Size = UDim2.fromOffset(SIDE, size.Y),
	})
	Kit.body(
		side,
		if guild.door == "OPEN"
			then "Anybody can join. Tell your friends the guild's name!"
			else "New players ask first. The leader and officers say yes or no.",
		{ Name = "DoorText", Position = UDim2.fromOffset(16, 44), Size = UDim2.new(1, -32, 0, 72), fit = true }
	)
	Kit.icon(side, "CHEST", { Position = UDim2.fromOffset(16, 126) })
	Kit.body(side, "points this week", {
		Name = "ChestText",
		Position = UDim2.fromOffset(56, 126),
		Size = UDim2.new(1, -70, 0, 32),
		TextYAlignment = Enum.TextYAlignment.Center,
		TextColor3 = Theme.MUTED,
	})
	if Store.flag("GUILD_BOSS") then
		Kit.icon(side, "RAID", { Position = UDim2.fromOffset(16, 164) })
		Kit.body(side, "boss damage this week", {
			Name = "BossText",
			Position = UDim2.fromOffset(56, 164),
			Size = UDim2.new(1, -70, 0, 32),
			TextYAlignment = Enum.TextYAlignment.Center,
			TextColor3 = Theme.MUTED,
			fit = true,
		})
	end
	if me == "LEADER" then
		Kit.button(side, {
			Name = "Edit",
			Position = UDim2.fromOffset(16, size.Y - 134),
			Size = UDim2.new(1, -32, 0, 54),
			text = "SETTINGS",
			icon = "SETTINGS",
			kind = "secondary",
			onPress = function()
				Design.open(guild)
			end,
		})
	end
	Kit.button(side, {
		Name = "Leave",
		Position = UDim2.fromOffset(16, size.Y - 70),
		Size = UDim2.new(1, -32, 0, 54),
		text = "LEAVE",
		kind = "danger",
		onPress = function(button)
			local last = #guild.members == 1
			if
				Kit.confirm({
					title = "LEAVE THE GUILD?",
					text = if last
						then "You are the last one here, so the guild closes for good."
						else "You are paid what you have earned. You can join another guild after 24 hours.",
					yes = "LEAVE",
					no = "STAY",
					danger = true,
				})
			then
				Act.claim(button, "Guild.leave")
			end
		end,
	})
end

return Members
