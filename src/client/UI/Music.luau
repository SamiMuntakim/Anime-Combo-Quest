--!strict
-- Background music. One song at a time; changing it crossfades. App/Shell says
-- which screen is up, the Battle screen which battle.

local SoundService = game:GetService("SoundService")

local Motion = require("./Motion")
local SongIds = require("./SongIds")

local Music = {}

-- By screen. The Battle screen picks its own; anything not here is the town's.
Music.SCREENS = { Home = "plaza", Summon = "summon" } :: { [string]: string }
-- By the first part of the stage id, like Battle/Arenas. A boss has its own song.
Music.BATTLES = { arena = "pvp", raid = "boss" } :: { [string]: string }

local FADE = 0.9 -- seconds, between songs
local STING_FADE = 0.2 -- before the short ones after a battle
local DUCKED = 0.2 -- of the usual volume
local DUCK_FADE = 0.4

type Track = { sound: Sound, level: number, full: number, speed: number, leaving: boolean }

local group: SoundGroup? = nil
local tracks: { Track } = {} -- the current one last; the others are fading out
local current: string? = nil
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
			track.sound:Destroy()
			table.remove(tracks, i)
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
	current = name
	local home = group or start()
	for _, track in tracks do
		track.leaving, track.speed = true, 1 / seconds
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
	table.insert(tracks, { sound = sound, level = level, full = song.volume, speed = 1 / seconds, leaving = false })
end

-- Changes to a song, unless it is already on.
function Music.play(name: string)
	if current ~= name then
		change(name, FADE)
	end
end

function Music.current(): string?
	return current
end

function Music.screen(id: string)
	if id ~= "Battle" then
		Music.play(Music.SCREENS[id] or "plaza")
	end
end

function Music.battle(stageId: string, boss: boolean?)
	local place = string.match(stageId, "^[^-]+") or ""
	Music.play(Music.BATTLES[place] or (if boss then "boss" else "battle"))
end

-- The end of a battle: a short song, then the town's. False if it isn't
-- uploaded, so the battle can play its short jingle instead.
function Music.sting(won: boolean): boolean
	local name = if won then "victory" else "defeat"
	local song = SongIds[name]
	if song.id == 0 then
		Music.play("plaza")
		return false
	end
	change(name, STING_FADE)
	local sound = tracks[#tracks].sound
	task.delay(song.once or 0, function()
		if #tracks > 0 and tracks[#tracks].sound == sound and not tracks[#tracks].leaving then
			Music.play("plaza")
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
