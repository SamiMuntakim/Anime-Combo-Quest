--!strict
-- The one door for client requests: checks the limits and arguments, then
-- passes each request to the service that answers it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)
local Types = require(ReplicatedStorage.Shared.Meta.Types)

local BattleService = require("./BattleService")
local CommerceService = require("./CommerceService")
local PullNotices = require("./PullNotices")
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
	Remotes.request.OnServerInvoke = handle
end

return RequestService
