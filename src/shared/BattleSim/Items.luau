--!strict
-- When the unique items a unit wears do something in battle (Data/Gear). What belongs to a
-- move is in Effects: the parts that only change a number, and `onFirstHit`.

local Effects = require("./Effects")
local Types = require("./Types")

type BattleState = Types.BattleState
type Unit = Types.Unit

local Items = {}

function Items.battleStart(state: BattleState, unit: Unit)
	for _, item in unit.items or {} do
		if item.onBattleStart then
			Effects.runItem(state, unit, item, item.onBattleStart, unit)
		end
	end
end

function Items.chased(state: BattleState, unit: Unit, target: Unit)
	for _, item in unit.items or {} do
		if item.onChase and target.alive then
			Effects.runItem(state, unit, item, item.onChase, target)
		end
	end
end

-- Both return whether anything happened.
function Items.allyFell(state: BattleState, unit: Unit): boolean
	local acted = false
	for _, item in unit.items or {} do
		if item.onAllyDefeated then
			Effects.runItem(state, unit, item, item.onAllyDefeated, unit)
			acted = true
		end
	end
	return acted
end

function Items.hurt(state: BattleState, unit: Unit): boolean
	if not unit.alive or unit.itemHurt then
		return false
	end
	for _, item in unit.items or {} do
		local below = item.onBelow
		if below and unit.hp < unit.maxHp * below.share then
			unit.itemHurt = true
			Effects.runItem(state, unit, item, below.effects, unit)
			return true
		end
	end
	return false
end

return Items
