--!strict
-- What a piece of gear gives, in words.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Text = require("../../App/Text")

local Drops = require(ReplicatedStorage.Shared.Data.Drops)
local GearData = require(ReplicatedStorage.Shared.Data.Gear)
local Types = require(ReplicatedStorage.Shared.Meta.Types)

local GearText = {}

local NAMES: { [string]: string } = {
	HP = "HP",
	ATK = "ATK",
	DEF = "DEF",
	CRIT_RATE = "CRIT",
	CRIT_DMG = "CRIT HIT",
}

function GearText.stat(stat: string): string
	return NAMES[stat]
end

export type Line = { stat: string, name: string, now: string, after: string? }

-- The main stat first, then the other one. `level` and `secondary` are a "what
-- if": they fill in `after`.
function GearText.lines(item: Types.GearInstance, level: number?, secondary: string?): { Line }
	local def = GearData.byId[item.defId]
	local now = GearData.bonuses(item.defId, item.level, item.secondary)
	local after = GearData.bonuses(item.defId, level or item.level, (secondary or item.secondary) :: Types.StatId)
	local function line(stat: Types.StatId, new: Types.StatId): Line
		local a, b = now[stat], after[new]
		return {
			stat = stat,
			name = NAMES[stat],
			now = `+{Text.percent(a)}`,
			after = if stat ~= new
				then `{NAMES[new]} +{Text.percent(b)}`
				elseif a ~= b then `+{Text.percent(b)}`
				else nil,
		}
	end
	return { line(def.main, def.main), line(item.secondary, (secondary or item.secondary) :: Types.StatId) }
end

-- What a unique item does in battle; nil for plain gear.
function GearText.effect(defId: string): string?
	local item = GearData.byId[defId].item
	return if item then GearData.items[item].text else nil
end

-- "Legendary weapon", or "Unique Legendary weapon"
function GearText.kind(defId: string): string
	local def = GearData.byId[defId]
	return `{if def.item then "Unique " else ""}{GearData.QUALITY[def.quality].name} {string.lower(def.slot)}`
end

-- "Rare 70%, Epic 24%, Legendary 5.5%, Mythic 0.5%"
function GearText.odds(odds: Drops.Odds): string
	local parts = {}
	for _, entry in odds do
		table.insert(parts, `{GearData.QUALITY[entry.quality].name} {Text.percent(entry.share)}`)
	end
	return table.concat(parts, ", ")
end

-- "ATK +8%, CRIT +3%"
function GearText.short(item: Types.GearInstance): string
	local parts = {}
	for _, line in GearText.lines(item) do
		table.insert(parts, `{line.name} {line.now}`)
	end
	return table.concat(parts, ", ")
end

return GearText
