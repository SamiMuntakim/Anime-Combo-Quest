--!strict
-- Menu sounds, played with the battle's sound cues.

local Sfx = require("../Battle/Sfx")

local Sound = {}

local sfx: Sfx.Sfx? = nil

-- The shared player. The battle screen can use it too.
function Sound.sfx(): Sfx.Sfx
	local player = sfx or Sfx.new()
	sfx = player
	return player
end

function Sound.play(cue: string, pitch: number?)
	Sound.sfx():play(cue, pitch)
end

function Sound.tap()
	Sound.play("tap")
end

function Sound.confirm()
	Sound.play("confirm")
end

function Sound.back()
	Sound.play("tap", 0.75)
end

-- Something can't be done.
function Sound.deny()
	Sound.play("dodge", 0.7)
end

function Sound.reward()
	Sound.play("victory", 1.1)
end

function Sound.setVolume(volume: number)
	Sound.sfx().group.Volume = volume
end

return Sound
