--!strict
-- A Roblox event: handlers run in their own thread, in the order they connected.

local Signal = {}
Signal.__index = Signal

type Spawn = (fn: (...any) -> ...any, ...any) -> ()
type Connection = { Connected: boolean, fn: any, Disconnect: (self: any) -> () }

function Signal.new(spawnThread: Spawn)
	return setmetatable({ spawn = spawnThread, list = {} :: { Connection }, waiting = {} :: { thread } }, Signal)
end

export type Signal = typeof(Signal.new(nil :: any))

function Signal.Connect(self: Signal, fn: (...any) -> ...any): Connection
	assert(type(fn) == "function", "Connect needs a function")
	local connection: Connection
	connection = {
		Connected = true,
		fn = fn,
		Disconnect = function()
			connection.Connected = false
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
	for _, connection in table.clone(self.list) do
		if connection.Connected then
			self.spawn(connection.fn, ...)
		end
	end
	for _, thread in waiting do
		self.spawn(thread :: any, ...)
	end
end

function Signal.DisconnectAll(self: Signal)
	for _, connection in table.clone(self.list) do
		connection:Disconnect()
	end
end

return Signal
