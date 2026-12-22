--!strict
-- A player's own battle against the raid boss, on the Battle screen
-- (Battle/Modes). It needn't be won: the damage counts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../../UI")
local Results = require("../Battle/Results")
local Router = require("../../App/Router")
local Text = require("../../App/Text")

local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)
local Raid = require(ReplicatedStorage.Shared.Meta.Domains.Raid)
local Raids = require(ReplicatedStorage.Shared.Data.Raids)

local Theme = Kit.Theme

local COUNT_UP = 0.9 -- seconds

local BattleMode = { tint = { 255, 210, 200 } }

function BattleMode.title(ticket: Protocol.BattleTicket): string
	return `VS {string.upper(ticket.mode.name)}`
end

function BattleMode.note(ticket: Protocol.BattleTicket): string?
	local mode: Raid.Mode = ticket.mode
	return `{string.upper(Raids.difficulties[mode.difficulty].name)}: {Raids.ROUNDS} ROUNDS, ALL DAMAGE COUNTS`
end

function BattleMode.leaveCost(): string?
	return "This team is then done for this raid, and its damage in this battle doesn't count."
end

function BattleMode.headline(won: boolean): string
	return if won then "BOSS DOWN!" else "GOOD HIT!"
end

function BattleMode.result(
	parent: Frame,
	ticket: Protocol.BattleTicket,
	data: any,
	x: number,
	y: number,
	width: number
): number
	local boss = Raids.bosses[ticket.teamB[1].defId]
	local panel = Kit.panel(parent, {
		Name = "Damage",
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(width, 158),
	})
	Kit.portrait(panel, boss.id, { Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(84, 84) })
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
		outline = 3,
		fit = true,
	})
	local bar = Kit.bar(panel, {
		Name = "Hp",
		Position = UDim2.fromOffset(14, 104),
		Size = UDim2.new(1, -28, 0, 28),
		value = math.min(ticket.mode.max, data.hp + data.damage),
		max = ticket.mode.max,
		tone = "red",
		text = "",
	})
	Kit.Motion.run(panel, "damage", COUNT_UP, "outQuad", function(a)
		label.Text = Text.number(math.round(data.damage * a))
	end, function()
		bar.set(data.hp, ticket.mode.max, `{Text.number(data.hp)} HP LEFT`)
	end)
	Kit.body(
		panel,
		if not data.counted
			then "The raid ended before this battle did, so its damage didn't count."
			elseif data.hp == 0 then `{boss.name} is down! See your reward on the raid page.`
			else "All of it came off the boss everyone is fighting.",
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
		{ name = "Raid", text = "TO THE RAID", main = true, icon = "RAID", onPress = Router.back },
	}
end

return BattleMode
