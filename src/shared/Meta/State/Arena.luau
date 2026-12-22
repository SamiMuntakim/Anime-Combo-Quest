--!strict
-- Async Arena: the part of a saved profile it owns. Saved to a DataStore, so the
-- rules at the top of Meta/Types apply. New fields need a default in `new`.

-- Somebody to fight. Teams are in the short form of Content/ArenaTeam.
export type Rival = {
	userId: number, -- 0: a training rival
	name: string,
	rating: number,
	power: number,
	team: { string },
}

-- A started battle that isn't decided. It is here until it is won, lost or
-- given up, so a crash neither eats the ticket nor hides a defeat.
export type Battle = {
	id: string,
	stageId: string,
	revenge: boolean,
	rival: Rival,
	team: { string },
	seed: number,
	tries: number, -- how often it was started
}

-- One finished battle, with everything needed to watch it again.
export type Record = {
	id: string,
	at: number,
	attack: boolean, -- false: they attacked this player
	won: boolean, -- by this player
	change: number, -- of this player's rating
	rival: Rival,
	team: { string }, -- this player's
	seed: number,
	inputs: string, -- the attacker's moves, see Meta/Replay
	revenged: boolean,
}

export type State = {
	season: number, -- 0 before the first visit
	rating: number,
	best: number, -- highest rating this season
	record: number, -- highest rating ever
	wins: number, -- attacks this season
	losses: number,
	day: number, -- the UTC day `tickets` is for
	tickets: number,
	defence: { string }, -- unit ids; empty: whatever team is active
	opponents: { Rival }, -- the three on offer; empty: new ones are needed
	matched: number, -- power of the team they were picked for
	battle: Battle?,
	history: { Record }, -- newest first
	unseen: number, -- records of defences the player hasn't looked at
	-- How much of the server's list of defences (Lib/ArenaBoard) is in here.
	taken: { count: number, season: number, change: number },
}

local Arena = {}

function Arena.new(): State
	return {
		season = 0,
		rating = 1000,
		best = 1000,
		record = 1000,
		wins = 0,
		losses = 0,
		day = -1,
		tickets = 0,
		defence = {},
		opponents = {},
		matched = 0,
		battle = nil,
		history = {},
		unseen = 0,
		taken = { count = 0, season = 0, change = 0 },
	}
end

return table.freeze(Arena)
