--!strict
-- The shape of a story scene, for everyone who writes one. The texts are in
-- Data/Story/<World>.luau; docs/01-gameplay/story-bible.md has the voice and a
-- full example; tests/content/story checks every line against LIMITS.

export type Line = {
	who: string, -- CREASE, LEAD, EDITOR, or the id of a unit, mob or raid boss
	text: string,
	mood: Mood?, -- how it is said; most lines need none
	side: Side?, -- where they stand; default: LEAD and CREASE left, others right
}
export type Mood = "SHAKE" | "WHISPER" | "SHOUT"
export type Side = "LEFT" | "RIGHT"
export type Scene = { Line }
export type Music = "soft" | "tense"

-- `after` plays after the first win only. `music` is the song of `before`; every
-- other scene has the soft one.
export type StageScenes = { before: Scene?, after: Scene?, music: Music? }

local Scenes = {}

-- Speakers without an entry in Data/Fighters.
--   CREASE  the paper crane
--   LEAD    the first fighter of the player's team, whoever that is
--   EDITOR  a stand-in with a blank page for a face, until chapter 10
Scenes.CAST = table.freeze({ CREASE = true, LEAD = true, EDITOR = true }) :: { [string]: boolean }

Scenes.MOODS = table.freeze({ SHAKE = true, WHISPER = true, SHOUT = true }) :: { [string]: boolean }
Scenes.SIDES = table.freeze({ LEFT = true, RIGHT = true }) :: { [string]: boolean }
Scenes.MUSIC = table.freeze({ soft = true, tense = true }) :: { [string]: boolean }

Scenes.MIN_LINES, Scenes.MAX_LINES = 2, 5
Scenes.MAX_LETTERS = 90 -- a line
Scenes.MIN_STAGES, Scenes.MAX_STAGES = 4, 6 -- with scenes, in a chapter

return table.freeze(Scenes)
