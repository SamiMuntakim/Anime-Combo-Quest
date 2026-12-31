--!strict
-- Which units a roster grid shows, and in what order. Used by Team and Units.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MoveText = require("../../Battle/MoveText")
local Store = require("../../App/Store")

local Moves = require(ReplicatedStorage.Shared.Data.Moves)
local Snapshot = require(ReplicatedStorage.Shared.Content.Snapshot)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Lineup = {}

-- Nil means any.
export type Filter = {
	starts: string?, -- the combo state one of its own moves applies
	chases: string?, -- a combo state its chase waits for
	role: string?,
	element: string?,
	rarity: string?,
	grade: string?, -- its best one
}
export type Sort = "POWER" | "LEVEL" | "RARITY" | "NAME"

Lineup.STATES = { "HIGH_FLOAT", "LOW_FLOAT", "KNOCKDOWN", "KNOCKBACK" }
Lineup.ROLES = { "DPS", "TANK", "HEALER", "SUPPORT" }
Lineup.ELEMENTS = { "FIRE", "WIND", "WATER", "LIGHT", "DARK" }
Lineup.RARITIES = { "RARE", "EPIC", "LEGENDARY", "MYTHIC" }
Lineup.GRADES = { "S", "A", "B" }
Lineup.SORTS = { "POWER", "LEVEL", "RARITY", "NAME" } :: { Sort }

function Lineup.bestGrade(unitId: string): string
	local best = "D"
	for _, grade in Units.byId[unitId].grades :: any do
		if grade == "S" or (best ~= "S" and grade < best) then
			best = grade
		end
	end
	return best
end

-- The states a unit's own moves put an enemy in, without repeats.
function Lineup.starts(unitId: string): { string }
	local out = {}
	for _, slot in { "ATTACK", "SKILL", "ULT" } do
		local state = MoveText.applies(Moves[(Units.byId[unitId].kit :: any)[slot]])
		if state and not table.find(out, state) then
			table.insert(out, state)
		end
	end
	return out
end

function Lineup.matches(unitId: string, filter: Filter): boolean
	local def = Units.byId[unitId]
	-- Old Studio saves may still own preview units. Leave their saved data intact.
	if not Store.session.previewUnits and (def.isFixture or def.upcoming) then
		return false
	end
	return (not filter.element or def.element == filter.element)
		and (not filter.role or def.role == filter.role)
		and (not filter.rarity or def.rarity == filter.rarity)
		and (not filter.grade or Lineup.bestGrade(unitId) == filter.grade)
		and (not filter.starts or table.find(Lineup.starts(unitId), filter.starts) ~= nil)
		and (not filter.chases or table.find((Moves[def.kit.CHASE].triggers or {}) :: { string }, filter.chases) ~= nil)
end

function Lineup.count(filter: Filter): number
	local total = 0
	for _ in filter :: any do
		total += 1
	end
	return total
end

-- The units the player owns that pass the filter.
function Lineup.owned(filter: Filter, sort: Sort): { string }
	local roster = Store.profile.roster
	local keys: { [string]: number } = {}
	local out: { string } = {}
	for unitId, unit in roster do
		if Lineup.matches(unitId, filter) then
			local power = Snapshot.unitPower(Store.profile, unitId)
			keys[unitId] = if sort == "LEVEL"
				then unit.level * 1e6 + power
				elseif sort == "RARITY" then table.find(Lineup.RARITIES, Units.byId[unitId].rarity) :: number * 1e6
					+ power
				elseif sort == "NAME" then 0
				else power
			table.insert(out, unitId)
		end
	end
	table.sort(out, function(a: string, b: string): boolean
		if keys[a] ~= keys[b] then
			return keys[a] > keys[b]
		end
		return Units.byId[a].name < Units.byId[b].name
	end)
	return out
end

return Lineup
