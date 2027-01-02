--!strict
-- Gives a preview Page the server's real battle rules: tickets, a replay of
-- the player's inputs, and pay-out from that replay. Same steps as
-- src/server/Services/BattleService.

local BattleTickets = require("../../src/server/Lib/BattleTickets")
local Page = require("../../tools/ui/preview/Page")
local Replay = require("../../src/shared/Meta/Replay")
local Table = require("../../src/shared/Meta/Table")

export type Host = {
	seed: number, -- of the next battle
	tickets: { any }, -- every ticket handed out
	replays: { any }, -- the outcome of every finish
	refuse: { string }, -- answers for the next finishes instead of the real ones
	drop: number, -- this many finishes are paid but their answer gets lost
}

local BattleHost = {}

local PLAYER = 1
-- Battles with a lent team: leaving one costs nothing.
local LENT = { TRIAL = true, HERO_STORY = true }

-- Page.new with real battles, from the first screen on.
function BattleHost.page(options: Page.Options): (Page.Page, Host)
	local host: Host
	local opts = table.clone(options)
	opts.serve = function(server)
		host = BattleHost.install(server)
	end
	return Page.new(opts), host
end

function BattleHost.install(server: any): Host
	local plain = server.handle
	local tickets = BattleTickets.new(3600)
	local host: Host = { seed = 7, tickets = {}, replays = {}, refuse = {}, drop = 0 }

	local function finish(world: any, args: any): any
		local answered = BattleTickets.answer(tickets, PLAYER, args.battleId)
		if answered then
			return { ok = true, data = answered }
		end
		local live = BattleTickets.find(tickets, PLAYER, args.battleId, world.clock)
		if not live then
			return { ok = false, err = "BATTLE_NOT_FOUND" }
		end
		local replay: any = Replay.run(live.ticket, args.inputs)
		table.insert(host.replays, replay)
		if not replay.ok then
			return replay
		elseif world.clock - live.startedAt < replay.minSeconds then
			return { ok = false, err = "TOO_FAST" }
		end
		local outcome: any = {}
		for _, key in { "won", "maxCombo", "chases", "alliesLost", "rounds" } do
			outcome[key] = replay[key]
		end
		local settle = table.clone(outcome)
		local mode = live.ticket.mode
		local result: any
		if not mode then
			settle.stageId = live.ticket.stageId
			settle.team, settle.links = {}, replay.links
			for i, unit in live.ticket.teamA do
				settle.team[i] = unit.defId
			end
			result = server:run(world, "Stages.settle", settle, false)
		elseif mode.kind == "SPAR" then
			result = { ok = true, data = { stageId = live.ticket.stageId } }
		elseif mode.kind == "TRIAL" then
			local trial = { stageId = live.ticket.stageId, inputs = args.inputs }
			result = server:run(world, "Trials.settle", trial, false)
		elseif mode.kind == "HERO_STORY" then
			local story = { stageId = live.ticket.stageId, won = replay.won }
			result = server:run(world, "HeroStories.settle", story, false)
		elseif mode.kind == "MARGIN" then
			result = server:run(world, "Margins.settle", {
				battleId = live.ticket.battleId,
				won = replay.won,
				chases = replay.chases,
				rounds = replay.rounds,
				hp = replay.hp,
			}, false)
		elseif mode.kind == "GUILD" then
			result = server.guilds:settle(world, live.ticket, math.floor(replay.damage), replay)
		elseif mode.kind == "RAID" then
			settle.damage = replay.damage
			result = server.party:settle(world, live.ticket, settle)
		else
			settle.alliesLost = nil
			settle.battleId, settle.inputs = live.ticket.battleId, args.inputs
			result = server:run(world, "Arena.settle", settle, false)
		end
		if not result.ok then
			return result
		end
		local data = Table.clone(result.data)
		for key, value in outcome do
			data[key] = value
		end
		if live.ticket.stageId == "prologue" and replay.won then
			local prologue: any = server:run(world, "Ftue.finishPrologue", {}, false)
			for key, value in if prologue.ok then prologue.data else {} do
				data[key] = value
			end
		end
		BattleTickets.finish(tickets, PLAYER, args.battleId, data)
		return { ok = true, data = data }
	end

	server.handle = function(self: any, world: any, name: string, args: any): any
		local result: any
		if name == "Battle.begin" then
			local battleId = `battle{#host.tickets + 1}`
			result = if string.find(args.stageId, "^arena%-")
				then self:arenaBattle(world, args.stageId, battleId, host.seed)
				elseif string.find(args.stageId, "^raid%-") then self.party:begin(
					world,
					args.stageId,
					battleId,
					host.seed
				)
				elseif string.find(args.stageId, "^guild%-") then self:run(
					world,
					"Guild.begin",
					{ battleId = battleId, seed = host.seed },
					false
				)
				elseif string.find(args.stageId, "^trial%-") then self:run(
					world,
					"Trials.begin",
					{ stageId = args.stageId, battleId = battleId },
					false
				)
				elseif string.find(args.stageId, "^hero%-") then self:run(
					world,
					"HeroStories.begin",
					{ stageId = args.stageId, battleId = battleId, seed = host.seed },
					false
				)
				elseif string.find(args.stageId, "^margin%-") then self:run(
					world,
					"Margins.begin",
					{ stageId = args.stageId, battleId = battleId, seed = host.seed },
					false
				)
				else self:run(world, "Stages.begin", { stageId = args.stageId, seed = host.seed }, false)
			host.seed += 1
			if result.ok then
				local ticket = Table.clone(result.data)
				ticket.battleId = ticket.battleId or battleId
				table.insert(host.tickets, ticket)
				BattleTickets.start(tickets, PLAYER, ticket.battleId, ticket, world.clock)
				result = { ok = true, data = ticket }
			end
		elseif name == "Battle.finish" then
			local refusal = table.remove(host.refuse, 1)
			result = if refusal then { ok = false, err = refusal } else finish(world, args)
			if host.drop > 0 then
				host.drop -= 1
				error("the answer got lost")
			end
		elseif name == "Battle.abandon" then
			local left = BattleTickets.find(tickets, PLAYER, args.battleId, world.clock)
			BattleTickets.abandon(tickets, PLAYER, args.battleId)
			if left and left.ticket.mode and left.ticket.mode.kind == "RAID" then
				self.party:abandon(world, args.battleId)
			elseif left and left.ticket.mode and left.ticket.mode.kind == "GUILD" then
				self:run(world, "Guild.giveUp", { battleId = args.battleId }, false)
			elseif left and left.ticket.mode and left.ticket.mode.kind == "MARGIN" then
				self:run(world, "Margins.leave", { battleId = args.battleId }, false)
			elseif left and left.ticket.mode and not LENT[left.ticket.mode.kind] then
				self:run(world, "Arena.giveUp", { battleId = args.battleId }, false)
			elseif left and not left.ticket.mode and not left.settled then
				self:run(world, "Stages.leave", { stageId = left.ticket.stageId }, false)
			end
			result = { ok = true, data = {} }
		else
			return plain(self, world, name, args)
		end
		table.insert(self.requests, { name = name, args = args, result = result })
		return Table.clone(result)
	end
	return host
end

return BattleHost
