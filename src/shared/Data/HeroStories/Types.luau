--!strict
-- What a hero's file in this folder holds. Everything a writer needs is here and in
-- docs/worlds/hero-stories.md; tests/content/herostories checks it all.

local BattleTypes = require("../../BattleSim/Types")
local Scenes = require("../Scenes")

export type Place = "HARBOR" | "VILLAGE" | "YARD" | "TOWN"

export type EnemyDraft = {
	id: string, -- a mob of the Redwake or Duskveil crew
	hp: number?, -- times the episode's own `hp`
	atk: number?,
	passive: BattleTypes.PassiveDef?, -- a trick for this fight (docs/01-gameplay/enemy-toolbox.md)
}

export type EpisodeDraft = {
	name: string,
	text: string, -- one line for the page
	place: Place, -- backdrop and song
	tint: { number }?,
	team: { string }, -- left to right; the hero and three friends
	hurt: { [string]: number }?, -- unit id -> the share of HP it starts with
	enemies: { string | EnemyDraft },
	hp: number, -- tune both with `lune run tools/story_check`
	atk: number,
	field: BattleTypes.FieldDef?,
	-- The hero stands on the left and everyone else on the right, unless `side` says so.
	before: Scenes.Scene,
	after: Scenes.Scene,
	epilogue: Scenes.Scene?, -- the third episode's: how it all ended
	music: Scenes.Music?, -- of `before`
}

export type Draft = {
	name: string, -- of the whole story
	bio: string,
	title: { name: string, text: string, color: { number } }, -- the nameplate for finishing it
	episodes: { EpisodeDraft },
}

return nil
