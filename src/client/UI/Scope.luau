--!strict
-- Things to undo when a screen closes: connections, subscriptions, timers.

export type Undo = (() -> ()) | RBXScriptConnection | Instance | thread

local Scope = {}
Scope.__index = Scope

export type Scope = typeof(setmetatable({} :: { list: { Undo }, closed: boolean }, Scope))

function Scope.new(): Scope
	return setmetatable({ list = {} :: { Undo }, closed = false }, Scope)
end

local function undo(entry: Undo)
	local kind = typeof(entry)
	if kind == "function" then
		(entry :: () -> ())()
	elseif kind == "Instance" then
		(entry :: Instance):Destroy()
	elseif kind == "thread" then
		pcall(task.cancel, entry :: thread)
	else
		(entry :: RBXScriptConnection):Disconnect()
	end
end

-- Returns what was given, so calls can be wrapped. A closed scope undoes at once.
function Scope.add<T>(self: Scope, entry: T): T
	if self.closed then
		undo(entry :: any)
	else
		table.insert(self.list, entry :: any)
	end
	return entry
end

function Scope.clean(self: Scope)
	self.closed = true
	local list = self.list
	self.list = {}
	for i = #list, 1, -1 do
		undo(list[i])
	end
end

return Scope
