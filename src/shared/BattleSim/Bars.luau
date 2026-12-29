--!strict
-- Turn bars: who acts next. Every bar fills with its unit's speed, and whoever has a full
-- one acts and starts over. Rounds are a clock beside it: one lasts as long as a unit with
-- Config.BASE_SPEED needs for a turn, whatever happens to the bars.
--
-- A bar goes from 0 to 1. With the head start slot 1 begins further along than slot 4, so
-- teams of the same speed take turns by slot, the opener's side first.

local Config = require("./Config")
local Log = require("./Log")
local Query = require("./Query")
local Types = require("./Types")

type BattleState = Types.BattleState
type Unit = Types.Unit
type Side = Types.Side

local Bars = {}

local CLOSE = 1e-9 -- times this near to each other are the same
Bars.SHOWN = 9 -- entries in the list of who comes next
Bars.ROUND = "ROUND" -- stands in that list where a new round begins

-- Where a slot's bar begins.
function Bars.start(state: BattleState, slot: number): number
	local on = state.options.headStart
	if on == nil then
		on = Config.HEAD_START
	end
	return if on then Config.HEAD_START_FIRST - Config.HEAD_START_STEP * (slot - 1) else 0
end

-- Rounds until this bar is full.
local function wait(unit: Unit, bar: number): number
	return math.max(0, (1 - bar) * Config.BASE_SPEED / Query.effectiveSpd(unit))
end

-- Opener slot 1 → other slot 1 → opener slot 2 → ...: who goes first when two are ready at once.
function Bars.order(state: BattleState): { string }
	local order = {}
	for slot = 1, 4 do
		for _, side in { state.opener, Query.other(state.opener) } do
			local id = state.sides[side][slot]
			if id then
				table.insert(order, id)
			end
		end
	end
	return order
end

type Clock = { bars: { [string]: number }, time: number, round: number }

-- Lets time pass until somebody is ready or a round begins. Returns the unit, or nil for a round.
local function advance(state: BattleState, clock: Clock): Unit?
	local first: Unit? = nil
	local soonest = math.huge
	for _, id in state.turnOrder do
		local unit = state.units[id]
		if unit.alive then
			local needed = wait(unit, clock.bars[id])
			if needed < soonest - CLOSE then
				first, soonest = unit, needed
			end
		end
	end
	local toRound = clock.round - clock.time
	local rounds = toRound < soonest - CLOSE
	local passed = if rounds then toRound else soonest
	for _, id in state.turnOrder do
		local unit = state.units[id]
		if unit.alive then
			clock.bars[id] = math.min(1, clock.bars[id] + passed * Query.effectiveSpd(unit) / Config.BASE_SPEED)
		end
	end
	if rounds then
		clock.time = clock.round -- exactly, so nothing adds up over a long battle
		clock.round += 1
		return nil
	end
	clock.time += passed
	return first
end

local function read(state: BattleState): Clock
	local bars = {}
	for id, unit in state.units do
		bars[id] = unit.bar
	end
	return { bars = bars, time = state.clock, round = state.round }
end

-- Goes on to the next turn, whose unit is returned, or up to a new round (nil). The caller
-- counts the round.
function Bars.advance(state: BattleState): Unit?
	local clock = read(state)
	local unit = advance(state, clock)
	state.clock = clock.time
	for id, bar in clock.bars do
		state.units[id].bar = bar
	end
	if unit then
		unit.bar = 0
	end
	return unit
end

-- Who comes next if nothing changes, `state.activeId` first, with Bars.ROUND between rounds.
function Bars.upcoming(state: BattleState): { string }
	local out = { state.activeId }
	local clock = read(state)
	while #out < Bars.SHOWN do
		local unit = advance(state, clock)
		if unit then
			clock.bars[unit.id] = 0
		end
		table.insert(out, if unit then unit.id else Bars.ROUND)
		if #Query.living(state, "A") + #Query.living(state, "B") == 0 then
			break
		end
	end
	return out :: { string }
end

-- Every living unit's bar, for the screen. The unit whose turn it is has a full one.
function Bars.all(state: BattleState): { [string]: number }
	local out = {}
	for id, unit in state.units do
		if unit.alive then
			out[id] = if id == state.activeId then 1 else unit.bar
		end
	end
	return out
end

-- The side that has to wait longer for its first turn; the one that doesn't open, if both wait the same.
function Bars.laterSide(state: BattleState): Side
	local first: { [Side]: number } = { A = math.huge, B = math.huge }
	for _, unit in state.units do
		first[unit.side] = math.min(first[unit.side], wait(unit, unit.bar))
	end
	if math.abs(first.A - first.B) <= CLOSE then
		return Query.other(state.opener)
	end
	return if first.A > first.B then "A" else "B"
end

local function set(state: BattleState, unit: Unit, bar: number, by: Unit)
	local before = unit.bar
	unit.bar = math.clamp(bar, 0, 1)
	if unit.bar ~= before then
		Log.emit(state, "BAR_CHANGED", {
			target = unit.id,
			by = by.id,
			amount = unit.bar - before,
			bar = unit.bar,
			order = Bars.upcoming(state),
		})
	end
end

-- What is left of a push or a steal against this unit.
local function resisted(unit: Unit, amount: number): number
	return amount * (1 - (unit.barResist or 0))
end

-- Fills (above zero) or empties a unit's bar. Only what an enemy takes away can be resisted.
function Bars.change(state: BattleState, unit: Unit, amount: number, by: Unit)
	if unit.alive then
		local change = if amount < 0 and unit.side ~= by.side then resisted(unit, amount) else amount
		set(state, unit, unit.bar + change, by)
	end
end

-- Takes up to `amount` off an enemy's bar and hands it to the thief's allies: whoever acts
-- soonest is filled up first, then the next. Never takes more than they can hold. Alone, the
-- thief keeps it.
function Bars.steal(state: BattleState, unit: Unit, amount: number, by: Unit)
	if not unit.alive or unit.side == by.side then
		return
	end
	local takers: { Unit } = {}
	for _, ally in Query.allies(state, by) do
		if ally ~= by then
			table.insert(takers, ally)
		end
	end
	if #takers == 0 then
		table.insert(takers, by)
	end
	table.sort(takers, function(a: Unit, b: Unit): boolean
		local x, y = wait(a, a.bar), wait(b, b.bar)
		return if math.abs(x - y) <= CLOSE then a.slot < b.slot else x < y
	end)
	local room = 0
	for _, ally in takers do
		room += 1 - ally.bar
	end
	local left = math.min(resisted(unit, amount), unit.bar, room)
	set(state, unit, unit.bar - left, by)
	for _, ally in takers do
		local given = math.min(left, 1 - ally.bar)
		set(state, ally, ally.bar + given, by)
		left -= given
	end
end

return Bars
