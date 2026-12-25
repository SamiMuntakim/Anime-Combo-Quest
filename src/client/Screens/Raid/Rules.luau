--!strict
-- How raids work, in a few short lines, and what each boss drops.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../../UI")

local Gear = require(ReplicatedStorage.Shared.Data.Gear)
local Raids = require(ReplicatedStorage.Shared.Data.Raids)

local Theme = Kit.Theme

local Rules = {}

local LINES: { { icon: string, text: string } } = {
	{
		icon = "TEAM",
		text = `Up to {Raids.SIZE} players fight one boss together. Everyone plays their own battle, and all the damage comes off the same HP bar.`,
	},
	{
		icon = "SWAP",
		text = `You have {Raids.SECONDS // 60} minutes. When a battle ends, send your next team. Each unit fights once per raid, so a big collection helps!`,
	},
	{
		icon = "CHEST",
		text = `{Raids.REWARDED} raids pay a reward each day. Everyone who fights gets most of it, and more if the boss falls. After that you can still help friends.`,
	},
	{
		icon = "HEART",
		text = "Lost your connection? Come back and your battle is still there. If the server closes, the raid doesn't use up a reward.",
	},
}

function Rules.open()
	local window = Kit.window({ title = "HOW RAIDS WORK", tone = "red", size = Vector2.new(680, 460) })
	local pitch = 66
	for i, line in LINES do
		local y = (i - 1) * pitch
		Kit.icon(
			window.body,
			line.icon,
			{ Position = UDim2.fromOffset(4, y + pitch / 2 - 27), Size = UDim2.fromOffset(48, 48) }
		)
		Kit.body(window.body, line.text, {
			Name = "Rule" .. i,
			Position = UDim2.fromOffset(68, y),
			Size = UDim2.new(1, -76, 0, pitch - 6),
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
	end
	local wide = (window.size.X - 16) / #Raids.BOSSES
	for i, boss in Raids.BOSSES do
		local card = Kit.panel(window.body, {
			Name = "Boss" .. i,
			tone = "raised",
			Position = UDim2.fromOffset((i - 1) * (wide + 8), #LINES * pitch + 4),
			Size = UDim2.fromOffset(wide, 84),
		})
		Kit.portrait(card, boss.id, { Position = UDim2.fromOffset(8, 10), Size = UDim2.fromOffset(64, 64) })
		Kit.heading(card, string.upper(boss.name), {
			Name = "Who",
			Position = UDim2.fromOffset(80, 16),
			Size = UDim2.new(1, -88, 0, 18),
			TextSize = Theme.SMALL,
			TextColor3 = Theme.GOLD,
			TextXAlignment = Enum.TextXAlignment.Left,
			fit = true,
		})
		Kit.body(card, `Drops {Gear.items[boss.item].name}`, {
			Name = "Drops",
			Position = UDim2.fromOffset(80, 38),
			Size = UDim2.new(1, -88, 0, 26),
			fit = true,
		})
	end
end

return Rules
