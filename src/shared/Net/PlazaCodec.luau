--!strict
-- Packs where plaza people are into 7 bytes each, small enough that a full
-- plaza fits one unreliable message (1000 bytes at most).

export type Move = { slot: number, x: number, lane: number, toX: number, toLane: number }

local SIZE = 7

local PlazaCodec = {}

PlazaCodec.MOST = 120 -- moves in one message

function PlazaCodec.pack(moves: { Move }): buffer
	local count = math.min(#moves, PlazaCodec.MOST)
	local out = buffer.create(count * SIZE)
	for i = 1, count do
		local move, at = moves[i], (i - 1) * SIZE
		buffer.writeu8(out, at, move.slot)
		buffer.writeu16(out, at + 1, math.round(move.x))
		buffer.writeu8(out, at + 3, math.round(move.lane))
		buffer.writeu16(out, at + 4, math.round(move.toX))
		buffer.writeu8(out, at + 6, math.round(move.toLane))
	end
	return out
end

-- Calls `each` instead of making tables: this runs several times a second.
function PlazaCodec.read(data: buffer, each: (slot: number, x: number, lane: number, toX: number, toLane: number) -> ())
	for at = 0, buffer.len(data) - SIZE, SIZE do
		each(
			buffer.readu8(data, at),
			buffer.readu16(data, at + 1),
			buffer.readu8(data, at + 3),
			buffer.readu16(data, at + 4),
			buffer.readu8(data, at + 6)
		)
	end
end

return table.freeze(PlazaCodec)
