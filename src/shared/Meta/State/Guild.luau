--!strict
-- Guild: the part of a saved profile it owns. Saved to a DataStore, so the rules at the
-- top of Meta/Types apply. New fields need a default in `new`. The guild itself is a
-- record of its own (server/Lib/GuildBook).

-- What the player did for the guild they are in, in one week.
export type Work = { points: number, damage: number, attacks: number }

-- A started attack on the boss. It is here until it is over, so a crash doesn't eat it.
export type Battle = { id: string, week: number, team: { string }, seed: number, tries: number }

export type State = {
	id: string, -- "" without a guild
	asked: string, -- a guild that was asked to let the player in
	leftAt: number, -- 0: never, or sent away
	weeks: { [string]: Work }, -- by week number: this one and the last
	day: number, -- UTC day `today` belongs to
	today: { [string]: number }, -- Data/Guilds.Source -> times it counted
	attackDay: number, -- last day an attack was started
	battle: Battle?,
	claimed: { [string]: boolean }, -- "<week>:CHEST:<tier>", "<week>:BOSS:<tier>"
}

local Guild = {}

function Guild.new(): State
	return {
		id = "",
		asked = "",
		leftAt = 0,
		weeks = {},
		day = -1,
		today = {},
		attackDay = -1,
		battle = nil,
		claimed = {},
	}
end

return table.freeze(Guild)
