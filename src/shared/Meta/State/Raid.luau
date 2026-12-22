--!strict
-- Co-op raid: the part of a saved profile it owns. Saved to a DataStore, so the
-- rules at the top of Meta/Types apply. New fields need a default in `new`.
-- A raid itself lives on its server only (server/Lib/RaidRoom).

export type State = {
	day: number, -- UTC day `done` belongs to
	done: number, -- raids that paid that day
	week: number, -- week `gems` belongs to
	gems: { [string]: boolean }, -- difficulties that have paid their weekly gems
	gearDay: number, -- last day a boss gave its Masterwork item
	paid: { string }, -- ids of the last raids paid, newest last, so none pays twice
}

local Raid = {}

function Raid.new(): State
	return { day = 0, done = 0, week = 0, gems = {}, gearDay = 0, paid = {} }
end

return table.freeze(Raid)
