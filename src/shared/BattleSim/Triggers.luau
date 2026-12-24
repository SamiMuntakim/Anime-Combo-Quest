--!strict
-- What boons (Types.Boon) do on their own, when something happens in the fight:
-- effects like those of a passive, run by the hero it is about. They launch nobody and
-- can't be dodged, so they never start or lengthen a chain.

local Boons = require("./Boons")
local Effects = require("./Effects")
local Log = require("./Log")
local Query = require("./Query")
local Statuses = require("./Statuses")
local Types = require("./Types")

type BattleState = Types.BattleState
type Unit = Types.Unit
type Side = Types.Side

local Triggers = {}

function Triggers.announce(state: BattleState, boon: Types.Boon, unit: Unit)
	Log.emit(state, "BOON_TRIGGERED", { boon = boon.id, name = boon.name, unit = unit.id })
end

local function bothStand(state: BattleState): boolean
	return #Query.living(state, "A") > 0 and #Query.living(state, "B") > 0
end

export type Moment = {
	n: number?, -- which chase it was, how long the chain was, or which round it is
	state: Types.ComboState?, -- the launch it is about
	slot: Types.KitSlot?,
}

local function due(rule: Types.BoonRule, on: Types.BoonMoment, moment: Moment): boolean
	local n = moment.n or 0
	if rule.on ~= on then
		return false
	elseif rule.slot and rule.slot ~= moment.slot then
		return false
	elseif rule.state and rule.state ~= moment.state then
		return false
	elseif rule.at and n ~= rule.at then
		return false
	elseif rule.from and n < rule.from then
		return false
	elseif rule.every and (n == 0 or n % rule.every ~= 0) then
		return false
	end
	return true
end

-- Runs everything this moment sets off. `by` is the hero whose doing it is (TARGETS is
-- `other`); if it has fallen meanwhile, the first of its side still standing takes over.
function Triggers.run(state: BattleState, side: Side, on: Types.BoonMoment, by: Unit?, other: Unit?, moment: Moment)
	for _, boon in Boons.of(state, side) do
		for _, rule in boon.when or {} do
			if not due(rule, on, moment) or not bothStand(state) then
				continue
			end
			local caster = if by and by.alive then by else Query.living(state, side)[1]
			Triggers.announce(state, boon, caster)
			Effects.runEffects(state, caster, boon.id, boon.name, rule.effects, other or caster)
		end
	end
end

-- For each enemy that fell in this side's action, and for those that fall because of it.
function Triggers.falls(state: BattleState, by: Unit)
	local seen: { [string]: boolean } = {}
	local again = #Boons.of(state, by.side) > 0
	while again do
		again = false
		for _, id in state.sides[Query.other(by.side)] do
			if state.units[id].fell and not seen[id] then
				seen[id], again = true, true
				Triggers.run(state, by.side, "KILL", by, nil, {})
			end
		end
	end
end

-- What was on the target before a chase hit it, for `spread`.
function Triggers.before(state: BattleState, side: Side, target: Unit): { [Types.StatusId]: Types.StatusInstance }
	local out = {}
	for _, boon in Boons.of(state, side) do
		local spread = boon.spread
		local status = if spread then target.statuses[spread.status] else nil
		if spread and status then
			out[spread.status] = table.clone(status)
		end
	end
	return out
end

-- A chase hit someone with these statuses: other enemies who don't have them get them,
-- the next one standing first.
function Triggers.spread(
	state: BattleState,
	chaser: Unit,
	target: Unit,
	had: { [Types.StatusId]: Types.StatusInstance }
)
	for _, boon in Boons.of(state, chaser.side) do
		local spread = boon.spread
		local status = if spread then had[spread.status] else nil
		if not spread or not status then
			continue
		end
		local left, told = spread.count, false
		local size = #state.sides[target.side]
		for step = 1, size - 1 do
			local unit = state.units[state.sides[target.side][(target.slot + step - 1) % size + 1]]
			if left > 0 and unit.alive and not unit.statuses[spread.status] and not Query.protector(state, unit) then
				if not told then
					told = true
					Triggers.announce(state, boon, chaser)
				end
				Statuses.apply(
					state,
					unit,
					spread.status,
					{ value = status.value, sourceId = chaser.id, duration = math.max(2, status.duration) }
				)
				left -= 1
			end
		end
	end
end

return Triggers
