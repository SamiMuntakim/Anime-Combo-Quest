--!strict
-- What boons (Types.Boon) change about a side's chains, hits and first turns. Only
-- looks things up; what boons do on their own is in Triggers. A side without boons
-- gets the same answers as before there were any, and nothing here rolls dice, so
-- every other battle in the game is untouched.

local Query = require("./Query")
local Statuses = require("./Statuses")
local Types = require("./Types")

type Boon = Types.Boon
type BattleState = Types.BattleState
type Unit = Types.Unit
type ComboState = Types.ComboState

local Boons = {}

-- With boons a chain could feed itself forever. This is where it stops.
Boons.MOST = 12

local NONE: { Boon } = table.freeze({}) :: any

function Boons.of(state: BattleState, side: Types.Side): { Boon }
	local all = state.options.boons
	return if all then all[side] or NONE else NONE
end

---------------------------------------------------------------------------
-- Who can chase
---------------------------------------------------------------------------

-- Every launch this one stands for, itself first.
function Boons.states(boons: { Boon }, comboState: ComboState): { ComboState }
	local out = { comboState }
	for _, boon in boons do
		local also = if boon.counts then boon.counts[comboState] else nil
		for _, id in also or {} do
			if not table.find(out, id) then
				table.insert(out, id)
			end
		end
	end
	return out
end

function Boons.awake(boons: { Boon }): boolean
	for _, boon in boons do
		if boon.awake then
			return true
		end
	end
	return false
end

-- Chasers are looked for from the last slot to the first.
function Boons.reverse(boons: { Boon }): boolean
	local on = false
	for _, boon in boons do
		on = on or boon.reverse == true
	end
	return on
end

-- Chases a unit has in a round on top of the usual.
function Boons.moreChases(boons: { Boon }, unit: Unit): number
	local more = 0
	for _, boon in boons do
		local rule = boon.chases
		if rule and (rule.slot == nil or rule.slot == unit.slot) then
			more += rule.more
		end
	end
	return more
end

-- How often in one chain somebody may chase though nobody's chase fits.
function Boons.looseLinks(boons: { Boon }): number
	local n = 0
	for _, boon in boons do
		n += boon.looseLinks or 0
	end
	return n
end

-- The most chases one chain can have.
function Boons.most(boons: { Boon }): number
	local most = if #boons > 0 then Boons.MOST else math.huge
	for _, boon in boons do
		most = math.min(most, boon.chainLimit or most)
	end
	return most
end

export type Again = { boon: Boon, mult: number }

-- The boons that make chase number `link` happen once more. `last`: nobody comes after it.
function Boons.again(boons: { Boon }, link: number, last: boolean): { Again }
	local out: { Again } = {}
	for _, boon in boons do
		local rule = boon.again
		if rule then
			local on = if rule.last
				then last
				else not last and (link == rule.link or (rule.every ~= nil and link % rule.every == 0))
			if on then
				table.insert(out, { boon = boon, mult = rule.mult })
			end
		end
	end
	return out
end

---------------------------------------------------------------------------
-- Launches
---------------------------------------------------------------------------

local function launches(move: Types.MoveDef): boolean
	for _, effect in move.effects do
		if effect.op == "COMBO" then
			return true
		end
	end
	return false
end

-- The launch a boon adds to an action that has none and is aimed at an enemy.
function Boons.launch(boons: { Boon }, caster: Unit, move: Types.MoveDef, target: Unit): (ComboState?, Boon?)
	if #boons == 0 or target.side == caster.side or launches(move) then
		return nil, nil
	end
	for _, boon in boons do
		if boon.launch and boon.launch.slot == move.slot then
			return boon.launch.state, boon
		end
	end
	return nil, nil
end

-- The boon that lets a chain go on with another enemy, and that enemy: the next one
-- standing after the one that fell.
function Boons.leap(state: BattleState, boons: { Boon }, from: Unit): (Unit?, Boon?)
	for _, boon in boons do
		if boon.leap then
			local size = #state.sides[from.side]
			for step = 1, size - 1 do
				local unit = state.units[state.sides[from.side][(from.slot + step - 1) % size + 1]]
				if unit.alive then
					return unit, boon
				end
			end
		end
	end
	return nil, nil
end

---------------------------------------------------------------------------
-- Hits
---------------------------------------------------------------------------

export type Blow = {
	slot: Types.KitSlot,
	chase: number, -- which of the chain, 0 for an action
	elements: number, -- different ones among those before in the chain
	leapt: boolean, -- the chain has jumped to another enemy
}

local function debuffs(target: Unit): number
	local n = 0
	for _, id in Statuses.CLEANSE_ORDER do
		n += if target.statuses[id] then 1 else 0
	end
	return n
end

local function fits(rule: Types.HitRule, attacker: Unit, target: Unit, blow: Blow): boolean
	if rule.slot and rule.slot ~= blow.slot then
		return false
	elseif rule.from and blow.chase < rule.from then
		return false
	elseif rule.state and target.comboState ~= rule.state then
		return false
	elseif rule.row and Query.isBackRow(attacker) ~= (rule.row == "BACK") then
		return false
	elseif rule.helpless and not Query.isHelpless(attacker) then
		return false
	elseif rule.leapt and not blow.leapt then
		return false
	elseif rule.vs and not target.statuses[rule.vs] then
		return false
	end
	return true
end

-- What the side's boons add to one hit: a share of damage, and crit chance.
function Boons.blow(boons: { Boon }, attacker: Unit, target: Unit, blow: Blow): (number, number)
	local bonus, crit = 0, 0
	for _, boon in boons do
		for _, rule in boon.hits or {} do
			if fits(rule, attacker, target, blow) then
				local times = 1
				if rule.per == "LINK" then
					times = math.max(0, blow.chase - 1)
				elseif rule.per == "ELEMENT" then
					times = blow.elements
				elseif rule.per == "DEBUFF" then
					times = debuffs(target)
				end
				bonus += (rule.bonus or 0) * times
				crit += (rule.crit or 0) * times
			end
		end
	end
	return math.max(-0.9, bonus), crit
end

---------------------------------------------------------------------------
-- The start of a battle
---------------------------------------------------------------------------

function Boons.healing(boons: { Boon }): number
	local share = 0
	for _, boon in boons do
		share += boon.healing or 0
	end
	return share
end

-- Turns a Skill or Ult is ready sooner; below zero later.
function Boons.sooner(boons: { Boon }, slot: "SKILL" | "ULT"): number
	local turns = 0
	for _, boon in boons do
		local rule: { [string]: number? } = (boon.sooner :: any) or {}
		turns += rule[slot] or 0
	end
	return turns
end

return Boons
