--!strict
-- The uploaded asset id of each song in assets/sounds/music (made by
-- tools/sound/make_music.py). While an id is 0 that song is silence.

export type Song = { id: number, volume: number, once: number? } -- seconds, for one that doesn't loop

local SongIds: { [string]: Song } = {
	plaza = { id = 0, volume = 0.5 },
	summon = { id = 0, volume = 0.5 },
	battle = { id = 0, volume = 0.5 },
	boss = { id = 0, volume = 0.5 },
	pvp = { id = 0, volume = 0.5 },
	victory = { id = 0, volume = 0.6, once = 7.3 },
	defeat = { id = 0, volume = 0.6, once = 7.8 },
}

return SongIds
