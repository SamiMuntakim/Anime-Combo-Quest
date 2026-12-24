--!strict
-- A Roblox event: handlers run in their own thread, in the order they connected.
-- With SignalBehavior Deferred, which default.project.json asks for, they run at the
-- next resumption point: World.luau calls `flush` there.

local process = require("@lune/process")

local Signal = {}
Signal.__index = Signal

type Spawn = (fn: (...any) -> ...any, ...any) -> ()
type Connection = { Connected: boolean, dropped: boolean, fn: any, Disconnect: (self: any) -> () }

-- Set the environment variable SIGNALS=Immediate to try the other behaviour.
local DEFERRED = process.env.SIGNALS ~= "Immediate"
local DEEPEST = 10 -- events that set each other off; Roblox drops what comes after

local queue: { { run: () -> (), depth: number } } = {}
local depth = 0 -- of the handler that is running

-- Runs what is waiting, and what that sets off.
function Signal.flush()
	local at = 1
	while queue[at] do
		local entry = queue[at]
		at += 1
		depth = entry.depth
		entry.run()
		depth = 0
	end
	table.clear(queue)
end

function Signal.new(spawnThread: Spawn)
	return setmetatable({ spawn = spawnThread, list = {} :: { Connection }, waiting = {} :: { thread } }, Signal)
end

export type Signal = typeof(Signal.new(nil :: any))

function Signal.Connect(self: Signal, fn: (...any) -> ...any): Connection
	assert(type(fn) == "function", "Connect needs a function")
	local connection: Connection
	connection = {
		Connected = true,
		dropped = false,
		fn = fn,
		Disconnect = function()
			connection.Connected, connection.dropped = false, true
			local at = table.find(self.list, connection)
			if at then
				table.remove(self.list, at)
			end
		end,
	}
	table.insert(self.list, connection)
	return connection
end

function Signal.Once(self: Signal, fn: (...any) -> ...any): Connection
	local connection: Connection
	connection = self:Connect(function(...)
		connection:Disconnect()
		fn(...)
	end)
	return connection
end

function Signal.Wait(self: Signal): ...any
	table.insert(self.waiting, coroutine.running())
	return coroutine.yield()
end

function Signal.Fire(self: Signal, ...: any)
	local waiting = self.waiting
	self.waiting = {}
	local list = table.clone(self.list)
	if not DEFERRED then
		for _, connection in list do
			if connection.Connected then
				self.spawn(connection.fn, ...)
			end
		end
		for _, thread in waiting do
			self.spawn(thread :: any, ...)
		end
		return
	elseif #list + #waiting == 0 then
		return
	elseif depth >= DEEPEST then
		error("Maximum event re-entrancy depth exceeded", 2)
	end
	local args = table.pack(...)
	local entry = {
		depth = depth + 1,
		run = function()
			for _, connection in list do
				-- Disconnect drops what is waiting; destroying the instance doesn't.
				if not connection.dropped then
					self.spawn(connection.fn, table.unpack(args, 1, args.n))
				end
			end
			for _, thread in waiting do
				self.spawn(thread :: any, table.unpack(args, 1, args.n))
			end
		end,
	}
	table.insert(queue, entry)
end

function Signal.DisconnectAll(self: Signal)
	for _, connection in table.clone(self.list) do
		connection.Connected = false
	end
	table.clear(self.list)
end

return Signal
