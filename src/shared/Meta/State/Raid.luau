--!strict
-- Co-op raid: the part of a saved profile it owns. Saved to a DataStore, so the
-- rules at the top of Meta/Types apply. New fields need a default in `new`.

export type State = {}

local Raid = {}

function Raid.new(): State
	return {}
end

return table.freeze(Raid)
