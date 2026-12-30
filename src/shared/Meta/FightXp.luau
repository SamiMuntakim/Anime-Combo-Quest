--!strict
-- XP that units earn by fighting. Every stage has a pot that grows with its Training
-- XP, so harder stages teach more. The pot is split evenly between the team's units
-- that can still level up: a small team, or one with units at the top level, gives the
-- others more each. These levels cost nothing, and Training pays only for what is left
-- of the one a unit is in.

local Counters = require("./Counters")
local Economy = require("../Data/Economy")
local Types = require("./Types")
local Upgrades = require("./Upgrades")

type Profile = Types.Profile

-- What one fight did for one unit, for the results.
export type Gain = {
	unitId: string,
	xp: number,
	levels: number, -- gone up by
	level: number, -- now
	have: number, -- towards the next level
	need: number, -- 0 at the top level
}

local FightXp = {}

-- What a fight teaches the whole team. `training` is the stage's Training XP for
-- a win, `share` the part of it that a win pays today. A defeat teaches a little too, a
-- few times a day: enough to help at a stage that is too hard, not enough to lose for.
function FightXp.pot(p: Profile, training: number, won: boolean, share: number): number
	local full = training * Economy.FIGHT_XP
	if won then
		return math.floor(full * share)
	end
	Counters.add(p, "FIGHTS_LOST")
	local paid = Counters.get(p, "day", "FIGHTS_LOST") <= Economy.FIGHT_XP_DEFEATS
	return if paid then math.floor(full * Economy.FIGHT_XP_DEFEAT) else 0
end

-- Splits `pot` between these units and levels them up. In the order of the team.
function FightXp.give(p: Profile, team: { string }, pot: number): { Gain }
	local cap = Upgrades.levelCap(p)
	local learning = 0
	for _, id in team do
		local unit = p.roster[id]
		learning += if unit and unit.level < cap then 1 else 0
	end
	local each = if learning > 0 then pot // learning else 0
	local gains: { Gain } = {}
	if each == 0 then
		return gains
	end
	for _, id in team do
		local unit = p.roster[id]
		if unit then
			local before = unit.level
			local got = if before < cap then each else 0
			local xp = (unit.xp or 0) + got
			while unit.level < cap and xp >= Upgrades.levelXp(unit.level) do
				xp -= Upgrades.levelXp(unit.level)
				unit.level += 1
			end
			local levels = unit.level - before
			if got > 0 then
				-- What is left over at the top waits there until the story raises it.
				unit.xp = math.min(xp, Upgrades.levelXp(unit.level) - 1)
			end
			if levels > 0 then
				Counters.add(p, "UNITS_LEVELED", levels)
				Counters.add(p, "UPGRADES_DONE", levels)
			end
			table.insert(gains, {
				unitId = id,
				xp = got,
				levels = levels,
				level = unit.level,
				have = unit.xp or 0,
				need = if unit.level < cap then Upgrades.levelXp(unit.level) else 0,
			})
		end
	end
	return gains
end

return table.freeze(FightXp)
