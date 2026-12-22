--!strict
-- The player's side of a battle ticket: runs the same BattleSim as the server
-- will, and keeps the list of inputs to send back. Every input is cleaned
-- before both, so the server's replay (Meta/Replay) can't come out differently.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleSim = require(ReplicatedStorage.Shared.BattleSim)
local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)
local Replay = require(ReplicatedStorage.Shared.Meta.Replay)

local Recorder = {}
Recorder.__index = Recorder

export type Recorder = typeof(setmetatable(
	{} :: {
		battleId: string,
		state: BattleSim.BattleState,
		awaiting: BattleSim.Awaiting?, -- whose input is needed
		inputs: { BattleSim.TurnInput },
	},
	Recorder
))

function Recorder.new(ticket: Protocol.BattleTicket): Recorder
	local options = table.clone(ticket.options)
	options.manual = { A = true }
	return setmetatable({
		battleId = ticket.battleId,
		state = BattleSim.new(ticket.teamA, ticket.teamB, ticket.seed, options),
		awaiting = nil :: BattleSim.Awaiting?,
		inputs = {},
	}, Recorder)
end

-- Exactly what the replay accepts: a move that picks its own target gets none.
-- Nil if the input isn't legal.
function Recorder.clean(awaiting: BattleSim.Awaiting, input: any): BattleSim.TurnInput?
	for _, action in awaiting.actions do
		if input and action.slot == input.slot then
			if #action.targets == 0 then
				return { slot = action.slot }
			elseif table.find(action.targets, input.targetId) then
				return { slot = action.slot, targetId = input.targetId }
			end
		end
	end
	return nil
end

-- Plays one turn. When `awaiting` is set, `input` is that unit's move; one that
-- isn't legal is replaced by what Auto would do.
function Recorder.step(self: Recorder, input: any): { BattleSim.Event }
	local events
	local awaiting = self.awaiting
	if awaiting then
		local legal = Recorder.clean(awaiting, input)
			or Recorder.clean(awaiting, BattleSim.suggest(self.state, awaiting.unitId))
		table.insert(self.inputs, legal :: BattleSim.TurnInput)
		events, self.awaiting = BattleSim.step(self.state, legal)
	else
		events, self.awaiting = BattleSim.step(self.state)
	end
	return events
end

function Recorder.over(self: Recorder): boolean
	return self.state.phase == "ENDED"
end

-- The server refuses a result sent sooner than this after the battle began.
function Recorder.minSeconds(self: Recorder): number
	return self.state.turnCount * Replay.MIN_SECONDS_PER_TURN
end

return Recorder
