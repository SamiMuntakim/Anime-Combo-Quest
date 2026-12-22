--!strict
-- Costs of everything that makes a unit or an item stronger. The actions charge
-- these and the UI shows them, so the two can't disagree.

local Economy = require("../Data/Economy")
local Gear = require("../Data/Gear")
local Types = require("./Types")
local Units = require("../Data/Units")

type Profile = Types.Profile
export type Costs = { [string]: number } -- ResourceId -> amount

local Upgrades = {}

-- From `level` up by `levels`.
function Upgrades.levelCost(level: number, levels: number): Costs
	local xp, gold = 0, 0
	for l = level, level + levels - 1 do
		xp += Economy.LEVEL_XP_BASE + Economy.LEVEL_XP_STEP * l
		gold += Economy.LEVEL_GOLD_BASE + Economy.LEVEL_GOLD_STEP * l
	end
	return { UNIT_XP = xp, GOLD = gold }
end

-- The first resource that falls short, as an error code; nil if it's affordable.
function Upgrades.shortOf(p: Profile, costs: Costs): string?
	for _, resource in Economy.RESOURCES do
		if (p.wallet[resource] or 0) < (costs[resource] or 0) then
			return `NOT_ENOUGH_{resource}`
		end
	end
	return nil
end

-- How many levels the "Max" button buys right now.
function Upgrades.affordableLevels(p: Profile, unitId: string): number
	local unit = p.roster[unitId]
	if not unit then
		return 0
	end
	local levels = 0
	while
		unit.level + levels < Economy.LEVEL_CAP
		and not Upgrades.shortOf(p, Upgrades.levelCost(unit.level, levels + 1))
	do
		levels += 1
	end
	return levels
end

-- For the next tier; nil when fully awakened.
function Upgrades.awakenCost(awakening: number): Costs?
	local tier = Economy.AWAKEN[awakening + 1]
	return if tier then { AWAKEN_MAT = tier.shards, GOLD = tier.gold } else nil
end

function Upgrades.exchangeCost(unitId: string): Costs
	return { SUMMON_POINTS = (Economy.EXCHANGE_POINTS :: any)[Units.byId[unitId].rarity] }
end

-- What one more of a unit the player has turns into (PRD D-05): a higher grade,
-- then Gold for a Rare or Epic and a spare copy for the rest.
export type Duplicate = { grade: number?, gold: number?, copy: boolean? }

function Upgrades.duplicate(p: Profile, unitId: string): Duplicate
	local grade = p.roster[unitId].grade
	if grade < Economy.GRADE_MAX then
		return { grade = grade + 1 }
	end
	local gold = (Economy.DUPLICATE_GOLD :: any)[Units.byId[unitId].rarity]
	return if gold then { gold = gold } else { copy = true }
end

-- For the next +; nil at the cap.
function Upgrades.gearCost(level: number): Costs?
	local step = Economy.GEAR_UPGRADE[level + 1]
	return if step then { GEAR_ORE = step.ore, GOLD = step.gold } else nil
end

function Upgrades.salvageOre(defId: string): number
	return (Economy.SALVAGE_ORE :: any)[Gear.byId[defId].quality]
end

return table.freeze(Upgrades)
