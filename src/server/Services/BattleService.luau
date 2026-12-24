--!strict
-- Battles that pay out. The client plays a battle from a ticket and sends back
-- its inputs; the server replays the same battle and pays from its own result,
-- once per ticket.
--
-- MODES. Story, waves, events and the prologue go through Domains/Stages. Any
-- other mode registers itself once, before players join, and then gets the same
-- guarantees (server ticket, server replay, too-fast check, paid once, the same
-- answer when the client asks again):
--
--   BattleService.addMode("arena", {
--       begin  = function(player, stageId, battleId, seed) ... end,
--       settle = function(player, ticket, outcome, inputs) ... end,
--       leave  = function(player, ticket) ... end, -- optional
--   })
--
-- It then answers every stageId that starts with "arena-". The client begins,
-- finishes and leaves such a battle with the usual Battle.* requests.
--
--   begin   Returns a Result whose data is a Protocol.BattleTicket. Put
--           `battleId` in it, or the id of an older battle that goes on.
--           `ticket.mode` is for the client's Battle screen: Screens/Battle/Modes
--           says how it is shown. May yield.
--   settle  Gets the ticket and the server's own replay (Meta/Replay.Outcome);
--           `inputs` are legal by then. Pays, and returns the result data. If it
--           fails the client may finish again, so either pay everything or
--           nothing: one Meta action. After it succeeded it isn't called again
--           for this ticket. A server crash forgets tickets: what must survive
--           one has to be in the profile, saved by the same action.
--   leave   The player walked out on purpose before the battle was over.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)
local Replay = require(ReplicatedStorage.Shared.Meta.Replay)
local Types = require(ReplicatedStorage.Shared.Meta.Types)

local BattleTickets = require("../Lib/BattleTickets")
local SessionService = require("./SessionService")

type Result = Types.Result

export type Mode = {
	begin: (player: Player, stageId: string, battleId: string, seed: number) -> Result,
	settle: (player: Player, ticket: Protocol.BattleTicket, outcome: Replay.Outcome, inputs: { any }) -> Result,
	leave: ((player: Player, ticket: Protocol.BattleTicket) -> ())?,
}

local TICKET_LIFETIME = 3600
local MAX_SEED = 999_999_999 -- Meta.run takes numbers below 1e9

local BattleService = {}

local tickets = BattleTickets.new(TICKET_LIFETIME)
local random = Random.new()
local modes: { [string]: Mode } = {}

local function err(code: string): Result
	return { ok = false, err = code }
end

---------------------------------------------------------------------------
-- Story, waves, events, prologue
---------------------------------------------------------------------------

local STAGES: Mode = {
	begin = function(player, stageId, battleId, seed)
		local result = SessionService.run(player, "Stages.begin", { stageId = stageId, seed = seed })
		if result.ok then
			result.data.battleId = battleId
		elseif result.err == "WAVE_SPENT" then
			SessionService.run(player, "Stages.forfeit", {})
		end
		return result
	end,
	settle = function(player, ticket, outcome)
		local team = {}
		for i, unit in ticket.teamA do
			team[i] = unit.defId
		end
		return SessionService.run(player, "Stages.settle", {
			stageId = ticket.stageId,
			won = outcome.won,
			maxCombo = outcome.maxCombo,
			chases = outcome.chases,
			alliesLost = outcome.alliesLost,
			rounds = outcome.rounds,
			team = team,
			links = outcome.links,
		})
	end,
	leave = function(player, ticket)
		SessionService.run(player, "Stages.leave", { stageId = ticket.stageId })
	end,
}

local function modeOf(stageId: string): Mode
	return modes[string.match(stageId, "^(%a+)%-") or ""] or STAGES
end

---------------------------------------------------------------------------

function BattleService.addMode(prefix: string, mode: Mode)
	assert(not modes[prefix], `mode {prefix} is already there`)
	modes[prefix] = mode
end

function BattleService.begin(player: Player, stageId: string): Result
	local battleId, seed = HttpService:GenerateGUID(false), random:NextInteger(1, MAX_SEED)
	local result = modeOf(stageId).begin(player, stageId, battleId, seed)
	if result.ok then
		BattleTickets.start(tickets, player.UserId, result.data.battleId, result.data, os.clock())
	end
	return result
end

function BattleService.finish(player: Player, battleId: string, inputs: { any }): Result
	local answered = BattleTickets.answer(tickets, player.UserId, battleId)
	if answered then
		return { ok = true, data = answered }
	end
	local now = os.clock()
	local live = BattleTickets.find(tickets, player.UserId, battleId, now)
	if not live then
		return err("BATTLE_NOT_FOUND")
	end
	local ticket = live.ticket
	local replay: any = Replay.run(ticket, inputs)
	if not replay.ok then
		return replay
	end
	if now - live.startedAt < replay.minSeconds then
		return err("TOO_FAST")
	end

	if not live.settled then
		local settled = modeOf(ticket.stageId).settle(player, ticket, replay, inputs)
		if not settled.ok then
			return settled
		end
		live.settled = settled.data
	end
	local data = table.clone(live.settled)
	for _, key in { "won", "maxCombo", "chases", "alliesLost", "rounds" } do
		data[key] = replay[key]
	end
	if ticket.stageId == "prologue" and replay.won then
		-- Settling is remembered above, so a retry only runs this part.
		local prologue = SessionService.run(player, "Ftue.finishPrologue", {})
		if prologue.ok then
			for key, value in prologue.data do
				data[key] = value
			end
		elseif prologue.err ~= "ALREADY_DONE" then -- playing it again is fine, it just pays nothing
			return prologue
		end
	end
	BattleTickets.finish(tickets, player.UserId, battleId, data)
	return { ok = true, data = data }
end

function BattleService.abandon(player: Player, battleId: string): Result
	local live = BattleTickets.find(tickets, player.UserId, battleId, os.clock())
	BattleTickets.abandon(tickets, player.UserId, battleId)
	if live and not live.settled then
		local leave = modeOf(live.ticket.stageId).leave
		if leave then
			leave(player, live.ticket)
		end
	end
	return { ok = true, data = {} }
end

function BattleService.start()
	Players.PlayerRemoving:Connect(function(player)
		BattleTickets.forget(tickets, player.UserId)
	end)
end

return BattleService
