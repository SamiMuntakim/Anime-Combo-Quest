--!strict
-- This week: the chest on the left, the boss on the right.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../../UI")
local Router = require("../../App/Router")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Calendar = require(ReplicatedStorage.Shared.Meta.Calendar)
local Guild = require(ReplicatedStorage.Shared.Meta.Domains.Guild)
local Guilds = require(ReplicatedStorage.Shared.Data.Guilds)
local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)

local Theme = Kit.Theme

local Week = {}

local GAP, EDGE = 12, 14
local CELL = Vector2.new(82, 118)
local SOURCES: { { id: string, icon: string, text: string, flag: string? } } = {
	{ id = "QUEST", icon = "QUESTS", text = "Daily quests" },
	{ id = "TRACK", icon = "STAR", text = "The daily track" },
	{ id = "RAID", icon = "RAID", text = "Raids", flag = "RAIDS" },
	{ id = "ARENA", icon = "ARENA", text = "Arena battles", flag = "ARENA" },
}

-- The five rewards in a row, with what it takes to get there.
local function tiers(
	parent: Frame,
	list: { Guilds.Tier },
	reached: number,
	y: number,
	kind: string,
	label: (i: number) -> string
)
	local week = Calendar.week(Store.now())
	for i, tier in list do
		local open = reached >= tier.need
		local taken = Store.profile.guild.claimed[`{week}:{kind}:{i}`] == true
		local cell = Kit.panel(parent, {
			Name = `{kind}{i}`,
			tone = if taken then "quiet" elseif open then "green" else "raised",
			Position = UDim2.fromOffset(EDGE + (i - 1) * (CELL.X + 6), y),
			Size = UDim2.fromOffset(CELL.X, CELL.Y),
		})
		Kit.heading(cell, label(i), {
			Name = "Need",
			Position = UDim2.fromOffset(4, 6),
			Size = UDim2.new(1, -8, 0, 20),
			TextSize = Theme.SMALL,
			TextColor3 = if open then Theme.TEXT else Theme.MUTED,
			fit = true,
		})
		if taken then
			Kit.icon(cell, "CHECK", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.6),
				Size = UDim2.fromOffset(48, 48),
			})
			continue
		end
		local entries = Kit.rewardEntries({ resources = tier.reward.resources })
		for at, entry in entries do
			local line = 30 + (at - 1) * 27
			Kit.icon(
				cell,
				entry.id,
				{ Position = UDim2.fromOffset(6, line), Size = UDim2.fromOffset(24, 24), ZIndex = 2 }
			)
			Kit.heading(cell, Text.short(entry.amount), {
				Name = "Amount" .. at,
				Position = UDim2.fromOffset(32, line + 1),
				Size = UDim2.new(1, -36, 0, 22),
				TextSize = Theme.SMALL,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 2,
				fit = true,
			})
		end
		if tier.reward.cosmetics and not Store.profile.cosmetics[tier.reward.cosmetics[1]] then
			Kit.icon(cell, "CROWN", {
				Name = "Title",
				Position = UDim2.fromOffset(6, 30 + #entries * 27),
				Size = UDim2.fromOffset(24, 24),
				ZIndex = 2,
			})
			Kit.heading(cell, "TITLE", {
				Name = "TitleText",
				Position = UDim2.fromOffset(32, 31 + #entries * 27),
				Size = UDim2.new(1, -36, 0, 22),
				TextSize = Theme.SMALL,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 2,
				fit = true,
			})
		end
	end
end

local function clock(parent: Frame)
	Kit.countdown(parent, {
		Name = "Ends",
		Position = UDim2.new(1, -190, 0, 14),
		Size = UDim2.fromOffset(176, 20),
		endsAt = Calendar.nextWeek(Store.now()),
		now = Store.now,
		prefix = "New in ",
		TextColor3 = Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Right,
		fit = true,
	})
end

local function chest(panel: Frame, points: number)
	clock(panel)
	local goal = Guilds.CHEST[#Guilds.CHEST].need
	for _, tier in Guilds.CHEST do
		if points < tier.need then
			goal = tier.need
			break
		end
	end
	Kit.bar(panel, {
		Name = "Points",
		Position = UDim2.fromOffset(EDGE, 46),
		Size = UDim2.new(1, -2 * EDGE, 0, 30),
		value = points,
		max = goal,
		tone = "green",
		text = `{Text.number(points)} / {Text.number(goal)} POINTS`,
	})
	tiers(panel, Guilds.CHEST, points, 84, "CHEST", function(i)
		return Text.number(Guilds.CHEST[i].need)
	end)
	local guild = Store.profile.guild
	local work = guild.weeks[tostring(Calendar.week(Store.now()))]
	local own = if work then work.points else 0
	local enough = own >= Guilds.OWN_POINTS
	Kit.bar(panel, {
		Name = "Own",
		Position = UDim2.fromOffset(EDGE, 212),
		Size = UDim2.new(1, -2 * EDGE, 0, 28),
		value = math.min(own, Guilds.OWN_POINTS),
		max = Guilds.OWN_POINTS,
		tone = "blue",
		text = if enough
			then `YOU EARNED {Text.number(own)}: THE CHEST IS YOURS TOO`
			else `EARN {Guilds.OWN_POINTS} YOURSELF TO OPEN IT: {own} / {Guilds.OWN_POINTS}`,
	})
	local today = if guild.day == Calendar.day(Store.now()) then guild.today else {}
	local wide = (panel.Size.X.Offset - 2 * EDGE - 8) / 2
	local i = 0
	for _, source in SOURCES do
		if source.flag and not Store.flag(source.flag) then
			continue
		end
		local rule = (Guilds.POINTS :: any)[source.id]
		local times = math.min(today[source.id] or 0, rule.most)
		local box = Kit.panel(panel, {
			Name = "Earn" .. source.id,
			tone = "raised",
			Position = UDim2.fromOffset(EDGE + i % 2 * (wide + 8), 250 + i // 2 * 70),
			Size = UDim2.fromOffset(wide, 64),
		})
		i += 1
		Kit.icon(box, source.icon, { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(48, 48) })
		Kit.body(box, source.text, {
			Name = "What",
			Position = UDim2.fromOffset(64, 9),
			Size = UDim2.new(1, -72, 0, 22),
			fit = true,
		})
		Kit.heading(box, `+{rule.points} EACH, {times}/{rule.most} TODAY`, {
			Name = "Today",
			Position = UDim2.fromOffset(64, 34),
			Size = UDim2.new(1, -72, 0, 20),
			TextSize = Theme.SMALL,
			TextColor3 = if times >= rule.most then Theme.GOOD else Theme.MUTED,
			TextXAlignment = Enum.TextXAlignment.Left,
			fit = true,
		})
	end
end

local function boss(panel: Frame, damage: number)
	local week = Calendar.week(Store.now())
	local def, state = Guilds.boss(week), Guilds.bossState(damage)
	clock(panel)
	local stage = Kit.panel(panel, {
		Name = "Stage",
		tone = "raised",
		Position = UDim2.fromOffset(EDGE, 46),
		Size = UDim2.fromOffset(150, 158),
	})
	Kit.portrait(stage, def.id, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(136, 136),
		ZIndex = 2,
	})
	local x = EDGE + 162
	Kit.heading(panel, string.upper(def.name), {
		Name = "BossName",
		Position = UDim2.fromOffset(x, 46),
		Size = UDim2.new(1, -x - EDGE, 0, 28),
		TextXAlignment = Enum.TextXAlignment.Left,
		fit = true,
	})
	local last = state.level == #Guilds.BOSS
	Kit.bar(panel, {
		Name = "Hp",
		Position = UDim2.fromOffset(x, 80),
		Size = UDim2.new(1, -x - EDGE, 0, 30),
		value = state.hp,
		max = state.max,
		tone = "red",
		text = if last
			then `ALL DOWN! {Text.short(damage)} DAMAGE`
			else `LEVEL {state.level + 1}: {Text.short(state.hp)} HP`,
	})
	Kit.explained(panel, def.tip, {
		Name = "Tip",
		Position = UDim2.fromOffset(x, 116),
		Size = UDim2.new(1, -x - EDGE, 0, 86),
		TextColor3 = Theme.MUTED,
		fit = true,
	})
	tiers(panel, Guilds.BOSS, damage, 212, "BOSS", function(i)
		return `LEVEL {i}`
	end)
	local guild = Store.profile.guild
	local work = guild.weeks[tostring(week)]
	local attacks = if work then work.attacks else 0
	local ready = Guild.canAttack(Store.profile, Store.ctx())
	Kit.body(
		panel,
		if attacks >= Guilds.ATTACKS_NEEDED
			then `{attacks} attacks this week. Every level your guild beats pays you too.`
			else `{attacks} of {Guilds.ATTACKS_NEEDED} attacks. After that, every level your guild beats pays you too.`,
		{
			Name = "Attacks",
			Position = UDim2.fromOffset(EDGE, 336),
			Size = UDim2.new(1, -2 * EDGE - 222, 0, 58),
			TextSize = Theme.NOTE,
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		}
	)
	Kit.button(panel, {
		Name = "Attack",
		Position = UDim2.new(1, -EDGE - 210, 0, 336),
		Size = UDim2.fromOffset(210, 58),
		text = if guild.battle then "GO ON" elseif ready then "ATTACK" else "TOMORROW",
		icon = if ready then "WEAPON" else "CLOCK",
		kind = "primary",
		enabled = ready,
		onDenied = function()
			Kit.toast(Text.error("GUILD_ATTACKED"), "info")
		end,
		onPress = function()
			Router.open("Battle", { stageId = "guild-boss" })
		end,
	})
end

function Week.new(page: Frame, size: Vector2, guild: Protocol.GuildView)
	local points, damage, week = 0, 0, Calendar.week(Store.now())
	for _, of in guild.progress.weeks do
		if of.week == week then
			points, damage = of.points, of.damage
		end
	end
	local both = Store.flag("GUILD_BOSS")
	local wide = (size.X - GAP) / 2
	local left = Kit.panel(page, {
		Name = "Chest",
		title = "WEEKLY CHEST",
		Position = UDim2.fromOffset(if both then 0 else (size.X - wide) / 2, 0),
		Size = UDim2.fromOffset(wide, size.Y),
	})
	chest(left, points)
	if both then
		boss(
			Kit.panel(page, {
				Name = "Boss",
				title = "GUILD BOSS",
				Position = UDim2.fromOffset(wide + GAP, 0),
				Size = UDim2.fromOffset(wide, size.Y),
			}),
			damage
		)
	end
end

return Week
