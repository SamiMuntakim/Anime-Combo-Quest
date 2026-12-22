--!strict
-- Auto mode and PvP defense AI (GAME_DESIGN.md §5.9).
--   Action: Ult if ready → Skill if ready → Attack (heals wait until needed).
--   Enemy target: Taunt (enforced by legal targets) → focus target → the move's `aim` → longest
--   chain → element advantage → lowest HP → lowest slot.
--   Ally target: lowest HP %.

local Chains = require("./Chains")
local Config = require("./Config")
local Query = require("./Query")
local Targeting = require("./Targeting")
local Types = require("./Types")

type BattleState = Types.BattleState
type Unit = Types.Unit

local AI = {}

local PRIORITY: { Types.ActionSlot } = { "ULT", "SKILL", "ATTACK" }

-- How well a target fits the move's `aim`; higher is better.
local function aimScore(move: Types.MoveDef, target: Unit): number
	if move.aim == "LOWEST_HP" then
		return -target.hp
	elseif move.aim then
		return if Query.isBackRow(target) == (move.aim == "BACK") then 1 else 0
	end
	return 0
end

local function pickEnemyTarget(state: BattleState, unit: Unit, action: Types.LegalAction): string
	local focusTable = state.options.focus
	local focus = if focusTable then focusTable[unit.side] else nil
	if focus and table.find(action.targets, focus) then
		return focus
	end

	local bestId = action.targets[1]
	local bestKey: { number }? = nil
	for _, id in action.targets do
		local target = state.units[id]
		local chain = #Chains.preview(state, unit, action.slot, target).chasers
		local advantage = Query.elementRelation(unit.element, target.element)
		-- Lexicographic: higher is better for each component.
		local key = { aimScore(unit.kit[action.slot], target), chain, advantage, -target.hp, -target.slot }
		local better = bestKey == nil
		if bestKey then
			for i = 1, #key do
				if key[i] ~= bestKey[i] then
					better = key[i] > bestKey[i]
					break
				end
			end
		end
		if better then
			bestId, bestKey = id, key
		end
	end
	return bestId
end

local function pickAllyTarget(state: BattleState, action: Types.LegalAction): string
	local bestId = action.targets[1]
	local bestFrac = math.huge
	for _, id in action.targets do
		local ally = state.units[id]
		local frac = ally.hp / ally.maxHp
		if frac < bestFrac then
			bestId, bestFrac = id, frac
		end
	end
	return bestId
end

-- A move that heals and deals no damage is held until someone is actually hurt.
local function isWastedHeal(state: BattleState, unit: Unit, slot: Types.ActionSlot): boolean
	if slot == "ATTACK" then
		return false -- the fallback, so a healer without a real attack still acts
	end
	local heals = false
	for _, effect in unit.kit[slot].effects do
		if effect.op == "DAMAGE" then
			return false
		end
		heals = heals or effect.op == "HEAL"
	end
	if not heals then
		return false
	end
	local ally = Query.lowestHpAlly(state, unit)
	return ally ~= nil and ally.hp / ally.maxHp > Config.AI_HEAL_THRESHOLD
end

-- A move that only buffs the caster is held while those buffs are still up.
local function isWastedBuff(unit: Unit, slot: Types.ActionSlot): boolean
	if slot == "ATTACK" then
		return false -- the fallback, always worth using
	end
	for _, effect in unit.kit[slot].effects do
		local onSelf = effect.scope == "SELF" or (effect.scope == nil and unit.kit[slot].target == "SELF")
		if effect.op ~= "STATUS" or not onSelf or not unit.statuses[effect.status :: Types.StatusId] then
			return false
		end
	end
	return true
end

function AI.choose(state: BattleState, unit: Unit): Types.TurnInput
	local bySlot: { [Types.ActionSlot]: Types.LegalAction } = {}
	for _, action in Targeting.legalActions(state, unit) do
		bySlot[action.slot] = action
	end
	local chosen: Types.LegalAction? = nil
	for _, slot in PRIORITY do
		local action = bySlot[slot]
		if action and not isWastedHeal(state, unit, slot) and not isWastedBuff(unit, slot) then
			chosen = action
			break
		end
	end
	assert(chosen, "no legal action") -- ATTACK is always legal while an enemy lives

	local move = unit.kit[chosen.slot]
	local targetId: string? = nil
	if #chosen.targets > 0 then
		if move.target == "SINGLE_ALLY" then
			targetId = pickAllyTarget(state, chosen)
		else
			targetId = pickEnemyTarget(state, unit, chosen)
		end
	end
	return { slot = chosen.slot, targetId = targetId }
end

return AI
