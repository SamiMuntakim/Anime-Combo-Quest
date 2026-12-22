--!strict
-- How the Arena works, in a few short lines.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../../UI")

local Data = require(ReplicatedStorage.Shared.Data.Arena)

local Rules = {}

local LINES: { { icon: string, text: string } } = {
	{
		icon = "WEAPON",
		text = `Each fight uses one ticket. You get {Data.TICKETS} every day. Winning raises your rating, and stronger rivals raise it more.`,
	},
	{
		icon = "SHIELD",
		text = "You fight teams that other players left as their defence. Their team moves first, so yours starts with a Shield.",
	},
	{
		icon = "HEART",
		text = `Fair fights: if one team is much stronger, the other gets a boost until the gap is {math.round(
			(Data.GAP - 1) * 100
		)}% or less. Both teams bring their pet.`,
	},
	{
		icon = "CLOCK",
		text = "Your own defence fights while you're away. It can only change your rating a little, and nobody can take your things.",
	},
	{
		icon = "CROWN",
		text = "A season lasts 4 weeks. Your best tier pays out at the end, and the next season starts you a bit closer to everyone else.",
	},
}

function Rules.open()
	local window = Kit.window({ title = "HOW IT WORKS", tone = "red", size = Vector2.new(660, 440) })
	local pitch = window.size.Y / #LINES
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
end

return Rules
