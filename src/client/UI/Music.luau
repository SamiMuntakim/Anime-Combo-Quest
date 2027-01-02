--!strict
-- Background music. One song at a time; changing it crossfades. App/Shell says
-- which screen is up, the Battle screen which battle, and a story scene asks for
-- its own song while it lasts. A song that isn't uploaded yet is played by its
-- `standIn` (UI/SongIds), so a new one never makes a place silent.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Motion = require("./Motion")
local SongIds = require("./SongIds")
local WaveCrews = require(ReplicatedStorage.Shared.Data.WaveCrews)

local Music = {}

-- By screen. The Battle screen picks its own; anything not here is the town's.
Music.SCREENS = { Home = "plaza", Summon = "summon" } :: { [string]: string }
-- By the first part of the stage id, like Battle/Arenas. Anything not here that
-- isn't a story stage has the general song, or the first boss song.
Music.BATTLES = { arena = "pvp", raid = "raid", guild = "raid" } :: { [string]: string }
Music.PLACES = { event = "event" } :: { [string]: string } -- these have the boss song for their bosses
-- By chapter: "s3-07" and "h3-07" are in the third.
Music.WORLDS = { "harbor", "village", "court", "railway", "academy", "rampart", "city", "tournament", "keep", "blank" }
Music.BOSSES = {
	"boss",
	"boss",
	"boss",
	"boss",
	"boss",
	"boss_hard",
	"boss_hard",
	"boss_hard",
	"boss_hard",
	"boss_hard",
}
Music.LAST = { chapter = 10, stage = 10, song = "boss_editor" }
Music.SCENES = { soft = "scene_soft", tense = "scene_tense" }

-- Whether the town is decorated. App/Shell answers it.
Music.festive = function(): boolean
	return false
end

local FADE = 0.9 -- seconds, between songs
local STING_FADE = 0.2 -- before the short ones after a battle
local DUCKED = 0.2 -- of the usual volume
local DUCK_FADE = 0.4

type Track = {
	name: string,
	sound: Sound,
	level: number,
	full: number,
	speed: number,
	leaving: boolean,
	kept: boolean?, -- a scene cut in: it pauses, and goes on from there afterwards
}

local group: SoundGroup? = nil
local tracks: { Track } = {} -- the current one last; the others are fading out
local current: string? = nil
local scenes: { { song: string } } = {} -- the story scenes that are on, the newest last
local waiting = "plaza" -- what goes on after them
local volume, ducks, duck = 0.6, 0, 1

local function step(home: SoundGroup, dt: number)
	local goal = if ducks > 0 then DUCKED else 1
	local change = dt / DUCK_FADE
	duck += math.clamp(goal - duck, -change, change)
	home.Volume = volume * duck
	for i = #tracks, 1, -1 do
		local track = tracks[i]
		local move = track.speed * dt
		track.level = math.clamp(track.level + (if track.leaving then -move else move), 0, 1)
		track.sound.Volume = track.full * track.level
		if track.leaving and track.level == 0 then
			if not track.kept then
				track.sound:Destroy()
				table.remove(tracks, i)
			elseif track.sound.IsPlaying then
				track.sound:Pause()
			end
		end
	end
end

local function start(): SoundGroup
	local made = Instance.new("SoundGroup")
	made.Name = "Music"
	made.Volume = volume
	made.Parent = SoundService
	group = made
	local last = 0
	Motion.loop(made, function(t)
		step(made, t - last)
		last = t
	end, true)
	return made
end

local function change(name: string, seconds: number)
	local home = group or start()
	local back: Track? = nil
	for _, track in tracks do
		if #scenes == 0 then
			if track.kept and track.name == name then
				back = track
			end
			track.kept = nil -- the scenes are over: what else was cut off is gone
		elseif not track.leaving then
			-- Not a scene's own song, nor a short one.
			track.kept = track.name == waiting and track.sound.Looped
		end
		track.leaving, track.speed = true, 1 / seconds
	end
	current = name
	if back then
		table.remove(tracks, table.find(tracks, back) :: number)
		table.insert(tracks, back)
		back.leaving = false
		if not back.sound.IsPlaying then
			back.sound:Resume()
		end
		return
	end
	local song = SongIds[name]
	if song.id == 0 then
		return -- not uploaded yet
	end
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = `rbxassetid://{song.id}`
	sound.Looped = song.once == nil
	sound.Volume = 0
	sound.SoundGroup = home
	sound.Parent = home
	sound:Play()
	-- A sting starts at once; its first note must be heard.
	local level = if song.once then 1 else 0
	table.insert(tracks, {
		name = name,
		sound = sound,
		level = level,
		full = song.volume,
		speed = 1 / seconds,
		leaving = false,
	})
