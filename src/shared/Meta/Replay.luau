--!strict
-- Plays a finished battle again from its ticket and the player's inputs. The
-- server pays out from this result and never from anything the client claims.
--
-- `inputs` holds one { slot, targetId? } per player turn that could act, in
-- order. Auto turns are in there too: the client sends what Auto picked.

local BattleSim = require("../BattleSim")
local Protocol = require("../Net/Protocol")

export type Outcome = {
	ok: true,
	won: boolean,
	maxCombo: number, -- longest chain by the player's team, in hits
	chases: number, -- by the player's team
	alliesLost: number,
	rounds: number,
	turns: number,
	minSeconds: number, -- a real client can't play it back faster than this
}
export type Failure = { ok: false, err: string }

local Replay = {}

-- In skip mode at 2x speed the client waits about 0.11 s a turn (Player.luau);
-- this leaves room for clocks that disagree a little.
Replay.MIN_SECONDS_PER_TURN = 0.08

local TEAM = 4
local SLOTS = { ATTACK = true, SKILL = true, ULT = true }

-- The sim checks that a target is legal, but ignores one given to a move that
-- picks its own, so that is refused here.
local function legal(awaiting: BattleSim.Awaiting, input: any): boolean
	if type(input) ~= "table" or not SLOTS[input.slot] then
		return false
	end
	for _, action in awaiting.actions do
		if action.slot == input.slot then
			if #action.targets == 0 then
				return input.targetId == nil
			end
			return table.find(action.targets, input.targetId) ~= nil
		end
	end
	return false
end

local function isPlayer(unitId: string): boolean
	return string.sub(unitId, 1, 1) == "A"
end

local function play(ticket: Protocol.BattleTicket, inputs: { any }): Outcome | Failure
	local options = table.clone(ticket.options)
	options.manual = { A = true }
	local state = BattleSim.new(ticket.teamA, ticket.teamB, ticket.seed, options)
	local maxCombo, chases, used = 0, 0, 0
	local awaiting: BattleSim.Awaiting? = nil
	-- Always ends: the sim stops at its round limit, and a waiting turn either
	-- gets a legal input or returns.
	while state.phase ~= "ENDED" do
		local input = nil
		if awaiting then
			used += 1
			input = inputs[used]
			if input == nil then
				return { ok = false, err = "MISSING_INPUT" }
			elseif not legal(awaiting, input) then
				return { ok = false, err = "ILLEGAL_INPUT" }
			end
			input = { slot = input.slot, targetId = input.targetId }
		end
		local events
		events, awaiting = BattleSim.step(state, input)
		for _, e in events do
			if e.type == "CHASE_TRIGGERED" and isPlayer(e.chaser) then
				chases += 1
				maxCombo = math.max(maxCombo, e.comboCount)
			end
		end
	end
	if used < #inputs then
		return { ok = false, err = "EXTRA_INPUT" }
	end
	local alliesLost = 0
	for _, id in state.sides.A do
		if not state.units[id].alive then
			alliesLost += 1
		end
	end
	return {
		ok = true,
		won = state.winner == "A",
		maxCombo = maxCombo,
		chases = chases,
		alliesLost = alliesLost,
		rounds = state.round,
		turns = state.turnCount,
		minSeconds = state.turnCount * Replay.MIN_SECONDS_PER_TURN,
	}
end

function Replay.run(ticket: Protocol.BattleTicket, inputs: any): Outcome | Failure
	if type(inputs) ~= "table" then
		return { ok = false, err = "BAD_INPUTS" }
	end
	local maxRounds = ticket.options.maxRounds or BattleSim.Config.MAX_ROUNDS
	if #inputs > maxRounds * TEAM then
		return { ok = false, err = "EXTRA_INPUT" }
	end
	local ok, result = pcall(play, ticket, inputs)
	return if ok then result else { ok = false, err = "REPLAY_FAILED" }
end

return table.freeze(Replay)
