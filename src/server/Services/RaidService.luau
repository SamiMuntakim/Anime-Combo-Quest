--!strict
-- Co-op raids on this server: lobbies, the shared boss (Lib/RaidRoom), battles
-- against it (a BattleService mode), and paying everyone who fought.
--
-- Nothing is used up until a raid pays, so if the server closes in the middle
-- the raid simply never happened. Paying is one Meta action keyed by the raid's
-- id. Someone who has left by then gets it as a message in their save, and is
-- paid wherever they play next.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ftue = require(ReplicatedStorage.Shared.Meta.Domains.Ftue)
local Plaza = require(ReplicatedStorage.Shared.Data.Plaza)
local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)
local Raid = require(ReplicatedStorage.Shared.Meta.Domains.Raid)
local Raids = require(ReplicatedStorage.Shared.Data.Raids)
local Snapshot = require(ReplicatedStorage.Shared.Content.Snapshot)
local Table = require(ReplicatedStorage.Shared.Meta.Table)
local Teams = require(ReplicatedStorage.Shared.Meta.Domains.Teams)
local Types = require(ReplicatedStorage.Shared.Meta.Types)

local BattleService = require("./BattleService")
local RaidRoom = require("../Lib/RaidRoom")
local SessionService = require("./SessionService")

type Result = Types.Result

local TICK = 0.5
local RETRY = 5 -- seconds between tries to pay someone
local MESSAGE = "RAID_REWARD"

local RaidService = {}

local state = RaidRoom.new(Raids :: any)
local sent: { [Player]: Protocol.RaidLive } = {} -- what each client knows
local tried: { [RaidRoom.Member]: number } = setmetatable({}, { __mode = "k" }) :: any -- when we last tried to pay them

local function answer(code: string?): Result
	return if code then { ok = false, err = code } else { ok = true, data = {} }
end

local function now(): number
	return workspace:GetServerTimeNow()
end

-- nil if raids are open to this player.
local function closed(player: Player): string?
	local session, ctx = SessionService.get(player), SessionService.ctx(player)
	if not session or not ctx then
		return "NOT_READY"
	elseif not ctx.flags.RAIDS then
		return "FEATURE_OFF"
	end
	return if Raid.isOpen(session.profile, ctx) then nil else "RAID_LOCKED"
end

local function who(player: Player): RaidRoom.Who
	local p = (SessionService.get(player) :: SessionService.Session).profile
	local unit = p.roster[p.teams.showcase]
	return {
		userId = player.UserId,
		name = player.DisplayName,
		unitId = p.teams.showcase,
		skin = if unit then unit.skin else nil,
		power = Snapshot.teamPower(p, Teams.active(p).slots),
	}
end

-- Tells every client what changed.
local function publish()
	for _, player in Players:GetPlayers() do
		if closed(player) then
			continue
		end
		local view = RaidRoom.view(state, player.UserId)
		if not Table.equal(sent[player], view) and SessionService.sendRaid(player, view) then
			sent[player] = view
		end
	end
end

---------------------------------------------------------------------------
-- Requests
---------------------------------------------------------------------------

-- Ultra is for the end of the story, unless a friend opens it.
local function tooBig(player: Player, difficulty: string): string?
	local session = SessionService.get(player)
	return if difficulty == "ULTRA" and not (session and Ftue.unlocked(session.profile, "RAID_ULTRA"))
		then "RAID_ULTRA_LOCKED"
		else nil
end

function RaidService.create(player: Player, difficulty: string): Result
	if not Raids.difficulties[difficulty] then
		return answer("BAD_ARGS")
	end
	local code = closed(player)
		or tooBig(player, difficulty)
		or RaidRoom.create(state, HttpService:GenerateGUID(false), Raids.boss(now()).id, difficulty, who(player))
	publish()
	return answer(code)
end

function RaidService.join(player: Player, raidId: string): Result
	local code = closed(player) or RaidRoom.join(state, raidId, who(player))
	publish()
	return answer(code)
end

function RaidService.leave(player: Player): Result
	RaidRoom.leave(state, player.UserId)
	publish()
	return answer(nil)
end

function RaidService.ready(player: Player): Result
	local code = RaidRoom.ready(state, player.UserId)
	publish()
	return answer(code)
end

function RaidService.kick(player: Player, userId: number): Result
	local code = RaidRoom.kick(state, player.UserId, userId)
	local other = Players:GetPlayerByUserId(userId)
	if not code and other and other ~= player then
		SessionService.notify(other, { kind = "RAID", text = "That raid party closed your spot. Join another one!" })
	end
	publish()
	return answer(code)
end

