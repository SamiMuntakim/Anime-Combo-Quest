--!strict
-- BattleSim: pure, deterministic combat engine. No Roblox APIs allowed in this
-- folder, so it runs identically on the server, on the client and under Lune.
--
--   local state = BattleSim.new(teamA, teamB, seed, options)
--   local events, awaiting, err = BattleSim.step(state, input?)   -- one turn
--   local state, log = BattleSim.run(teamA, teamB, seed, options) -- auto vs auto
--
-- `step` mutates `state`. Same (teams, seed, options, inputs) → same events.

local AI = require("@self/AI")
local Chains = require("@self/Chains")
local Config = require("@self/Config")
local Rng = require("@self/Rng")
local Targeting = require("@self/Targeting")
local Turn = require("@self/Turn")
local Types = require("@self/Types")

export type BattleState = Types.BattleState
export type TeamSnapshot = Types.TeamSnapshot
export type UnitSnapshot = Types.UnitSnapshot
export type BattleOptions = Types.BattleOptions
export type TurnInput = Types.TurnInput
export type Event = Types.Event
export type Awaiting = Types.Awaiting
export type Forecast = Types.Forecast
export type MoveDef = Types.MoveDef
export type PassiveDef = Types.PassiveDef

local BattleSim = {}

BattleSim.RULES_VERSION = 2
BattleSim.Config = Config
BattleSim.Rng = Rng

BattleSim.new = Turn.new
BattleSim.step = Turn.step

-- Runs a whole battle with both sides on AI (manual options are ignored).
function BattleSim.run(
	teamA: TeamSnapshot,
	teamB: TeamSnapshot,
	seed: number,
	options: BattleOptions?
): (BattleState, { Event })
	local opts: BattleOptions = if options then table.clone(options) else {}
	opts.manual = nil
	local state = Turn.new(teamA, teamB, seed, opts)
	local log: { Event } = {}
	while true do
		local events = Turn.step(state)
		table.move(events, 1, #events, #log + 1, log)
		if state.phase == "ENDED" then
			break
		end
	end
	return state, log
end

function BattleSim.legalActions(state: BattleState, unitId: string): { Types.LegalAction }
	return Targeting.legalActions(state, state.units[unitId])
end

function BattleSim.previewChain(
	state: BattleState,
	casterId: string,
	slot: Types.ActionSlot,
	targetId: string
): Types.ChainPreview
	return Chains.preview(state, state.units[casterId], slot, state.units[targetId])
end

-- An independent copy with its own dice, for trying things out.
function BattleSim.fork(state: BattleState, seed: number): BattleState
	local copy = table.clone(state)
	copy.units = {}
	for id, unit in state.units do
		local twin = table.clone(unit)
		twin.cooldowns = table.clone(unit.cooldowns)
		twin.statuses = {}
		for status, value in unit.statuses do
			(twin.statuses :: any)[status] = table.clone(value :: any)
		end
		copy.units[id] = twin
	end
	copy.events = {}
	copy.rng = Rng.new(seed)
	return copy
end

local FORECAST_ROLLS = 6

-- Plays the action out on copies of a battle that is waiting for this unit's
-- input. The copies roll their own dice, so this never gives away the real roll.
function BattleSim.forecast(
	state: BattleState,
	casterId: string,
	slot: Types.ActionSlot,
	targetId: string
): Types.Forecast
	assert(state.phase == "AWAIT_ACTION" and state.activeId == casterId, "forecast needs a unit waiting for input")
	local damage, defeats, blocks = 0, 0, 0
	-- `strikes`: how often the team's strike came after it.
	local chains: { [string]: { count: number, chasers: { string }, strikes: number } } = {}
	local usual = { count = 0, chasers = {} :: { string }, strikes = 0 }
	for roll = 1, FORECAST_ROLLS do
		local copy = BattleSim.fork(state, roll * 7919)
		local chasers = {}
		local blocked, strikes = false, 0
		for _, e in (Turn.step(copy, { slot = slot, targetId = targetId })) do
			if e.type == "HIT_LANDED" and e.target == targetId then
				damage += e.damage
			elseif e.type == "CHASE_TRIGGERED" then
				table.insert(chasers, e.chaser)
			elseif e.type == "TEAM_FINISH" then
				strikes += 1
			elseif e.type == "COMBO_STATE_BLOCKED" and e.target == targetId then
				blocked = true
			end
		end
		if not copy.units[targetId].alive then
			defeats += 1
		end
		blocks += if blocked and #chasers == 0 then 1 else 0
		local key = table.concat(chasers, ",")
		local chain = chains[key] or { count = 0, chasers = chasers, strikes = 0 }
		chains[key] = chain
		chain.count += 1
		chain.strikes += strikes
		if chain.count > usual.count then
			usual = chain
		end
	end
	return {
		chasers = usual.chasers,
		damage = math.floor(damage / FORECAST_ROLLS + 0.5),
		lethal = defeats == FORECAST_ROLLS,
		team = usual.strikes * 2 > usual.count,
		noLaunch = blocks * 2 > FORECAST_ROLLS,
	}
end

-- What the AI would do for a unit right now (used for auto mode hints).
function BattleSim.suggest(state: BattleState, unitId: string): TurnInput
	return AI.choose(state, state.units[unitId])
end

return BattleSim
