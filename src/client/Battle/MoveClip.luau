--!strict
-- Timing rules for sprite clips. Every frame has its own length, and contact
-- frames decide when hits land. Pure functions, so they can be tested headless.

export type Point = { number }
export type ClipFrame = {
	ms: number,
	vanish: number?, -- the body can't be seen for the last ms of the frame
	hit: boolean?, -- contact frame
	hitDelay: number?, -- ms into the frame before the hit lands (thrown weapons)
	hits: { number }?, -- ms into the frame of each hit, when the pack times every one
	angle: number?, -- blade angle, clockwise degrees
	hand: Point?,
	offhand: Point?,
	tip: Point?,
	blade: Point?,
	orb: Point?, -- centre of an effect held in the hand
	orbScale: number?,
}
-- One step of an effect that moves, grows or changes shape on its own timeline.
-- `tall` is the height, if it is stretched.
export type TrackStep = { ms: number, cell: number, x: number, y: number, scale: number, tall: number? }
export type EffectEvent = {
	effect: string,
	first: number, -- frames, counted from 1
	last: number,
	pin: string | Point, -- a named point on the body, or a fixed point in the cell
	angle: number,
	delay: number?, -- ms after `first` begins
	flight: number?, -- ms: flies from the pin to the target instead of staying put
	scale: number?, -- size of a thrown effect
	still: boolean?, -- stays where the body was when it began
	track: { TrackStep }?, -- followed instead of the effect's own frames and the pin
	stages: { { ms: number, scale: number } }?, -- length and size of each effect frame, if they vary
}
export type CloneEvent = {
	first: number, -- frames, counted from 1
	last: number,
	cell: number, -- body sheet cell the clone shows
	offset: Point, -- sheet pixels from the caster
}
export type Clip = {
	start: number, -- first cell in the sheet
	loop: boolean,
	frames: { ClipFrame },
	events: { EffectEvent },
	clones: { CloneEvent }?,
}

local MAX_HIT_SPACING = 0.06

local MoveClip = {}

-- Seconds from the start of the clip until frame `index` begins.
function MoveClip.frameStart(clip: Clip, index: number): number
	local ms = 0
	for i = 1, math.min(index - 1, #clip.frames) do
		ms += clip.frames[i].ms
	end
	return ms / 1000
end

function MoveClip.duration(clip: Clip): number
	return MoveClip.frameStart(clip, #clip.frames + 1)
end

-- Frame shown `seconds` into the clip. Clips that don't loop hold the last frame.
function MoveClip.frameAt(clip: Clip, seconds: number): number
	local ms = math.max(seconds, 0) * 1000
	if clip.loop then
		ms %= MoveClip.duration(clip) * 1000
	end
	for i, frame in clip.frames do
		if ms < frame.ms then
			return i
		end
		ms -= frame.ms
	end
	return #clip.frames
end

-- Whether the body is gone for a moment, between two places.
function MoveClip.vanished(clip: Clip, seconds: number): boolean
	local index = MoveClip.frameAt(clip, seconds)
	local gone = clip.frames[index].vanish
	return gone ~= nil and seconds >= MoveClip.frameStart(clip, index + 1) - gone / 1000
end

-- When each of `hits` hits lands. The combat data owns the hit count, the art
-- owns the contact frames: extra hits are spread quickly over those frames, and
-- later contacts take the remainder so the finisher is never the smallest.
function MoveClip.hitTimes(clip: Clip, hits: number): { number }
	local contacts = {}
	for i, frame in clip.frames do
		if frame.hit then
			table.insert(contacts, i)
		end
	end
	assert(#contacts > 0, "clip has no contact frame")
	local times = {}
	for _, index in contacts do
		for _, ms in clip.frames[index].hits or {} do
			table.insert(times, MoveClip.frameStart(clip, index) + ms / 1000)
		end
	end
	if #times == hits then
		return times -- the art and the combat data agree
	end
	table.clear(times)
	for k, index in contacts do
		local share = hits // #contacts
		if k > #contacts - hits % #contacts then
			share += 1
		end
		local delay = clip.frames[index].hitDelay or 0
		local start = MoveClip.frameStart(clip, index) + delay / 1000
		local spacing = math.min(MAX_HIT_SPACING, (clip.frames[index].ms - delay) / 1000 * 0.8 / math.max(share, 1))
		for i = 0, share - 1 do
			table.insert(times, start + i * spacing)
		end
	end
	return times
end

return MoveClip
