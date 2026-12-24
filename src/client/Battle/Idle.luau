--!strict
-- The rhythm of a standing unit, in battle and in menus. Everyone gets their own
-- speed and starting point, so units with the same art don't breathe in step.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Mobs = require(ReplicatedStorage.Shared.Data.Mobs)

local MoveClip = require("./MoveClip")

export type Rhythm = { speed: number, offset: number }

local GOLDEN = 0.618034 -- steps of this share of a loop keep neighbours far apart

local random = Random.new()
local turn = random:NextNumber()

local Idle = {}

-- Mobs, and heroes and bosses in two-frame art, flicker at the speed of the sheet:
-- they need a much slower pace than a hero with four frames.
function Idle.rhythm(defId: string, clip: MoveClip.Clip): Rhythm
	turn = (turn + GOLDEN) % 1
	local slow = Mobs.byId[defId] ~= nil or #clip.frames <= 2
	return {
		speed = if slow then random:NextNumber(0.36, 0.5) else random:NextNumber(0.68, 0.82),
		offset = turn * MoveClip.duration(clip),
	}
end

-- Seconds into the idle clip at `now`.
function Idle.at(rhythm: Rhythm, now: number): number
	return now * rhythm.speed + rhythm.offset
end

return Idle
