--!strict
-- Sound effects, for battles and menus. Each sound has a few voices, so quick repeats overlap
-- instead of cutting each other off.

local SoundService = game:GetService("SoundService")

local SoundIds = require("./SoundIds")

local Sfx = {}
Sfx.__index = Sfx

local VOICES = 4
local MIN_GAP = 0.03 -- seconds; the same sound twice at once is just louder

type Bank = { voices: { Sound }, next: number, last: number, speed: number, lead: number }

export type Sfx = typeof(setmetatable(
	{} :: {
		group: SoundGroup,
		banks: { [string]: Bank },
		muted: boolean,
	},
	Sfx
))

function Sfx.new(): Sfx
	local group = Instance.new("SoundGroup")
	group.Name = "BattleSfx"
	group.Parent = SoundService
	local banks: { [string]: Bank } = {}
	for name, entry in SoundIds do
		local uploaded = entry.id ~= 0
		local voices = {}
		for i = 1, VOICES do
			local sound = Instance.new("Sound")
			sound.Name = name
			sound.SoundId = if uploaded then `rbxassetid://{entry.id}` else entry.standIn
			sound.Volume = entry.volume
			sound.SoundGroup = group
			sound.Parent = group
			voices[i] = sound
		end
		banks[name] = {
			voices = voices,
			next = 1,
			last = -1,
			speed = if uploaded then 1 else entry.standInSpeed,
			lead = if uploaded then entry.lead or 0 else 0,
		}
	end
	return setmetatable({ group = group, banks = banks, muted = false }, Sfx)
end

-- How many seconds before its blow a sound has to start.
function Sfx.lead(self: Sfx, name: string): number
	return self.banks[name].lead
end

-- `pitch` multiplies the playback speed; `from` skips that many seconds of the start.
function Sfx.play(self: Sfx, name: string, pitch: number?, from: number?)
	local bank = self.banks[name]
	local now = os.clock()
	if self.muted or now - bank.last < MIN_GAP then
		return
	end
	bank.last = now
	local sound = bank.voices[bank.next]
	bank.next = bank.next % VOICES + 1
	sound.PlaybackSpeed = bank.speed * (pitch or 1)
	sound.TimePosition = from or 0
	sound:Play()
end

-- Pitch for hit number `count` of a combo: climbs one octave over about 20 hits.
function Sfx.climb(count: number): number
	return 2 ^ (math.clamp(count - 1, 0, 20) * 0.6 / 12)
end

-- Pitch for link number `count` of a chain: up a five-note scale, which always
-- sounds like a tune.
local SCALE = { 0, 2, 4, 7, 9 }
function Sfx.link(count: number): number
	local i = math.clamp(count, 1, 10) - 1
	return 2 ^ ((SCALE[i % 5 + 1] + i // 5 * 12) / 12)
end

return Sfx
