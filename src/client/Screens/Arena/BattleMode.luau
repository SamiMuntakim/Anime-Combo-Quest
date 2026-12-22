--!strict
-- Arena battles on the Battle screen (Battle/Modes): ranked, revenge, friendly
-- ones and replays.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Badge = require("./Badge")
local Kit = require("../../UI")
local Results = require("../Battle/Results")
local Router = require("../../App/Router")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Arena = require(ReplicatedStorage.Shared.Meta.Domains.Arena)
local Data = require(ReplicatedStorage.Shared.Data.Arena)
local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)

local Theme = Kit.Theme

local COUNT_UP = 0.9 -- seconds the rating takes to its new value

local BattleMode = { tint = { 255, 255, 255 } }

function BattleMode.title(ticket: Protocol.BattleTicket): string
	return `VS {string.upper(ticket.mode.name)}`
end

function BattleMode.note(ticket: Protocol.BattleTicket): string?
	local mode: Arena.Mode = ticket.mode
	if mode.kind == "REPLAY" then
		return "REPLAY"
	elseif mode.kind == "SPAR" then
		return "FRIENDLY FIGHT"
	end
	local fair = if mode.lift.A > 0 then "   YOUR TEAM GETS A BOOST" else ""
	return `WIN +{mode.win}   LOSE -{mode.loss}{fair}`
end

function BattleMode.leaveCost(ticket: Protocol.BattleTicket): string?
	local mode: Arena.Mode = ticket.mode
	return if mode.loss then `Leaving counts as a loss: your rating goes down by up to {mode.loss}.` else nil
end

-- The next tier as a bar: how far `rating` is between two of them.
function BattleMode.climb(rating: number): (number, number, string)
	local at = Data.tier(rating)
	local nextTier = Data.TIERS[at + 1]
	if not nextTier then
		return 1, 1, "TOP TIER!"
	end
	local from = math.max(Data.TIERS[at].from, Data.FLOOR)
	return rating - from, nextTier.from - from, `{nextTier.from - rating} TO {string.upper(nextTier.name)}`
end

function BattleMode.result(
	parent: Frame,
	_ticket: Protocol.BattleTicket,
	data: any,
	x: number,
	y: number,
	width: number
): number
	local panel = Kit.panel(parent, {
		Name = "Rating",
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(width, if data.change then 134 else 76),
	})
	if not data.change then
		Kit.icon(panel, "HEART", { Position = UDim2.fromOffset(16, 14), Size = UDim2.fromOffset(48, 48) })
		Kit.body(panel, "A friendly fight. No ticket used, and your rating stays the same.", {
			Position = UDim2.fromOffset(78, 8),
			Size = UDim2.new(1, -94, 1, -16),
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
		return 76
	end

	local rose, fell = data.tier > data.tierBefore, data.tier < data.tierBefore
	local badge = Badge.new(panel, data.tier, 120, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(74, 67),
	})
	local change = Kit.heading(panel, if data.change >= 0 then `+{data.change}` else tostring(data.change), {
		Name = "Change",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -18, 0, 8),
		Size = UDim2.fromOffset(130, 48),
		TextSize = Theme.TITLE,
		TextColor3 = if data.change >= 0 then Theme.GOOD else Theme.BAD,
		TextXAlignment = Enum.TextXAlignment.Right,
		outline = 3,
		fit = true,
	})
	Kit.heading(panel, if rose then "NEW TIER!" elseif fell then "TIER" else "RATING", {
		Name = "What",
		Position = UDim2.fromOffset(148, 12),
		Size = UDim2.fromOffset(200, 18),
		TextSize = Theme.SMALL,
		TextColor3 = if rose then Theme.GOLD else Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local rating = Kit.heading(panel, "", {
		Name = "Value",
		Position = UDim2.fromOffset(148, 32),
		Size = UDim2.fromOffset(220, 36),
		TextSize = Theme.HEADING,
		TextXAlignment = Enum.TextXAlignment.Left,
		outline = 3,
		fit = true,
	})
	local name = string.upper(Data.TIERS[data.tier].name)
	local before = data.rating - data.change
	local value, most, text = BattleMode.climb(before)
	local bar = Kit.bar(panel, {
		Name = "Climb",
		Position = UDim2.fromOffset(146, 72),
		Size = UDim2.fromOffset(width - 164, 26),
		value = value,
		max = most,
		text = text,
	})
	Kit.Motion.run(panel, "rating", COUNT_UP, "outQuad", function(a)
		local now = math.round(before + data.change * a)
		rating.Text = `{Text.number(now)}  {name}`
	end, function()
		bar.set(BattleMode.climb(data.rating))
		if rose then
			Kit.Motion.pop(badge, 1.8, 0.35)
			Kit.Sound.play("launch")
		end
	end)
	Kit.Motion.slide(change, 40, 0, 0.3)

	local wins = Arena.weeklyWins(Store.profile)
	Kit.body(
		panel,
		if data.weekly
			then `{Data.WEEKLY_WINS} wins this week! Your bonus is below.`
			elseif wins < Data.WEEKLY_WINS then `Weekly bonus: {wins} of {Data.WEEKLY_WINS} wins`
			else "Weekly bonus: done!",
		{
			Name = "Weekly",
			Position = UDim2.fromOffset(148, 102),
			Size = UDim2.fromOffset(width - 164, 22),
			TextSize = Theme.NOTE,
			TextColor3 = if data.weekly then Theme.GOLD else Theme.MUTED,
			fit = true,
		}
	)
	return 134
end

function BattleMode.choices(
	ticket: Protocol.BattleTicket,
	_data: any,
	again: (stageId: string) -> ()
): { Results.Choice }
	local mode: Arena.Mode = ticket.mode
	local home: Results.Choice = { name = "Home", text = "HOME", width = 92, onPress = Router.home }
	if mode.kind == "REPLAY" or mode.kind == "SPAR" then
		return {
			{
				name = "Again",
				text = if mode.kind == "SPAR" then "AGAIN" else "WATCH AGAIN",
				main = true,
				icon = "PLAY",
				onPress = function()
					again(ticket.stageId)
				end,
			},
			{ name = "Back", text = "BACK", onPress = Router.back },
			home,
		}
	end
	local tickets = Arena.ticketsLeft(Store.profile, Store.ctx())
	return {
		{
			name = "Arena",
			text = if tickets > 0 then "NEXT RIVAL" else "TO THE ARENA",
			note = if tickets > 0 then `{Text.plural(tickets, "ticket")} left` else "New tickets tomorrow",
			main = true,
			onPress = Router.back,
		},
		{
			name = "Team",
			text = "TEAM",
			width = 92,
			onPress = function()
				Router.replace("Team")
			end,
		},
		home,
	}
end

-- "arena-replay-<record id>"
function BattleMode.tape(stageId: string): { ticket: Protocol.BattleTicket, inputs: { any }, text: string }?
	local id = string.match(stageId, "^arena%-replay%-(.+)$")
	local record = if id then Arena.record(Store.profile, id) else nil
	local tape = if record then Arena.tape(record) else nil
	if not record or not tape then
		return nil
	end
	return {
		ticket = tape.ticket,
		inputs = tape.inputs,
		text = if record.won then "You won this one!" else `{record.rival.name} won this one.`,
	}
end

return BattleMode
