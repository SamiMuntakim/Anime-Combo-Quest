--!strict
-- What the server allows before it runs a request: how often, one at a time or
-- not, and what the arguments may look like. Pure, so tests cover all of it.

local RateLimiter = require("./RateLimiter")

local Requests = {}

local GENERAL: RateLimiter.Rule = { rate = 10, burst = 20 }

-- On top of the general limit.
local LIMITS: { [string]: RateLimiter.Rule } = {
	["Summon.pull"] = { rate = 1, burst = 2 },
	["Codes.redeem"] = { rate = 5 / 60, burst = 5 },
	["Session.hello"] = { rate = 0.2, burst = 3 }, -- sends the whole profile
	["Battle.begin"] = { rate = 1, burst = 3 },
	["Battle.finish"] = { rate = 1, burst = 3 }, -- replays a whole battle
	["Arena.find"] = { rate = 0.5, burst = 4 }, -- may read several DataStore keys
	["Shop.prompt"] = { rate = 1, burst = 3 },
	["Shop.prices"] = { rate = 1, burst = 3 },
	["Gift.recipients"] = { rate = 1, burst = 3 },
	["Gift.prompt"] = { rate = 1, burst = 3 },
	["Leaders.top"] = { rate = 1, burst = 4 },
	["Auction.browse"] = { rate = 2, burst = 8 }, -- may read several MemoryStore maps
	["Auction.price"] = { rate = 1, burst = 6 },
	["Auction.sync"] = { rate = 0.2, burst = 3 },
	["Auction.sell"] = { rate = 0.5, burst = 3 },
	["Auction.takeBack"] = { rate = 1, burst = 5 },
	["Auction.collect"] = { rate = 1, burst = 5 },
	["Auction.buy"] = { rate = 0.2, burst = 4 },
	["Raid.create"] = { rate = 0.5, burst = 3 },
	["Raid.join"] = { rate = 1, burst = 4 },
	["Raid.ready"] = { rate = 2, burst = 6 },
	["Raid.cheer"] = { rate = 0.5, burst = 3 }, -- everyone in the raid sees it
	["Guild.sync"] = { rate = 0.2, burst = 3 }, -- these read or write a DataStore
	["Guild.browse"] = { rate = 0.5, burst = 5 },
	["Guild.top"] = { rate = 0.5, burst = 4 },
	["Guild.create"] = { rate = 0.1, burst = 4 },
	["Guild.join"] = { rate = 0.2, burst = 4 },
	["Guild.cancel"] = { rate = 0.2, burst = 3 },
	["Guild.leave"] = { rate = 0.1, burst = 2 },
	["Guild.answer"] = { rate = 0.5, burst = 6 },
	["Guild.remove"] = { rate = 0.5, burst = 4 },
	["Guild.officer"] = { rate = 0.5, burst = 4 },
	["Guild.lead"] = { rate = 0.2, burst = 2 },
	["Guild.edit"] = { rate = 0.2, burst = 4 },
	["Guild.collect"] = { rate = 1, burst = 3 },
}

-- Two requests with the same lock never run at once for one player. Anything
-- not listed here may change the profile and shares the "state" lock.
local LOCKS: { [string]: string } = {
	["Session.hello"] = "", -- waits for the save to load, so it must not block others
	["Shop.prices"] = "",
	["Gift.recipients"] = "",
	["Leaders.top"] = "",
	["Raid.cheer"] = "",
	["Shop.prompt"] = "prompt",
	["Gift.prompt"] = "prompt",
	-- These wait for saves, so they must not hold up the rest of the game.
	["Auction.browse"] = "",
	["Auction.price"] = "",
	["Auction.sync"] = "auction",
	["Auction.sell"] = "auction",
	["Auction.takeBack"] = "auction",
	["Auction.collect"] = "auction",
	["Auction.buy"] = "auction",
	["Guild.browse"] = "",
	["Guild.top"] = "",
	["Guild.create"] = "guild",
	["Guild.join"] = "guild",
	["Guild.cancel"] = "guild",
	["Guild.leave"] = "guild",
	["Guild.answer"] = "guild",
	["Guild.remove"] = "guild",
	["Guild.officer"] = "guild",
	["Guild.lead"] = "guild",
	["Guild.edit"] = "guild",
	["Guild.collect"] = "guild",
	["Guild.sync"] = "guild",
}

local MAX_STRING = 64
local MAX_INPUTS = 200
local MAX_WHOLE = 2 ^ 53 -- user ids go past 2^32
local INPUT_SLOTS = { ATTACK = true, SKILL = true, ULT = true }

function Requests.allowed(limiter: RateLimiter.Limiter, name: string, now: number): boolean
	if not RateLimiter.take(limiter, "general", GENERAL, now) then
		return false
	end
	local rule = LIMITS[name]
	return rule == nil or RateLimiter.take(limiter, name, rule, now)
end

-- nil = can run alongside anything.
function Requests.lock(name: string): string?
	local lock = LOCKS[name] or "state"
	return if lock == "" then nil else lock
end

function Requests.validName(name: any): boolean
	return type(name) == "string" and #name <= MAX_STRING
end

local function validString(value: any): boolean
	return type(value) == "string" and #value <= MAX_STRING and utf8.len(value) ~= nil
end

local function validInput(input: any): boolean
	if type(input) ~= "table" then
		return false
	end
	for key in input do
		if key ~= "slot" and key ~= "targetId" then
			return false
		end
	end
	return type(input.slot) == "string"
		and INPUT_SLOTS[input.slot] == true
		and (input.targetId == nil or validString(input.targetId))
end

local function validInputs(value: any): boolean
	if type(value) ~= "table" or #value > MAX_INPUTS then
		return false
	end
	local n = 0
	for _, input in value do
		n += 1
		if n > MAX_INPUTS or not validInput(input) then
			return false
		end
	end
	return n == #value -- no gaps and no other keys
end

local KINDS: { [string]: (any) -> boolean } = {
	string = validString,
	number = function(value: any): boolean
		return type(value) == "number" and value % 1 == 0 and math.abs(value) <= MAX_WHOLE
	end,
	inputs = validInputs,
}

function Requests.validArgs(schema: { [string]: string }, args: any): boolean
	if type(args) ~= "table" then
		return false
	end
	for key in args do
		if type(key) ~= "string" or not schema[key] then
			return false
		end
	end
	for key, kind in schema do
		if not KINDS[kind](args[key]) then
			return false
		end
	end
	return true
end

return table.freeze(Requests)
