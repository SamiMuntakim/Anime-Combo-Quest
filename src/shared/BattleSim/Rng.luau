--!strict
-- Deterministic seeded PRNG (xorshift32). Its whole state is a plain table so it
-- can live inside BattleState and be copied or serialized. Never use math.random
-- or Random.new() in BattleSim: every random draw must come from here so a
-- battle replays identically from (teams, seed, inputs).

export type RngState = { s: number }

local Rng = {}

local UINT32 = 4294967296 -- 2^32

function Rng.new(seed: number): RngState
	local s = bit32.band(math.floor(seed), 0xFFFFFFFF)
	if s == 0 then
		s = 0x9E3779B9 -- xorshift must never be seeded with 0
	end
	return { s = s }
end

-- Next raw 32-bit unsigned integer.
function Rng.nextU32(state: RngState): number
	local x = state.s
	x = bit32.bxor(x, bit32.lshift(x, 13))
	x = bit32.bxor(x, bit32.rshift(x, 17))
	x = bit32.bxor(x, bit32.lshift(x, 5))
	state.s = x
	return x
end

-- Float in [0, 1).
function Rng.float(state: RngState): number
	return Rng.nextU32(state) / UINT32
end

-- Integer in [lo, hi], inclusive.
function Rng.int(state: RngState, lo: number, hi: number): number
	return lo + math.floor(Rng.float(state) * (hi - lo + 1))
end

-- True with probability p (0..1). Always draws exactly one number so the draw
-- order doesn't depend on p.
function Rng.chance(state: RngState, p: number): boolean
	return Rng.float(state) < p
end

return Rng
