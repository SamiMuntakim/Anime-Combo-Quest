--!strict
-- The uploaded asset id of each song in assets/sounds/music (made by
-- make_music.py and make_world_music.py in tools/sound). While an id is 0, the song in `standIn` plays there;
-- without one (or if that one is 0 too) it is silence.

export type Song = {
	id: number,
	volume: number,
	once: number?, -- seconds, for one that doesn't loop
	standIn: string?,
}

local SongIds: { [string]: Song } = {
	plaza = { id = 0, volume = 0.5 },
	summon = { id = 0, volume = 0.5 },
	battle = { id = 0, volume = 0.5 },
	boss = { id = 0, volume = 0.5 },
	pvp = { id = 0, volume = 0.5 },
	festival = { id = 0, volume = 0.5, standIn = "plaza" },
	event = { id = 0, volume = 0.5, standIn = "battle" },
	raid = { id = 0, volume = 0.5, standIn = "boss" },
	boss_hard = { id = 0, volume = 0.5, standIn = "boss" },
	boss_editor = { id = 0, volume = 0.5, standIn = "boss_hard" },
	-- The worlds of the story, in chapter order
	harbor = { id = 0, volume = 0.5, standIn = "battle" },
	village = { id = 0, volume = 0.5, standIn = "battle" },
	court = { id = 0, volume = 0.5, standIn = "battle" },
	railway = { id = 0, volume = 0.5, standIn = "battle" },
	academy = { id = 0, volume = 0.5, standIn = "battle" },
	rampart = { id = 0, volume = 0.5, standIn = "battle" },
	city = { id = 0, volume = 0.5, standIn = "battle" },
	tournament = { id = 0, volume = 0.5, standIn = "battle" },
	keep = { id = 0, volume = 0.5, standIn = "battle" },
	blank = { id = 0, volume = 0.5, standIn = "battle" },
	-- Story scenes (Music.scene)
	scene_soft = { id = 0, volume = 0.35 },
	scene_tense = { id = 0, volume = 0.35 },
	-- After a battle
	victory = { id = 0, volume = 0.6, once = 7.3 },
	defeat = { id = 0, volume = 0.6, once = 7.8 },
}

return SongIds
