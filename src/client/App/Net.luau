--!strict
-- The client's side of Net/Protocol: one request function, and the Sync
-- messages that keep App/Store up to date.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require("./Signal")
local Store = require("./Store")

local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)
local Types = require(ReplicatedStorage.Shared.Meta.Types)

type Result = Types.Result

local Net = {}

Net.notice = Signal.new() -- fires { kind, text } from the server

local TIMEOUT = 12 -- seconds
local LONG: { [string]: number } = {
	["Session.hello"] = 60, -- waits for the save to load
	["Battle.finish"] = 30, -- replays the battle
	["Auction.sell"] = 45, -- these wait for the save, and longer when Roblox is slow
	["Auction.buy"] = 45,
	["Auction.takeBack"] = 20,
}

local request: RemoteFunction? = nil

-- Asks the server and yields for its answer. Never errors: a lost connection or
-- no answer in time is { ok = false, err = "TIMEOUT" }.
function Net.request(name: string, args: { [string]: any }?): Result
	local remote = request
	if not remote then
		return { ok = false, err = "NOT_READY" }
	end
	local thread = coroutine.running()
	local settled = false
	local function settle(result: Result)
		if not settled then
			settled = true
			task.spawn(thread, result)
		end
	end
	task.defer(function()
		local ok, result = pcall(function(): any
			return remote:InvokeServer(name, args or {})
		end)
		if ok and type(result) == "table" then
			settle(result)
		else
			settle({ ok = false, err = "TIMEOUT" })
		end
	end)
	task.delay(LONG[name] or TIMEOUT, settle, { ok = false, err = "TIMEOUT" } :: Result)
	return coroutine.yield()
end

-- Finds the remotes, starts listening and says hello. Yields until the whole
-- profile is here; `failed` is called after each try that didn't work.
function Net.start(failed: (attempt: number) -> ())
	local folder = ReplicatedStorage:WaitForChild(Protocol.FOLDER)
	request = folder:WaitForChild(Protocol.REQUEST) :: RemoteFunction
	local sync = folder:WaitForChild(Protocol.SYNC) :: RemoteEvent
	sync.OnClientEvent:Connect(function(message: Protocol.Sync)
		Store.apply(message)
		if message.notice then
			Net.notice:fire(message.notice)
		end
	end)
	local attempt = 0
	while not Store.ready do
		attempt += 1
		local result = Net.request("Session.hello")
		if result.ok then
			Store.waitReady()
		else
			failed(attempt)
			task.wait(2)
		end
	end
end

return Net
