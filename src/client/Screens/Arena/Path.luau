--!strict
-- What every tier pays when the season ends.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Badge = require("./Badge")
local Kit = require("../../UI")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Cosmetics = require(ReplicatedStorage.Shared.Data.Cosmetics)
local Data = require(ReplicatedStorage.Shared.Data.Arena)

local Theme = Kit.Theme

local Path = {}

local PITCH = 96
local TILE = Vector2.new(90, 77)

function Path.draw(parent: Frame)
	local arena = Store.profile.arena
	local best = Data.tier(arena.best)
	local fought = arena.wins + arena.losses > 0
	local top = Kit.panel(parent, { Name = "How", Size = UDim2.fromOffset(672, 48) })
	Kit.body(
		top,
		if fought
			then `Your best this season: {Data.TIERS[best].name}. Its reward comes to your inbox when the season ends, even if you drop later.`
			else "Fight once this season to get a reward. Your best tier counts, even if you drop later.",
		{
			Position = UDim2.fromOffset(14, 0),
			Size = UDim2.new(1, -28, 1, 0),
			TextSize = Theme.NOTE,
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		}
	)
	for i, tier in Data.TIERS do
		local reached = i <= best
		local column = Kit.panel(parent, {
			Name = tier.id,
			Position = UDim2.fromOffset((i - 1) * PITCH, 60),
			Size = UDim2.fromOffset(PITCH, 346),
			edge = if i == best then Theme.GOLD else nil,
			tone = if i == best then "raised" else "panel",
		})
		local badge = Badge.new(column, i, 80, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0, 41),
		})
		if not reached then
			badge.ImageColor3 = Color3.fromRGB(150, 142, 176)
		end
		Kit.heading(column, string.upper(tier.name), {
			Name = "TierName",
			Position = UDim2.fromOffset(4, 77),
			Size = UDim2.new(1, -8, 0, 18),
			TextSize = Theme.SMALL,
			TextColor3 = if reached then Theme.tone(tier.tone).light else Theme.MUTED,
			fit = true,
		})
		Kit.heading(column, if i == best then "YOU" else Text.number(tier.from), {
			Name = "From",
			Position = UDim2.fromOffset(4, 94),
			Size = UDim2.new(1, -8, 0, 16),
			TextSize = Theme.SMALL,
			TextColor3 = if i == best then Theme.GOLD else Theme.MUTED,
			fit = true,
		})
		local y = 114
		for _, entry in Kit.rewardEntries({ resources = tier.reward.resources }) do
			Kit.icon(column, entry.id, { Position = UDim2.fromOffset(8, y), Size = UDim2.fromOffset(24, 24) })
			Kit.heading(column, Text.short(entry.amount), {
				Name = entry.id,
				Position = UDim2.fromOffset(34, y + 3),
				Size = UDim2.new(1, -40, 0, 18),
				TextSize = Theme.SMALL,
				TextXAlignment = Enum.TextXAlignment.Left,
				fit = true,
			})
			y += 24
		end
		for n, id in tier.reward.cosmetics or {} do
			local tile: any
			tile = Kit.cosmeticTile(column, {
				Name = "Look" .. n,
				Position = UDim2.fromOffset(3, 188 + (n - 1) * (TILE.Y + 1)),
				Size = UDim2.fromOffset(TILE.X, TILE.Y),
				cosmeticId = id,
				done = Store.profile.cosmetics[id] or nil,
				onPress = function()
					local def = Cosmetics.byId[id]
					Kit.tip(tile.root, def.name, def.text)
				end,
			})
		end
	end
end

return Path
