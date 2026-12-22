--!strict
-- The player's own standing, always on the left of the Arena: badge, rating,
-- today's tickets and the weekly bonus.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Badge = require("./Badge")
local BattleMode = require("./BattleMode")
local Kit = require("../../UI")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Arena = require(ReplicatedStorage.Shared.Meta.Domains.Arena)
local Calendar = require(ReplicatedStorage.Shared.Meta.Calendar)
local Data = require(ReplicatedStorage.Shared.Data.Arena)

local Theme = Kit.Theme

local Rank = {}

Rank.WIDTH = 252

-- `onNewDay` runs when the tickets come back while the player is looking.
function Rank.draw(parent: Frame, onNewDay: () -> ())
	parent:ClearAllChildren()
	local profile, ctx = Store.profile, Store.ctx()
	local arena = profile.arena
	local index = Data.tier(arena.rating)
	local tier = Data.TIERS[index]

	local card = Kit.panel(parent, { Name = "Rank", Size = UDim2.fromOffset(Rank.WIDTH, 256) })
	local light = Kit.slant(card, {
		tone = tier.tone,
		width = 232,
		height = 92,
		lip = 0,
		halftone = true,
	}, { Name = "Light", Position = UDim2.fromOffset(10, 34), ZIndex = 1 })
	light.ImageTransparency = 0.25
	local badge = Badge.new(card, index, 160, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(126, 82),
		ZIndex = 2,
	})
	Kit.Motion.loop(badge, function(t)
		badge.Position = UDim2.fromOffset(126, 82 + math.round(math.sin(t * 1.6) * 1.5) * 2)
	end)
	Kit.heading(card, string.upper(tier.name), {
		Name = "Tier",
		Position = UDim2.fromOffset(10, 156),
		Size = UDim2.new(1, -20, 0, 28),
		TextSize = Theme.HEADING,
		TextColor3 = Theme.tone(tier.tone).light,
		outline = 3,
		ZIndex = 3,
		fit = true,
	})
	Kit.heading(card, `RATING {Text.number(arena.rating)}`, {
		Name = "Rating",
		Position = UDim2.fromOffset(10, 188),
		Size = UDim2.new(1, -20, 0, 22),
		ZIndex = 3,
		fit = true,
	})
	local value, most, text = BattleMode.climb(arena.rating)
	Kit.bar(card, {
		Name = "Climb",
		Position = UDim2.fromOffset(14, 216),
		Size = UDim2.new(1, -28, 0, 26),
		value = value,
		max = most,
		text = text,
	})

	local left = Arena.ticketsLeft(profile, ctx)
	local tickets = Kit.panel(parent, {
		Name = "Tickets",
		Position = UDim2.fromOffset(0, 264),
		Size = UDim2.fromOffset(Rank.WIDTH, 92),
	})
	Kit.heading(tickets, `{Text.plural(left, "TICKET", "TICKETS")} LEFT`, {
		Name = "Left",
		Position = UDim2.fromOffset(14, 10),
		Size = UDim2.new(1, -28, 0, 18),
		TextSize = Theme.SMALL,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	for i = 1, Data.TICKETS do
		Badge.ticket(tickets, i <= left, { Position = UDim2.fromOffset(14 + (i - 1) * 45, 34) })
	end
	Kit.countdown(tickets, {
		Name = "Refill",
		Position = UDim2.fromOffset(14, 66),
		Size = UDim2.new(1, -28, 0, 16),
		TextColor3 = Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Left,
		endsAt = Calendar.nextDay(ctx.now),
		now = Store.now,
		prefix = `{Data.TICKETS} fresh ones in `,
		onDone = onNewDay,
		fit = true,
	})

	local wins = math.min(Arena.weeklyWins(profile), Data.WEEKLY_WINS)
	local done = wins == Data.WEEKLY_WINS
	local week = Kit.panel(parent, {
		Name = "Week",
		Position = UDim2.fromOffset(0, 364),
		Size = UDim2.fromOffset(Rank.WIDTH, 92),
		edge = if done then Theme.GOOD else nil,
	})
	Kit.heading(week, if done then "WEEKLY BONUS: DONE!" else `WIN {Data.WEEKLY_WINS} FIGHTS THIS WEEK`, {
		Name = "Goal",
		Position = UDim2.fromOffset(14, 10),
		Size = UDim2.new(1, -28, 0, 18),
		TextSize = Theme.SMALL,
		TextColor3 = if done then Theme.GOOD else Theme.TEXT,
		TextXAlignment = Enum.TextXAlignment.Left,
		fit = true,
	})
	Kit.bar(week, {
		Name = "Wins",
		Position = UDim2.fromOffset(14, 32),
		Size = UDim2.new(1, -28, 0, 22),
		value = wins,
		max = Data.WEEKLY_WINS,
		tone = "green",
		text = `{wins} / {Data.WEEKLY_WINS}`,
	})
	local x = 12
	for _, entry in Kit.rewardEntries(Data.WEEKLY_REWARD) do
		Kit.icon(week, entry.id, { Position = UDim2.fromOffset(x, 58), Size = UDim2.fromOffset(24, 24) })
		Kit.heading(week, `{entry.amount} {string.upper(entry.name)}`, {
			Name = "Bonus" .. entry.id,
			Position = UDim2.fromOffset(x + 27, 61),
			Size = UDim2.fromOffset(86, 18),
			TextSize = Theme.SMALL,
			TextXAlignment = Enum.TextXAlignment.Left,
			fit = true,
		})
		x += 112
	end
end

return Rank
