--!strict
-- The one door for client requests: checks the limits and arguments, then
-- passes each request to the service that answers it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)
local Types = require(ReplicatedStorage.Shared.Meta.Types)

local ArenaService = require("./ArenaService")
local AuctionService = require("./AuctionService")
local BattleService = require("./BattleService")
local CommerceService = require("./CommerceService")
local GuildService = require("./GuildService")
local LeaderboardService = require("./LeaderboardService")
local PullNotices = require("./PullNotices")
local RaidService = require("./RaidService")
local RateLimiter = require("../Lib/RateLimiter")
local Remotes = require("../Lib/Remotes")
local Requests = require("../Lib/Requests")
local SessionService = require("./SessionService")

type Result = Types.Result
type Caller = { limiter: RateLimiter.Limiter, locks: { [string]: boolean } }

local RequestService = {}

local callers: { [Player]: Caller } = {}

local function err(code: string): Result
	return { ok = false, err = code }
end

-- One for each entry in Protocol.SERVER_REQUESTS.
local HANDLERS: { [string]: (player: Player, args: any) -> Result } = {
	["Session.hello"] = function(player)
		return SessionService.hello(player)
	end,
	["Battle.begin"] = function(player, args)
		return BattleService.begin(player, args.stageId)
	end,
	["Battle.finish"] = function(player, args)
		return BattleService.finish(player, args.battleId, args.inputs)
	end,
	["Battle.abandon"] = function(player, args)
		return BattleService.abandon(player, args.battleId)
	end,
	["Arena.find"] = function(player)
		return ArenaService.find(player)
	end,
	["Arena.spar"] = function(player, args)
		return ArenaService.spar(player, args.userId)
	end,
	["Shop.prompt"] = function(player, args)
		return CommerceService.prompt(player, args.skuId, args.placement)
	end,
	["Shop.prices"] = function()
		return CommerceService.prices()
	end,
	["Gift.recipients"] = function(player)
		return CommerceService.giftRecipients(player)
	end,
	["Gift.prompt"] = function(player, args)
		return CommerceService.giftPrompt(player, args.skuId, args.userId)
	end,
	["Auction.browse"] = function(player, args)
		return AuctionService.browse(player, args, args.sort == "DEAR", args.page)
	end,
	["Auction.price"] = function(player, args)
		return AuctionService.price(player, args.kind, args.id)
	end,
	["Auction.sync"] = function(player)
		return AuctionService.sync(player)
	end,
	["Auction.sell"] = function(player, args)
		return AuctionService.sell(player, args.uid, args.price)
	end,
	["Auction.takeBack"] = function(player, args)
		return AuctionService.takeBack(player, args.listingId)
	end,
	["Auction.collect"] = function(player, args)
		return AuctionService.collect(player, args.listingId)
	end,
	["Auction.buy"] = function(player, args)
		return AuctionService.buy(player, args.listingId)
	end,
	["Raid.create"] = function(player, args)
		return RaidService.create(player, args.boss, args.difficulty)
	end,
	["Raid.join"] = function(player, args)
		return RaidService.join(player, args.raidId)
	end,
	["Raid.leave"] = function(player)
		return RaidService.leave(player)
	end,
	["Raid.ready"] = function(player)
		return RaidService.ready(player)
	end,
	["Raid.kick"] = function(player, args)
		return RaidService.kick(player, args.userId)
	end,
	["Raid.start"] = function(player)
		return RaidService.startRaid(player)
	end,
	["Raid.done"] = function(player)
		return RaidService.done(player)
	end,
	["Raid.cheer"] = function(player, args)
		return RaidService.cheer(player, args.emote)
	end,
	["Guild.sync"] = function(player)
		return GuildService.sync(player)
	end,
	["Guild.browse"] = function(player, args)
		return GuildService.browse(player, args.query)
	end,
	["Guild.top"] = function(player)
		return GuildService.top(player)
	end,
	["Guild.create"] = function(player, args)
		return GuildService.create(player, args.name, args.emblem, args.door)
	end,
	["Guild.join"] = function(player, args)
		return GuildService.join(player, args.guildId)
	end,
	["Guild.cancel"] = function(player)
		return GuildService.cancel(player)
	end,
	["Guild.leave"] = function(player)
		return GuildService.leave(player)
	end,
	["Guild.answer"] = function(player, args)
		return GuildService.answer(player, args.userId, args.answer == "YES")
	end,
	["Guild.remove"] = function(player, args)
		return GuildService.remove(player, args.userId)
	end,
	["Guild.officer"] = function(player, args)
		return GuildService.officer(player, args.userId)
	end,
	["Guild.lead"] = function(player, args)
		return GuildService.lead(player, args.userId)
	end,
	["Guild.edit"] = function(player, args)
		return GuildService.edit(player, args.emblem, args.door)
	end,
	["Guild.collect"] = function(player)
		return GuildService.collect(player)
	end,
	["Leaders.top"] = function(_, args)
		return LeaderboardService.request(args.board)
	end,
}

local function route(player: Player, name: string, args: any): Result
	local schema = Protocol.SERVER_REQUESTS[name]
	if not schema then
		local result = SessionService.runFromClient(player, name, args)
		if name == "Summon.pull" and result.ok then
			PullNotices.announce(player, result.data.pulls)
		end
		return result
	end
	if not Requests.validArgs(schema, args) then
		return err("BAD_ARGS")
	end
	return HANDLERS[name](player, args)
end

local function handle(player: Player, name: any, args: any): Result
	if not Requests.validName(name) then
		return err("BAD_ARGS")
	end
	local caller = callers[player]
	if not caller then
		if player.Parent ~= Players then
			return err("NOT_READY") -- already leaving
		end
		caller = { limiter = RateLimiter.new(), locks = {} }
		callers[player] = caller
	end
	if not Requests.allowed(caller.limiter, name, os.clock()) then
		return err("RATE_LIMITED")
	end
	local lock = Requests.lock(name)
	if lock then
		if caller.locks[lock] then
			return err("BUSY")
		end
		caller.locks[lock] = true
	end
	local ok, result = xpcall(route, debug.traceback, player, name, if args == nil then {} else args)
	if lock then
		caller.locks[lock] = false
	end
	if not ok then
		warn(`[RequestService] {name} failed: {result}`)
		return err("INTERNAL")
	end
	return result
end

function RequestService.start()
	Players.PlayerRemoving:Connect(function(player)
		callers[player] = nil
	end)
	Remotes.request.OnServerInvoke = function(player: Player, name: any, args: any): (Result, number)
		local result = handle(player, name, args)
		return result, SessionService.syncs(player)
	end
end

return RequestService
