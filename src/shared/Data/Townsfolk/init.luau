--!strict
-- The people who move to the plaza as worlds are saved: what they say, the errands
-- they have, and where they stand. One file each; this module checks nothing, it only
-- spells their words out as scenes (Data/Scenes) and adds up their rewards.
-- Rules: Meta/Domains/Town. How to add to it: docs/01-gameplay/townsfolk.md.

local MetaTypes = require("../Meta/Types")
local Scenes = require("./Scenes")
local StageData = require("./Stages")
local Types = require("@self/Types")

export type Win = Types.Win
export type Goal = Types.Goal

export type Talk = { after: string, mark: number, lines: Scenes.Scene }
export type Errand = {
	id: string,
	person: string,
	index: number,
	last: boolean, -- the end of their chain
	after: string,
	flag: string?,
	text: string,
	goal: Goal,
	ask: Scenes.Scene,
	thanks: Scenes.Scene,
	reward: MetaTypes.Reward,
}
export type Person = {
	id: string,
	unit: string,
	name: string,
	role: string,
	after: string,
	away: { from: string, to: string }?,
	idle: { Scenes.Scene },
	talks: { Talk }, -- in story order
	errands: { Errand },
	title: { id: string, name: string, text: string, color: { number } },
}

-- In the order they move in. The ids are saved.
local FILES: { { id: string, draft: any } } = {
	{ id = "crease", draft = require("@self/crease") },
	{ id = "doc", draft = require("@self/doc") },
	{ id = "pip", draft = require("@self/pip") },
	{ id = "fortythree", draft = require("@self/fortythree") },
	{ id = "snooze", draft = require("@self/snooze") },
	{ id = "pemberton", draft = require("@self/pemberton") },
	{ id = "ladle", draft = require("@self/ladle") },
	{ id = "wallflower", draft = require("@self/wallflower") },
	{ id = "lou", draft = require("@self/lou") },
	{ id = "rust", draft = require("@self/rust") },
	{ id = "bob", draft = require("@self/bob") },
}

-- How far into the story a stage is; talks are heard in this order.
local function markOf(stageId: string): number
	local stage = StageData.get(stageId)
	assert(stage and stage.chapter and stage.index and not stage.hard, `no story stage {stageId}`)
	return stage.chapter * 100 + stage.index
end

local function scene(unit: string, words: { Types.Words }): Scenes.Scene
	local out: Scenes.Scene = {}
	for i, word in words do
		out[i] = if type(word) == "string"
			then { who = unit, text = word }
			else { who = word[1], text = word[2], mood = word[3] :: any }
	end
	return out
end

local byId: { [string]: Person } = {}
local order: { string } = {}
local errands: { [string]: Errand } = {}
local names: { [string]: string } = {} -- mob id -> what this person is called

for _, file in FILES do
	local draft = file.draft :: Types.Draft
	local person: Person = {
		id = file.id,
		unit = draft.unit,
		name = draft.name,
		role = draft.role,
		after = draft.after,
		away = draft.away,
		idle = {},
		talks = {},
		errands = {},
		title = draft.title,
	}
	for i, line in draft.idle do
		person.idle[i] = scene(draft.unit, { line })
	end
	for i, talk in draft.talks do
		person.talks[i] = { after = talk.after, mark = markOf(talk.after), lines = scene(draft.unit, talk.lines) }
	end
	for i, errand in draft.errands do
		local last = i == #draft.errands
		local made: Errand = {
			id = errand.id,
			person = file.id,
			index = i,
			last = last,
			after = errand.after,
			flag = errand.flag,
			text = errand.text,
			goal = errand.goal,
			ask = scene(draft.unit, errand.ask),
			thanks = scene(draft.unit, errand.thanks),
			reward = { resources = errand.reward, cosmetics = if last then { draft.title.id } else nil },
		}
		assert(not errands[errand.id], `duplicate errand id {errand.id}`)
		errands[errand.id] = made
		person.errands[i] = made
	end
	byId[file.id] = person
	table.insert(order, file.id)
	names[draft.unit] = draft.name
end

return table.freeze({
	byId = table.freeze(byId),
	order = table.freeze(order),
	errands = table.freeze(errands), -- by id
	names = table.freeze(names),
})
