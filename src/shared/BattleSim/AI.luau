--!strict
-- Auto mode and PvP defense AI (GAME_DESIGN.md §5.9).
--   Action: Ult if ready → Skill if ready → Attack (heals wait until needed).
--   Enemy target: Taunt (enforced by legal targets) → focus target → not one that is protected
--   or asleep → the move's `aim` → longest chain → element advantage → lowest HP → lowest slot.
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
local function aimScore(state: BattleState, move: Types.MoveDef, target: Unit): number
	if move.effects[1] and move.effects[1].op == "BAR_STEAL" then
		return target.bar
	elseif move.aim == "LOWEST_HP" then
		return -target.hp
	elseif move.aim == "MARKED" then
		return if target.statuses.MARK then 1 else 0
	elseif move.aim then
		return if Query.isBackRow(target) == (move.aim == "BACK") then 1 else 0
	elseif move.target == "SPLASH_ENEMY" and move.hits == 0 then
		-- Only debuffs: reach as many as possible.
		local beside = 0
		for _, unit in Query.living(state, target.side) do
			beside += if math.abs(unit.slot - target.slot) == 1 then 1 else 0
		end
		return beside
	end
	return 0
end

-- Whether this is a good moment to hit a target, from its statuses; 0 for an ordinary one.
local function timing(state: BattleState, move: Types.MoveDef, target: Unit, chain: number): number
	if Query.protector(state, target) then
		return -3
	elseif target.statuses.SLEEP then
		return -2 -- let it sleep
	end
	for _, effect in move.effects do
		-- Don't spend a Freeze or Sleep where it can't land, or on someone who is out already.
		if effect.op == "STATUS" and (effect.status == "FREEZE" or effect.status == "SLEEP") then
			if target.statuses.STUN_IMMUNE or Query.isHelpless(target) then
				return -1
			end
		end
		-- The same for a Charm that is all the move does to its target.
		if effect.op == "STATUS" and effect.status == "CHARM" and move.hits == 0 then
			if target.statuses.STUN_IMMUNE or target.statuses.CHARM or Query.isHelpless(target) then
				return -1
			end
		end
	end
	if target.statuses.FREEZE then
		return if move.slot == "ATTACK" then -1 else 1 -- worth breaking with a big move only
	end
	return if target.statuses.MARK and chain > 0 then 1 else 0
end

local function pickEnemyTarget(state: BattleState, unit: Unit, action: Types.LegalAction): string
	local focusTable = state.options.focus
	local focus = if focusTable then focusTable[unit.side] else nil
	if focus and table.find(action.targets, focus) and not Query.protector(state, state.units[focus]) then
		return focus
	end

	local bestId = action.targets[1]
	local bestKey: { number }? = nil
	for _, id in action.targets do
		local target = state.units[id]
		local chain = #Chains.preview(state, unit, action.slot, target).chasers
		local advantage = Query.elementRelation(unit.element, target.element)
		-- Lexicographic: higher is better for each component.
		local move = unit.kit[action.slot]
		local key = {
			timing(state, move, target, chain),
			aimScore(state, move, target),
			chain,
			if unit.preyId == id then 1 else 0, -- a hunter stays on its prey
			advantage,
			-target.hp,
			-target.slot,
		}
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

-- A steal is held until somebody has half a bar to lose.
local function isWastedSteal(state: BattleState, unit: Unit, slot: Types.ActionSlot): boolean
	local first = unit.kit[slot].effects[1]
	if slot == "ATTACK" or not first or first.op ~= "BAR_STEAL" then
		return false
	end
	for _, enemy in Query.enemies(state, unit) do
		if enemy.bar >= 0.5 then
			return false
		end
	end
	return true
end

-- A big move on everyone is held while half of them or more are asleep.
local function wakesThem(state: BattleState, unit: Unit, slot: Types.ActionSlot): boolean
	local move = unit.kit[slot]
	if slot == "ATTACK" or move.target ~= "AOE_ENEMY" then
		return false
	end
	local enemies, asleep = Query.enemies(state, unit), 0
	for _, enemy in enemies do
		asleep += if enemy.statuses.SLEEP then 1 else 0
	end
	return asleep > 0 and asleep * 2 >= #enemies
end

function AI.choose(state: BattleState, unit: Unit): Types.TurnInput
	local bySlot: { [Types.ActionSlot]: Types.LegalAction } = {}
	for _, action in Targeting.legalActions(state, unit) do
		bySlot[action.slot] = action
	end
	local chosen: Types.LegalAction? = nil
	for _, slot in PRIORITY do
		local action = bySlot[slot]
		if
			action
			and not isWastedHeal(state, unit, slot)
			and not isWastedBuff(unit, slot)
			and not isWastedSteal(state, unit, slot)
			and not wakesThem(state, unit, slot)
		then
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
