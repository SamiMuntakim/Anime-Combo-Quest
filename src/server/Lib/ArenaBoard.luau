--!strict
-- What the Arena keeps outside profiles, so nobody has to be online to be
-- attacked. Pure: ArenaService does the DataStore calls.
--
--   ArenaPlayers  <user id>          -> Entry   one player's defence, and what happened to it
--   ArenaIndex    <season>:<bucket>:<part>  -> { Card } who is around one rating
--
-- An entry only ever adds up: the player's server compares it with what the
-- profile already took in (`arena.taken`), so reading it twice is harmless.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Calendar = require(ReplicatedStorage.Shared.Meta.Calendar)
local Data = require(ReplicatedStorage.Shared.Data.Arena)
local State = require(ReplicatedStorage.Shared.Meta.State.Arena)

export type Card = State.Rival & { at: number }
export type Entry = {
	card: Card?, -- nil until they set foot in the Arena
	count: number, -- defences ever
	log: { { n: number, record: State.Record } }, -- newest first
	season: number, -- that `change` is for
	change: number, -- rating won and lost by defending
	day: number,
	lostToday: number,
}

local ArenaBoard = {}

local BUCKET = 100 -- rating points
-- Everyone starts at the same rating, and one key takes only so many writes.
ArenaBoard.PARTS = 4
local BUCKET_SIZE = 50 -- players in one; the newest push out the oldest
local STALE = 14 * Calendar.DAY

function ArenaBoard.entry(): Entry
	return { card = nil, count = 0, log = {}, season = 0, change = 0, day = 0, lostToday = 0 }
end

---------------------------------------------------------------------------
-- One player
---------------------------------------------------------------------------

function ArenaBoard.publish(old: Entry?, card: Card): Entry
	local entry = old or ArenaBoard.entry()
	entry.card = card
	return entry
end

-- Adds an attack on this player. Nil if it is already there: an attacker whose
-- server crashed can finish the same battle twice.
function ArenaBoard.addDefence(old: Entry?, defence: State.Record, now: number): Entry?
	local entry = old or ArenaBoard.entry()
	for _, known in entry.log do
		if known.record.id == defence.id then
			return nil
		end
	end
	local season, day = Data.season(now).number, Calendar.day(now)
	if entry.season ~= season then
		entry.season, entry.change = season, 0
	end
	if entry.day ~= day then
		entry.day, entry.lostToday = day, 0
	end
	local record = table.clone(defence)
	if record.won then
		record.change = Data.DEFENCE_WIN
	else
		record.change = 0 - math.min(Data.DEFENCE_LOSS, Data.DEFENCE_DAY_LOSS - entry.lostToday)
		entry.lostToday -= record.change
	end
	entry.change += record.change
	entry.count += 1
	table.insert(entry.log, 1, { n = entry.count, record = record })
	entry.log[Data.HISTORY + 1] = nil
	return entry
end

---------------------------------------------------------------------------
-- Who is around a rating
---------------------------------------------------------------------------

function ArenaBoard.key(season: number, rating: number, userId: number): string
	return `{season}:{rating // BUCKET}:{userId % ArenaBoard.PARTS}`
end

-- One part of every bucket a rival could be in.
function ArenaBoard.keysAround(season: number, rating: number, part: number): { string }
	local steps = Data.STEPS
	local keys = {}
	for at = (rating + steps[1] - Data.REACH) // BUCKET, (rating + steps[#steps] + Data.REACH) // BUCKET do
		table.insert(keys, `{season}:{at}:{part}`)
	end
	return keys
end

function ArenaBoard.put(old: { Card }?, card: Card): { Card }
	local out = { card }
	for _, other in old or {} do
		if other.userId ~= card.userId and other.at > card.at - STALE and #out < BUCKET_SIZE then
			table.insert(out, other)
		end
	end
	return out
end

function ArenaBoard.drop(old: { Card }?, userId: number): { Card }
	local out = {}
	for _, other in old or {} do
		if other.userId ~= userId then
			table.insert(out, other)
		end
	end
	return out
end

-- One list out of several buckets. Someone who moved on may still be in their
-- old one: the newest card counts.
function ArenaBoard.merge(lists: { { Card } }): { Card }
	local newest: { [number]: Card } = {}
	for _, list in lists do
		for _, card in list do
			local known = newest[card.userId]
			if not known or card.at > known.at then
				newest[card.userId] = card
			end
		end
	end
	local out: { Card } = {}
	for _, card in newest do
		table.insert(out, card)
	end
	table.sort(out, function(a: Card, b: Card): boolean -- so that the same dice pick the same rivals
		return a.userId < b.userId
	end)
	return out
end

return table.freeze(ArenaBoard)
