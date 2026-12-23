--!strict
-- What the file of one townsperson holds. How to add a person, a line or an errand:
-- docs/01-gameplay/townsfolk.md.

local BattleTypes = require("../../BattleSim/Types")
local Counters = require("../../Meta/Counters")

-- A plain text is said by the person the file is about. Anyone else is named:
-- { "LEAD", "text" }. The third entry is a mood of Data/Scenes.
export type Words = string | { string }

-- Won battles that count for an errand; everything that is there must be true of the
-- same battle. Story stages (Hard Mode too), waves and event stages.
export type Win = {
	stage: string?,
	unit: string?, -- was in the team
	element: BattleTypes.Element?, -- somebody of it was in the team
	link: { string }?, -- { first, second }: the second unit chased a hit of the first
	flawless: boolean?, -- nobody of the team fell
	rounds: number?, -- won within this many
	combo: number?, -- with a chain of this many hits
}

-- One of the three.
export type Goal = {
	target: number,
	count: Counters.CounterId?, -- goes up by `target` from the moment the errand is taken
	best: Counters.CounterId?, -- has ever reached `target`
	win: Win?, -- `target` such battles, from the moment the errand is taken
}

export type ErrandDraft = {
	id: string, -- never reuse or rename: claims are saved by it
	after: string, -- story stage that has to be won first; the errand before it, too
	flag: string?, -- skipped while this feature is switched off (Meta/Flags)
	text: string, -- the task, for the player's list
	goal: Goal,
	ask: { Words },
	thanks: { Words },
	reward: { [string]: number }, -- resources; the last errand also gives the title
}

export type TalkDraft = {
	after: string, -- the story stage it waits for. One talk a stage, in story order
	lines: { Words },
}

export type Draft = {
	unit: string, -- whose art and voice: a mob, or CREASE
	name: string,
	role: string, -- a few words under the name
	after: string, -- moves in once this stage is won
	away: { from: string, to: string }?, -- gone between these two wins
	idle: { string }, -- said again and again once there is nothing new
	talks: { TalkDraft },
	errands: { ErrandDraft },
	title: { id: string, name: string, text: string, color: { number } },
}

return nil
