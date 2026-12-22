--!strict
-- Battles that pay out. The client plays a battle from a ticket and sends back
-- its inputs; the server replays the same battle and pays from its own result,
-- once per ticket.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Replay = require(ReplicatedStorage.Shared.Meta.Replay)
local Types = require(ReplicatedStorage.Shared.Meta.Types)

local BattleTickets = require("../Lib/BattleTickets")
local SessionService = require("./SessionService")

type Result = Types.Result

local TICKET_LIFETIME = 3600
local MAX_SEED = 999_999_999 -- Meta.run takes numbers below 1e9

local BattleService = {}

local tickets = BattleTickets.new(TICKET_LIFETIME)
local random = Random.new()

local function err(code: string): Result
	return { ok = false, err = code }
end

function BattleService.begin(player: Player, stageId: string): Result
	local result = SessionService.run(player, "Stages.begin", {
		stageId = stageId,
		seed = random:NextInteger(1, MAX_SEED),
	})
	if not result.ok then
		return result
	end
	local ticket = table.clone(result.data)
	ticket.battleId = HttpService:GenerateGUID(false)
	BattleTickets.start(tickets, player.UserId, ticket.battleId, ticket, os.clock())
	return { ok = true, data = ticket }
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
		local settled = SessionService.run(player, "Stages.settle", {
			stageId = ticket.stageId,
			won = replay.won,
			maxCombo = replay.maxCombo,
			chases = replay.chases,
			alliesLost = replay.alliesLost,
			rounds = replay.rounds,
		})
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
	BattleTickets.abandon(tickets, player.UserId, battleId)
	return { ok = true, data = {} }
end

function BattleService.start()
	Players.PlayerRemoving:Connect(function(player)
		BattleTickets.forget(tickets, player.UserId)
	end)
end

return BattleService
