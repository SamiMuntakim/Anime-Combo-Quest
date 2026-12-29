--!strict
-- Pieces every tab of the unit inspector uses: stats with what they would
-- become, prices, and the note for a tab that isn't open yet.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EarnGuide = require("../../App/EarnGuide")
local Kit = require("../../UI")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local BattleTypes = require(ReplicatedStorage.Shared.BattleSim.Types)
local Economy = require(ReplicatedStorage.Shared.Data.Economy)
local Upgrades = require(ReplicatedStorage.Shared.Meta.Upgrades)

local Theme = Kit.Theme

-- What a tab gets to work with.
export type View = {
	unitId: string,
	area: Frame, -- Parts.SIZE big, empty
	play: (slot: string) -> (), -- the figure shows a move
	try: (cosmeticId: string?) -> (), -- the figure wears a skin, to look at only
	cheer: (cue: string?) -> (), -- something got better; plays "levelup" or the given sound
}

local Parts = {}

Parts.SIZE = Vector2.new(344, 412)

local ROWS: { { key: string, text: string, percent: boolean? } } = {
	{ key = "hp", text = "HP" },
	{ key = "atk", text = "ATK" },
	{ key = "def", text = "DEF" },
	{ key = "spd", text = "SPEED" },
	{ key = "critRate", text = "CRIT", percent = true },
	{ key = "critDmg", text = "CRIT HIT", percent = true },
}

local STAT_ROW = 22

-- Six rows: now, and in green (or red) what it would be.
function Parts.stats(parent: Instance, y: number, now: BattleTypes.Stats, after: BattleTypes.Stats?): Frame
	local card = Kit.panel(parent, {
		Name = "Stats",
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.new(1, 0, 0, #ROWS * STAT_ROW + 14),
	})
	for i, row in ROWS do
		local at = 7 + (i - 1) * STAT_ROW
		local a: number, b: number = (now :: any)[row.key], ((after or now) :: any)[row.key]
		local function show(value: number): string
			return if row.percent then Text.percent(value) else Text.number(value)
		end
		local changed = show(a) ~= show(b)
		Kit.heading(card, row.text, {
			Position = UDim2.fromOffset(14, at),
			Size = UDim2.fromOffset(110, STAT_ROW),
			TextSize = Theme.SMALL,
			TextColor3 = Theme.MUTED,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		Kit.heading(card, show(a), {
			Name = row.key,
			Position = UDim2.fromOffset(120, at),
			Size = UDim2.fromOffset(80, STAT_ROW),
			TextSize = Theme.SMALL,
			TextXAlignment = Enum.TextXAlignment.Right,
		})
		if changed then
			Kit.icon(card, "ARROW_RIGHT", {
				Position = UDim2.fromOffset(210, at + 3),
				Size = UDim2.fromOffset(16, 16),
			})
			Kit.heading(card, show(b), {
				Name = row.key .. "After",
				Position = UDim2.fromOffset(234, at),
				Size = UDim2.fromOffset(96, STAT_ROW),
				TextSize = Theme.SMALL,
				TextColor3 = if b > a then Theme.GOOD else Theme.BAD,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
		end
	end
	return card
end

-- "have / need" for each part of a price. Tapping one says how to earn more.
function Parts.costs(parent: Instance, y: number, costs: Upgrades.Costs)
	local x = 0
	for _, resource in Economy.RESOURCES do
		local need = costs[resource]
		if need then
			local have = Store.profile.wallet[resource] or 0
			local button = Kit.button(parent, {
				Name = "Cost_" .. resource,
				Position = UDim2.fromOffset(x, y),
				Size = UDim2.new(0.5, -4, 0, 42),
				tone = "raised",
				onPress = function()
					EarnGuide.open(resource)
				end,
			})
			Kit.icon(button.face, resource, { Position = UDim2.fromOffset(8, 5), Size = UDim2.fromOffset(26, 26) })
			Kit.heading(button.face, `{Text.short(have)}/{Text.short(need)}`, {
				Name = "Need",
				Position = UDim2.fromOffset(38, 0),
				Size = UDim2.new(1, -46, 1, 0),
				TextSize = Theme.SMALL,
				TextColor3 = if have >= need then Theme.GOOD else Theme.BAD,
				fit = true,
			})
			x += (Parts.SIZE.X + 8) / 2
		end
	end
end

-- The first resource that falls short of `costs`, if any.
function Parts.short(costs: Upgrades.Costs): string?
	local err = Upgrades.shortOf(Store.profile, costs)
	return if err then string.gsub(err, "^NOT_ENOUGH_", "") :: string else nil
end

-- For a tab the player hasn't reached yet.
function Parts.closed(parent: Instance, title: string, text: string)
	local card = Kit.panel(parent, { Name = "Closed", Size = UDim2.fromScale(1, 1) })
	Kit.empty(card, { icon = "LOCK", title = title, text = text })
end

return Parts
