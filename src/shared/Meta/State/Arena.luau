--!strict
-- Async Arena: the part of a saved profile it owns. Saved to a DataStore, so the
-- rules at the top of Meta/Types apply. New fields need a default in `new`.

export type State = {}

local Arena = {}

function Arena.new(): State
	return {}
end

return table.freeze(Arena)
