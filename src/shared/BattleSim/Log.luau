--!strict
-- BattleLogEvent constructor. Every event is a flat table with `type` plus fields;
-- the event list is the only thing the client needs to play a battle back.

local Types = require("./Types")

local Log = {}

function Log.emit(state: Types.BattleState, eventType: string, fields: { [string]: any }?)
	local event: Types.Event = if fields then table.clone(fields) else {}
	event.type = eventType
	table.insert(state.events, event)
end

return Log
