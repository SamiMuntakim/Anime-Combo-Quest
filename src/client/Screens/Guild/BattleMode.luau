--!strict
-- The day's attack on the guild boss, on the Battle screen (Battle/Modes). It can't be
-- won: the damage counts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../../UI")
local Results = require("../Battle/Results")
local Router = require("../../App/Router")
local Text = require("../../App/Text")

local Guilds = require(ReplicatedStorage.Shared.Data.Guilds)
local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)
local Raids = require(ReplicatedStorage.Shared.Data.Raids)

local Theme = Kit.Theme

local COUNT_UP = 0.9 -- seconds

local BattleMode = { tint = { 205, 225, 255 } }

function BattleMode.title(ticket: Protocol.BattleTicket): string
	return `VS {string.upper(ticket.mode.name)}`
end

function BattleMode.note(): string?
	return `{Raids.ROUNDS} ROUNDS, ALL DAMAGE COUNTS FOR YOUR GUILD`
end

function BattleMode.leaveCost(): string?
	return "Today's attack is then used up, and its damage doesn't count."
end

function BattleMode.headline(): string
	return "GOOD HIT!"
end

function BattleMode.result(
	parent: Frame,
	ticket: Protocol.BattleTicket,
	data: any,
	x: number,
	y: number,
	width: number
): number
	local panel = Kit.panel(parent, {
		Name = "Damage",
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(width, 158),
	})
	Kit.portrait(panel, ticket.teamB[1].defId, { Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(84, 84) })
	Kit.heading(panel, "YOUR DAMAGE", {
		Name = "What",
		Position = UDim2.fromOffset(116, 14),
		Size = UDim2.fromOffset(200, 18),
		TextSize = Theme.SMALL,
		TextColor3 = Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local label = Kit.heading(panel, "0", {
		Name = "Value",
		Position = UDim2.fromOffset(114, 36),
		Size = UDim2.new(1, -130, 0, 50),
		TextSize = Theme.TITLE,
		TextColor3 = Theme.GOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
		fit = true,
	})
	local before, after = Guilds.bossState(data.before), Guilds.bossState(data.after)
	local function words(state: Guilds.BossState): string
		return if state.hp == 0
			then "ALL FIVE LEVELS DOWN"
			else `LEVEL {state.level + 1}: {Text.number(state.hp)} HP LEFT`
	end
	local bar = Kit.bar(panel, {
		Name = "Hp",
		Position = UDim2.fromOffset(14, 104),
		Size = UDim2.new(1, -28, 0, 28),
		value = before.hp,
		max = before.max,
		tone = "red",
		text = "",
	})
	Kit.Motion.run(panel, "damage", COUNT_UP, "outQuad", function(a)
		label.Text = Text.number(math.round(data.damage * a))
	end, function()
		bar.set(after.hp, after.max, words(after))
	end)
	Kit.body(
		panel,
		if after.level > before.level
			then `That brought level {after.level} down! Your guild has a reward waiting.`
			else "All of it came off the boss your whole guild is fighting.",
		{
			Name = "Story",
			Position = UDim2.fromOffset(16, 134),
			Size = UDim2.new(1, -32, 0, 20),
			TextSize = Theme.NOTE,
			TextColor3 = Theme.MUTED,
			fit = true,
		}
	)
	return 158
end

function BattleMode.choices(): { Results.Choice }
	return {
		{ name = "Guild", text = "TO THE GUILD", main = true, icon = "GUILD", onPress = Router.back },
	}
end

return BattleMode
