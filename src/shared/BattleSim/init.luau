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
export type MoveDef = Types.MoveDef
export type PassiveDef = Types.PassiveDef

local BattleSim = {}

BattleSim.RULES_VERSION = 1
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

-- What the AI would do for a unit right now (used for auto mode hints).
function BattleSim.suggest(state: BattleState, unitId: string): TurnInput
	return AI.choose(state, state.units[unitId])
end

return BattleSim
