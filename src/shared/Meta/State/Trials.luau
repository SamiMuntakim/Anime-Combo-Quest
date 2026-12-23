--!strict
-- Combo Trials: the part of a saved profile they own. Saved to a DataStore, so the
-- rules at the top of Meta/Types apply. New fields need a default in `new`.

export type State = {
	solved: { [string]: boolean }, -- trial id -> solved, and so paid
}

local Trials = {}

function Trials.new(): State
	return { solved = {} }
end

return table.freeze(Trials)
