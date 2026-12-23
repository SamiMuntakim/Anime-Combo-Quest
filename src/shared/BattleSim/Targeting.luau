--!strict
-- Which actions and targets are legal for a unit right now. Shared by the
-- server (to validate player input), the AI and the client UI.

local Query = require("./Query")
local Types = require("./Types")

type BattleState = Types.BattleState
type Unit = Types.Unit
type MoveDef = Types.MoveDef

local Targeting = {}

local ACTION_SLOTS: { Types.ActionSlot } = { "ATTACK", "SKILL", "ULT" }

local function aimsAtEnemies(rule: Types.TargetRule): boolean
	return rule == "SINGLE_ENEMY" or rule == "SPLASH_ENEMY" or rule == "AOE_ENEMY"
end

function Targeting.needsTarget(move: MoveDef): boolean
	local rule = move.target or "SINGLE_ENEMY"
	return aimsAtEnemies(rule) or rule == "SINGLE_ALLY"
end

-- Ids the player may pick as primary target. Whoever provoked the unit must be
-- targeted, or else Taunting enemies.
function Targeting.validTargets(state: BattleState, unit: Unit, move: MoveDef): { string }
	local rule = move.target or "SINGLE_ENEMY"
	local pool: { Unit }
	if aimsAtEnemies(rule) then
		local enemySide = Query.other(unit.side)
		local provoke = unit.statuses.PROVOKE
		local provoker = if provoke and provoke.sourceId then state.units[provoke.sourceId] else nil
		pool = if provoker and provoker.alive then { provoker } else Query.taunters(state, enemySide)
		if #pool == 0 then
			pool = Query.living(state, enemySide)
		end
	elseif rule == "SINGLE_ALLY" then
		pool = Query.allies(state, unit)
	else
		return {}
	end
	local ids = {}
	for _, u in pool do
		table.insert(ids, u.id)
	end
	return ids
end

-- Some battlefields allow no Ults in the first rounds.
function Targeting.ultsOpen(state: BattleState): boolean
	local field = state.options.field
	return field == nil or field.ultFrom == nil or state.round >= field.ultFrom
end

function Targeting.legalActions(state: BattleState, unit: Unit): { Types.LegalAction }
	local out = {}
	for _, slot in ACTION_SLOTS do
		if slot ~= "ATTACK" then
			if unit.statuses.SILENCE or unit.cooldowns[slot] > 0 then
				continue
			end
			if slot == "ULT" and not Targeting.ultsOpen(state) then
				continue
			end
		end
		local move: MoveDef? = unit.kit[slot]
		if not move then
			continue -- a mob without this move
		end
		local targets = Targeting.validTargets(state, unit, move)
		if Targeting.needsTarget(move) and #targets == 0 then
			continue
		end
		table.insert(out, { slot = slot, moveId = move.id, targets = targets })
	end
	return out
end

-- Primary target for moves that choose it themselves (SELF, LOWEST_HP_ALLY, AOE_ALLY).
function Targeting.autoPrimary(state: BattleState, unit: Unit, move: MoveDef): Unit
	if move.target == "LOWEST_HP_ALLY" then
		return Query.lowestHpAlly(state, unit) or unit
	end
	return unit
end

return Targeting
