--!strict
-- Costs of everything that makes a unit or an item stronger. The actions charge
-- these and the UI shows them, so the two can't disagree.

local Crests = require("../Data/Crests")
local Economy = require("../Data/Economy")
local Gear = require("../Data/Gear")
local StageData = require("../Data/Stages")
local Types = require("./Types")
local Units = require("../Data/Units")

type Profile = Types.Profile
export type Costs = { [string]: number } -- ResourceId -> amount

local Upgrades = {}

-- Whether the boss of this chapter has been beaten.
local function beaten(p: Profile, chapter: number): boolean
	local stages = StageData.chapters[chapter].stages
	return (p.story.stars[stages[#stages]] or 0) > 0
end

-- The level cap: what the story's bosses this player has beaten add up to. The
-- one place that knows it, and nothing saves it.
function Upgrades.levelCap(p: Profile): number
	local cap = Economy.LEVEL_CAP_START
	for id, gain in Economy.LEVEL_CAP_GAIN do
		if beaten(p, id) then
			cap += gain
		end
	end
	return cap
end

-- The next chapter whose boss raises the cap, and by how much; nil when they are
-- all beaten.
function Upgrades.nextCap(p: Profile): (number?, number)
	for id, gain in Economy.LEVEL_CAP_GAIN do
		if gain > 0 and not beaten(p, id) then
			return id, gain
		end
	end
	return nil, 0
end

-- The XP from `level` to the next one.
function Upgrades.levelXp(level: number): number
	local late = level - Economy.LEVEL_LATE
	return Economy.LEVEL_XP_BASE
		+ Economy.LEVEL_XP_STEP * level
		+ (if late >= 0 then Economy.LEVEL_XP_LATE + Economy.LEVEL_XP_LATE_STEP * late else 0)
end

-- From `level` up by `levels`. `have` is the XP the unit already has towards the next
-- one: that part of the level is done, so neither its XP nor its Gold is paid.
function Upgrades.levelCost(level: number, levels: number, have: number?): Costs
	local xp, gold = 0, 0
	for l = level, level + levels - 1 do
		local needXp = Upgrades.levelXp(l)
		local needGold = Economy.LEVEL_GOLD_BASE + Economy.LEVEL_GOLD_STEP * l
		local late = l - Economy.LEVEL_LATE
		if late >= 0 then
			needGold += Economy.LEVEL_GOLD_LATE + Economy.LEVEL_GOLD_LATE_STEP * late
		end
		if l == level and have then
			local left = math.max(0, needXp - have)
			needGold = math.ceil(needGold * left / needXp)
			needXp = left
		end
		xp += needXp
		gold += needGold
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
	local levels, cap = 0, Upgrades.levelCap(p)
	while unit.level + levels < cap and not Upgrades.shortOf(p, Upgrades.levelCost(unit.level, levels + 1, unit.xp)) do
		levels += 1
	end
	return levels
end

-- What training the active team evenly buys with all the player has: the level each member
-- ends at, how many levels that is, and the price. The lowest goes up first; when it costs
-- too much, the next one that doesn't. `short` is the error code when not even one level
-- can be bought.
export type TeamPlan = { levels: { [string]: number }, gained: number, costs: Costs, short: string? }

function Upgrades.teamPlan(p: Profile): TeamPlan
	local cap = Upgrades.levelCap(p)
	local levels: { [string]: number } = {}
	local team: { string } = {}
	for _, id in p.teams.presets[p.teams.active].slots do
		if p.roster[id] then
			levels[id] = p.roster[id].level
			table.insert(team, id)
		end
	end
	local plan: TeamPlan = {
		levels = levels,
		gained = 0,
		costs = { UNIT_XP = 0, GOLD = 0 },
		short = if #team == 0 then "EMPTY_TEAM" else nil,
	}
	while #team > 0 do
		local pick: string?, price: Costs, short = nil, plan.costs, "MAX_LEVEL"
		local lowest = math.huge -- of those that can't be paid for: that is the price to name
		for _, id in team do
			local level = levels[id]
			if level < cap then
				local unit = p.roster[id]
				local one = Upgrades.levelCost(level, 1, if level == unit.level then unit.xp else nil)
				local total = { UNIT_XP = plan.costs.UNIT_XP + one.UNIT_XP, GOLD = plan.costs.GOLD + one.GOLD }
				local err = Upgrades.shortOf(p, total)
				if err and level < lowest then
					short, lowest = err, level
				elseif not err and (not pick or level < levels[pick]) then
					pick, price = id, total
				end
			end
		end
		if not pick then
			plan.short = if plan.gained == 0 then short else nil
			break
		end
		levels[pick] += 1
		plan.gained += 1
		plan.costs = price
	end
	return plan
end

-- For the next tier; nil when fully awakened.
function Upgrades.awakenCost(awakening: number): Costs?
	local tier = Economy.AWAKEN[awakening + 1]
	return if tier then { AWAKEN_MAT = tier.shards, GOLD = tier.gold } else nil
end

-- For a crest's next level; nil at the top.
function Upgrades.crestCost(level: number?): Costs?
	local ore = Crests.COSTS[(level or 0) + 1]
	return if ore then { GEAR_ORE = ore } else nil
end

-- The level a unit needs before its next tier; nil if it is there already.
function Upgrades.awakenLevel(unit: Types.RosterUnit): number?
	local tier = Economy.AWAKEN[unit.awakening + 1]
	return if tier and tier.level and unit.level < tier.level then tier.level else nil
end

-- Whether the player could awaken this unit right now.
function Upgrades.canAwaken(p: Profile, unitId: string): boolean
	local unit = p.roster[unitId]
	local costs = if unit then Upgrades.awakenCost(unit.awakening) else nil
	return costs ~= nil and not Upgrades.awakenLevel(unit) and not Upgrades.shortOf(p, costs)
end

function Upgrades.exchangeCost(unitId: string): Costs
	return { SUMMON_POINTS = (Economy.EXCHANGE_POINTS :: any)[Units.byId[unitId].rarity] }
end

-- The extra copies of a unit in the bag.
function Upgrades.copies(p: Profile, unitId: string): number
	local count = 0
	for _, copy in p.copies do
		count += if copy.unitId == unitId then 1 else 0
	end
	return count
end

-- Whether one more copy could still be used on the unit, next to those in the bag.
function Upgrades.needsCopy(p: Profile, unitId: string): boolean
	return p.roster[unitId].grade + Upgrades.copies(p, unitId) < Economy.GRADE_MAX
end

-- What one more of a unit the player has turns into (PRD D-05): a copy in the bag.
-- Only a Rare or Epic that could never be used becomes Gold, as those can't be sold.
export type Duplicate = { gold: number?, copy: boolean? }

function Upgrades.duplicate(p: Profile, unitId: string): Duplicate
	local gold = (Economy.DUPLICATE_GOLD :: any)[Units.byId[unitId].rarity]
	return if gold and not Upgrades.needsCopy(p, unitId) then { gold = gold } else { copy = true }
end

-- For the next + of an item at `level`; nil at the cap.
-- `levels` of them at once, 1 by default; nil when there aren't that many left.
function Upgrades.gearCost(defId: string, level: number, levels: number?): Costs?
	local times = Gear.QUALITY[Gear.byId[defId].quality].upgrade or 1
	local ore, gold = 0, 0
	for at = level + 1, level + (levels or 1) do
		local step = Economy.GEAR_UPGRADE[at]
		if not step then
			return nil
		end
		ore += step.ore * times
		gold += step.gold * times
	end
	return { GEAR_ORE = ore, GOLD = gold }
end

-- How many levels of this piece the player can pay for right now.
function Upgrades.affordableGear(p: Profile, defId: string, level: number): number
	local levels = 0
	while true do
		local costs = Upgrades.gearCost(defId, level, levels + 1)
		if not costs or Upgrades.shortOf(p, costs) then
			return levels
		end
		levels += 1
	end
end

-- `level`: of an upgraded piece, which gives back all the Ore its upgrades took.
function Upgrades.salvageOre(defId: string, level: number?): number
	local spent = Upgrades.gearCost(defId, 0, level or 0)
	return (Economy.SALVAGE_ORE :: any)[Gear.byId[defId].quality] + (if spent then spent.GEAR_ORE else 0)
end

return table.freeze(Upgrades)
