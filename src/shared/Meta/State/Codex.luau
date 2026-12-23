--!strict
-- The Codex: the part of a saved profile it owns. Saved to a DataStore, so the
-- rules at the top of Meta/Types apply. New fields need a default in `new`.
--
-- First wins of story stages aren't in here: they are read from `story.stars`, so
-- whoever has finished a stage has its pages, also for enemies added later.

export type State = {
	-- Enemy id -> battles won against it besides those first wins, never more than
	-- its secret needs. 0: met, but not beaten yet.
	beaten: { [string]: number },
	claimed: { [string]: boolean }, -- goal id
	fresh: { string }, -- pages found since the player last looked, newest last
}

local Codex = {}

function Codex.new(): State
	return { beaten = {}, claimed = {}, fresh = {} }
end

return table.freeze(Codex)