end

-- The song itself, or the first of its stand-ins that is uploaded. The last one
-- in the row if none is.
local function pick(name: string): string
	local song = SongIds[name]
	while song.id == 0 and song.standIn do
		name = song.standIn
		song = SongIds[name]
	end
	return name
end

-- Changes to a song, unless it is already on. During a story scene it waits.
function Music.play(name: string)
	waiting = name
	local song = pick(name)
	if #scenes == 0 and current ~= song then
		change(song, FADE)
	end
end

local function town(): string
	return if Music.festive() then "festival" else "plaza"
end

function Music.current(): string?
	return current
end

function Music.screen(id: string)
	if id == "Battle" then
		return
	end
	local song = Music.SCREENS[id] or "plaza"
	Music.play(if song == "plaza" then town() else song)
end

-- The song of a stage.
function Music.forStage(stageId: string, boss: boolean?): string
	local chapter, index = string.match(stageId, "^[sh](%d+)%-(%d+)$")
	if chapter and index then
		local world, stage = tonumber(chapter) :: number, tonumber(index) :: number
		if world == Music.LAST.chapter and stage == Music.LAST.stage then
			return Music.LAST.song
		end
		return (if boss then Music.BOSSES[world] else Music.WORLDS[world]) or (if boss then "boss" else "battle")
	end
	-- Deep waves have the songs of the world they are in.
	local wave = string.match(stageId, "^wave%-(%d+)$")
	local world = if wave then WaveCrews.world(tonumber(wave) :: number) else nil
	if world then
		return if boss then Music.BOSSES[world] else Music.WORLDS[world]
	end
	local place = string.match(stageId, "^[^-]+") or ""
	return Music.BATTLES[place] or (if boss then "boss" else Music.PLACES[place]) or "battle"
end

function Music.battle(stageId: string, boss: boolean?)
	Music.play(Music.forStage(stageId, boss))
end

-- The end of a battle: a short song, then the town's. False if it isn't
-- uploaded, so the battle can play its short jingle instead.
function Music.sting(won: boolean): boolean
	local name = if won then "victory" else "defeat"
	local song = SongIds[name]
	if song.id == 0 or #scenes > 0 then
		Music.play(town())
		return false
	end
	waiting = town() -- a scene may cut in before the end
	change(name, STING_FADE)
	local sound = tracks[#tracks].sound
	task.delay(song.once or 0, function()
		if #tracks > 0 and tracks[#tracks].sound == sound and not tracks[#tracks].leaving then
			Music.play(town())
		end
	end)
	return true
end

-- Quiet while something else has the stage. Call the result when it is over.
function Music.duck(): () -> ()
	ducks += 1
	local over = false
	return function()
		if not over then
			over = true
			ducks -= 1
		end
	end
end

-- The song of a story scene: "soft" or "tense". Call the result when the scene is
-- over; what the game asked for last plays on then, from where it stopped if it is the
-- song the scene cut off. Until the scene's song is uploaded, the one that is on goes
-- quiet instead.
function Music.scene(kind: "soft" | "tense"): () -> ()
	local song = Music.SCENES[kind]
	if SongIds[song].id == 0 then
		return Music.duck()
	end
	local mine = { song = song }
	table.insert(scenes, mine)
	if current ~= song then
		change(song, FADE)
	end
	return function()
		local at = table.find(scenes, mine)
		if not at then
			return
		end
		table.remove(scenes, at)
		local under = scenes[#scenes]
		if not under then
			Music.play(waiting)
		elseif current ~= under.song then
			change(under.song, FADE)
		end
	end
end

function Music.setVolume(to: number)
	volume = to
end

-- True once there is a song to hear, so Settings can offer a slider.
function Music.exists(): boolean
	for _, song in SongIds do
		if song.id ~= 0 then
			return true
		end
	end
	return false
end

return Music