function RaidService.startRaid(player: Player): Result
	local code = closed(player)
	if code then
		return answer(code)
	end
	local room
	code, room = RaidRoom.start(state, player.UserId, function(userId)
		local other = Players:GetPlayerByUserId(userId)
		local session = if other then SessionService.get(other) else nil
		return if session then Raid.unitsLeft(session.profile, {}) else 0
	end, now())
	for _, member in if room then room.members else {} do
		local other = Players:GetPlayerByUserId(member.who.userId)
		if other and room then
			SessionService.run(other, "Raid.started", {
				boss = room.boss,
				difficulty = room.difficulty,
				party = room.party,
			})
		end
	end
	publish()
	return answer(code)
end

function RaidService.done(player: Player): Result
	local code = RaidRoom.done(state, player.UserId, now())
	publish()
	return answer(code)
end

function RaidService.cheer(player: Player, emote: string): Result
	if not table.find(Plaza.EMOTES, emote) then
		return answer("BAD_ARGS")
	end
	local code = RaidRoom.cheer(state, player.UserId, emote)
	publish()
	return answer(code)
end

---------------------------------------------------------------------------
-- Battles
---------------------------------------------------------------------------

-- "raid-<team>", see Domains/Raid.lineup. A battle that is still open goes first,
-- exactly as it was: the same boss, the same dice.
local function begin(player: Player, stageId: string, battleId: string, seed: number): Result
	local room, member = RaidRoom.of(state, player.UserId)
	if not room or not member then
		return answer("RAID_GONE")
	elseif member.battle then
		return { ok = true, data = member.battle.ticket }
	elseif not RaidRoom.canBegin(room, now()) then
		return answer("RAID_OVER")
	end
	local result = SessionService.run(player, "Raid.begin", {
		stageId = stageId,
		battleId = battleId,
		seed = seed,
		raidId = room.id,
		boss = room.boss,
		difficulty = room.difficulty,
		hp = room.hp,
		max = room.max,
		spent = member.spent,
	})
	if result.ok then
		local units = {}
		for i, unit in result.data.teamA do
			units[i] = unit.defId
		end
		RaidRoom.begin(member, result.data, units)
		publish()
	end
	return result
end

local function settle(player: Player, ticket: any, outcome: any): Result
	local damage, room = RaidRoom.finish(state, player.UserId, ticket.battleId, outcome, now())
	if damage then
		SessionService.run(player, "Raid.fought", { maxCombo = outcome.maxCombo, chases = outcome.chases })
		publish()
	end
	return {
		ok = true,
		data = {
			stageId = ticket.stageId,
			damage = damage or 0,
			counted = damage ~= nil, -- false: the raid ended without this battle
			hp = if room then room.hp else 0,
			max = ticket.mode.max,
		},
	}
end

local function leaveBattle(player: Player, ticket: any)
	RaidRoom.abandon(state, player.UserId, ticket.battleId, now())
	publish()
end

---------------------------------------------------------------------------
-- Paying
---------------------------------------------------------------------------

local function noteReward(userId: number, raidId: string, reward: any)
	for _, room in state.rooms do
		for _, member in room.members do
			if room.id == raidId and member.who.userId == userId then
				member.paid, member.reward = true, reward
			end
		end
	end
end

-- True once this player has been paid for this raid, now or before.
local function settleFor(player: Player, args: any): boolean
	local result = SessionService.run(player, "Raid.settle", args)
	if result.ok then
		noteReward(player.UserId, args.raidId, result.data)
	end
	return result.ok or result.err == "ALREADY_CLAIMED"
end

local function pay(room: RaidRoom.Room, member: RaidRoom.Member)
	if os.clock() - (tried[member] or -RETRY) < RETRY then
		return
	end
	tried[member] = os.clock()
	local args = {
		raidId = room.id,
		boss = room.boss,
		difficulty = room.difficulty,
		tier = Raid.tier(member.damage, room.fair).id,
		won = room.won,
		party = room.party,
	}
	local player = Players:GetPlayerByUserId(member.who.userId)
	if player and SessionService.get(player) then
		member.paid = settleFor(player, args)
	elseif not player then
		task.spawn(function()
			if SessionService.sendMessage(member.who.userId, { kind = MESSAGE, args = args }) then
				member.paid = true
			end
		end)
	end
	if member.paid then
		tried[member] = nil
	end
end

---------------------------------------------------------------------------

function RaidService.start()
	BattleService.addMode("raid", { begin = begin, settle = settle, leave = leaveBattle })
	SessionService.onMessage(MESSAGE, function(player, message)
		return settleFor(player, message.args)
	end)
	SessionService.onReady(function(player)
		RaidRoom.comeBack(state, player.UserId)
	end)
	Players.PlayerRemoving:Connect(function(player)
		sent[player] = nil
		RaidRoom.vanish(state, player.UserId)
	end)
	task.spawn(function()
		while true do
			task.wait(TICK)
			for _, due in RaidRoom.tick(state, now()) do
				pay(due.room, due.member)
			end
			publish()
		end
	end)
end

return RaidService
