--!strict
-- Social plaza: the part of a saved profile it owns. Saved to a DataStore, so the
-- rules at the top of Meta/Types apply. New fields need a default in `new`.

export type State = {}

local Hub = {}

function Hub.new(): State
	return {}
end

return table.freeze(Hub)
