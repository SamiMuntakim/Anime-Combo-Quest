--!strict
-- What the rotating shop features: 4 items, changed every 72 hours at 00:00
-- UTC, the same for everyone. The pool has one fixed shuffled order and the
-- shop walks along it, so nothing returns until everything has had its turn.
-- The caller checks the ROTATING_SHOP flag.

local Calendar = require("./Calendar")

local Rotation = {}

Rotation.SLOTS = 4
Rotation.PERIOD = 3 * Calendar.DAY

local MODULUS = 2147483647

-- Turns an id into a number that looks random but never changes.
local function scramble(id: string): number
	local h = 1
	for i = 1, #id do
		h = (h * 48271 + string.byte(id, i)) % MODULUS
	end
	for _ = 1, 3 do
		h = h * 48271 % MODULUS
	end
	return h
end

-- `pool` is a list of ids in any order. Adding to the pool reshuffles the walk,
-- so new items go in right when a period starts.
function Rotation.current(now: number, pool: { string }): { items: { string }, changesAt: number }
	local order = table.clone(pool)
	table.sort(order, function(a, b)
		local x, y = scramble(a), scramble(b)
		return if x == y then a < b else x < y
	end)
	local period = now // Rotation.PERIOD
	local items = {}
	for i = 1, math.min(Rotation.SLOTS, #order) do
		table.insert(items, order[(period * Rotation.SLOTS + i - 1) % #order + 1])
	end
	return { items = items, changesAt = (period + 1) * Rotation.PERIOD }
end

return table.freeze(Rotation)
