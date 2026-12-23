--!strict
-- What the player has done since they started, in big numbers.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../../UI")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Counters = require(ReplicatedStorage.Shared.Meta.Counters)
local Table = require(ReplicatedStorage.Shared.Meta.Table)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

local CARD = Vector2.new(184, 124)
local GAP = 12

type Stat = { id: string, name: string, icon: string, tone: string, value: string }

local function list(): { Stat }
	local p = Store.profile
	local function count(id: Counters.CounterId): string
		return Text.short(Counters.get(p, "life", id))
	end
	local stars = 0
	for _, stage in p.story.stars do
		stars += stage
	end
	return {
		{ id = "Wins", name = "Battles won", icon = "SWORD", tone = "red", value = count("BATTLES_WON") },
		{
			id = "Combo",
			name = "Best combo",
			icon = "FIST",
			tone = "gold",
			value = `{count("MAX_COMBO_REACHED")} HITS`,
		},
		{ id = "Chases", name = "Chases", icon = "BOLT", tone = "violet", value = count("CHASES_TRIGGERED") },
		{ id = "Wave", name = "Best wave", icon = "WAVES", tone = "blue", value = Text.short(p.waves.best) },
		{ id = "Stages", name = "Stages cleared", icon = "STORY", tone = "teal", value = count("STORY_CLEARED") },
		{ id = "Stars", name = "Stars", icon = "STAR", tone = "gold", value = Text.short(stars) },
		{
			id = "Units",
			name = "Units",
			icon = "TEAM",
			tone = "green",
			value = `{#Table.sortedKeys(p.roster)}/{#Units.roster}`,
		},
		{ id = "Summons", name = "Summons", icon = "SUMMON", tone = "violet", value = count("SUMMONS_PERFORMED") },
		{ id = "Days", name = "Days played", icon = "CALENDAR", tone = "blue", value = count("DAYS_PLAYED") },
	}
end

return function(parent: Frame)
	for i, stat in list() do
		local column, row = (i - 1) % 3, (i - 1) // 3
		local card = Kit.panel(parent, {
			Name = stat.id,
			Position = UDim2.fromOffset(column * (CARD.X + GAP), row * (CARD.Y + GAP)),
			Size = UDim2.fromOffset(CARD.X, CARD.Y),
			edge = Theme.tone(stat.tone).base,
		})
		Kit.icon(card, stat.icon, { Position = UDim2.fromOffset(14, 14) })
		Kit.body(card, stat.name, {
			Name = "StatName",
			Position = UDim2.fromOffset(54, 18),
			Size = UDim2.new(1, -64, 0, 24),
			TextColor3 = Theme.MUTED,
			fit = true,
		})
		local value = Kit.heading(card, stat.value, {
			Name = "Value",
			Position = UDim2.fromOffset(8, 56),
			Size = UDim2.new(1, -16, 0, 48),
			TextSize = Theme.HEADING,
			fit = true,
			outline = 3,
		})
		Kit.Motion.pop(value, 0.6, 0.2 + i * 0.03)
	end
end
