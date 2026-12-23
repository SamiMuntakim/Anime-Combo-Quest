--!strict
-- Social plaza: the part of a saved profile it owns. Saved to a DataStore, so the
-- rules at the top of Meta/Types apply. New fields need a default in `new`.
-- Finished errands are claims in the life counters, like achievements.

-- `from`: the counter when the errand was taken. `done`: battles that counted.
export type Taken = { from: number, done: number }

export type State = {
	heard: { [string]: number }, -- townsperson -> how far into the story their last heard talk is
	errands: { [string]: Taken }, -- errand id -> under way, at most one a person
}

local Hub = {}

function Hub.new(): State
	return { heard = {}, errands = {} }
end

return table.freeze(Hub)
