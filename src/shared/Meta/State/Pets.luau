--!strict
-- Pets: the part of a saved profile it owns. Saved to a DataStore, so the
-- rules at the top of Meta/Types apply. New fields need a default in `new`.

export type Pet = {
	petId: string,
	level: number, -- 1..Pets.MAX_LEVEL
	hearts: number, -- towards the next level
	favorite: boolean,
	origin: string, -- ledger source that made it
	paidDerived: boolean, -- it, or a pet fused into it, came from a purchase
	createdAt: number,
}

export type State = {
	owned: { [string]: Pet }, -- by uid
	active: string, -- uid of the one that helps the team; "" for none
	found: { [string]: boolean }, -- pet ids ever owned
	-- The Den. Tracks are battles won after `since` (-1: not open yet), minus those
	-- `spent`. `taken` are the pets hatched in `week`.
	den: { since: number, spent: number, week: number, taken: { [string]: boolean } },
}

local Pets = {}

function Pets.new(): State
	return {
		owned = {},
		active = "",
		found = {},
		den = { since = -1, spent = 0, week = -1, taken = {} },
	}
end

return table.freeze(Pets)
