--!strict
-- A small event for plain Luau values. Handlers run at once, each in its own
-- thread, so one that yields or fails can't hold up the others.

local Signal = {}
Signal.__index = Signal

export type Signal = typeof(setmetatable({} :: { handlers: { (...any) -> () } }, Signal))

function Signal.new(): Signal
	return setmetatable({ handlers = {} :: { (...any) -> () } }, Signal)
end

-- Returns a function that disconnects, ready for Scope.add.
function Signal.connect(self: Signal, fn: (...any) -> ()): () -> ()
	table.insert(self.handlers, fn)
	return function()
		local at = table.find(self.handlers, fn)
		if at then
			table.remove(self.handlers, at)
		end
	end
end

function Signal.fire(self: Signal, ...: any)
	for _, fn in table.clone(self.handlers) do
		if table.find(self.handlers, fn) then
			task.spawn(fn, ...)
		end
	end
end

return Signal
