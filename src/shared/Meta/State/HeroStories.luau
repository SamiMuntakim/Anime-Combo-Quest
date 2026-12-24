--!strict
-- Hero Stories: the part of a saved profile they own. Saved to a DataStore, so the
-- rules at the top of Meta/Types apply. New fields need a default in `new`.

export type State = {
	won: { [string]: number }, -- unit id -> episodes won, and so paid; they are won in order
}

local HeroStories = {}

function HeroStories.new(): State
	return { won = {} }
end

return table.freeze(HeroStories)
