--!strict
-- The Margins: the part of a saved profile they own. Saved to a DataStore, so the
-- rules at the top of Meta/Types apply. New fields need a default in `new`; fields of a
-- run need one where they are read, because a run may be older than they are.
-- Nothing in here is a seed: whatever is still to come hasn't been rolled yet, so
-- knowing the save gives nothing away.

export type Place = {
	kind: string, -- Data/Margins.Kind
	to: { number }, -- places of the next row it leads to
	foes: string?, -- of a fight: a line-up, see Content/MarginFight
	field: string?, -- of an elite fight
}
export type Boon = { id: string, level: number }
export type Fight = {
	kind: string, -- FIGHT, ELITE or BOSS
	foes: string, -- a line-up, or the boss
	field: string?,
	seed: number, -- rolled once: trying again after a crash is the same fight
	begun: boolean,
	battle: string?, -- the last battle begun for it; only that one counts
}
export type Run = {
	id: string,
	heat: number,
	team: { string }, -- Content/ArenaTeam, as it was when the run began
	power: number,
	hp: { number }, -- by place in the team, in thousandths of max HP
	boss: string,
	map: { { Place } },
	row: number, -- where the team is; 0 before the first
	at: number, -- place in that row
	-- PICK a boon, choose the way on the MAP, FIGHT, EVENT, its RESULT, REST
	step: string,
	boons: { Boon }, -- stains too
	offer: { string }?,
	fight: Fight?,
	event: string?,
	result: { text: string, boons: { Boon }, lost: { string }, pages: number }?, -- how the event went
	met: { string }, -- events of this run
	marks: { string }, -- what later events may remember
	won: number, -- fights
	pages: number, -- paid in this run
	breaks: number, -- fights that were cut off
	spare: boolean, -- Spare Page is used up
}
export type Last = {
	won: boolean,
	heat: number,
	boss: string,
	row: number,
	fights: number,
	pages: number,
	team: { string },
	boons: { Boon },
	opened: number?, -- the smudge level this win opened
	milestones: { string }, -- reached with it
}

export type State = {
	week: number, -- week `pages` belongs to
	pages: number, -- paid that week
	run: Run?,
	last: Last?, -- how the last run ended, until the player has seen it
	heat: number, -- the highest open
	runs: number,
	wins: number,
	bosses: { [string]: number }, -- times beaten
	best: number, -- the highest heat won at; -1 for none
	claimed: { [string]: boolean }, -- milestones paid
	found: { [string]: boolean }, -- boons the player has had
}

local Margins = {}

function Margins.new(): State
	return {
		week = 0,
		pages = 0,
		run = nil,
		last = nil,
		heat = 0,
		runs = 0,
		wins = 0,
		bosses = {},
		best = -1,
		claimed = {},
		found = {},
	}
end

return table.freeze(Margins)
