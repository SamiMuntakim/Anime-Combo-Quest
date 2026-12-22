--!strict
-- What a piece of gear gives, in words.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Text = require("../../App/Text")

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

-- "ATK +8%, CRIT +3%"
function GearText.short(item: Types.GearInstance): string
	local parts = {}
	for _, line in GearText.lines(item) do
		table.insert(parts, `{line.name} {line.now}`)
	end
	return table.concat(parts, ", ")
end

return GearText
