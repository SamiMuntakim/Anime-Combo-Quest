--!strict
-- Prints one auto-vs-auto battle as a readable event list (hits summarized).
--   lune run tools/smoke_battle [seed]

local process = require("@lune/process")

local BattleSim = require("../src/shared/BattleSim")
local Snapshot = require("../src/shared/Content/Snapshot")

local seed = tonumber(process.args[1]) or 42
local teamA = Snapshot.team({ "gale_ronin", "flame_fist", "iron_monk", "venom_shade" })
local teamB = Snapshot.team({ "lotus_sage", "iron_monk", "venom_shade", "flame_fist" })
local state, log = BattleSim.run(teamA, teamB, seed)

local function describe(e: { [string]: any }): string
	local parts = {}
	for k, v in e do
		if k ~= "type" and type(v) ~= "table" then
			table.insert(parts, `{k}={v}`)
		end
	end
	table.sort(parts)
	return table.concat(parts, " ")
end

local hitTotal, hitCount = 0, 0
for _, e in log do
	if e.type == "HIT_LANDED" then
		hitTotal += e.damage
		hitCount += 1
	else
		if hitCount > 0 then
			print(`    ({hitCount} hits, {hitTotal} dmg)`)
			hitTotal, hitCount = 0, 0
		end
		print(e.type, describe(e))
	end
end
print(`winner={state.winner} reason={state.endReason} rounds={state.round} events={#log}`)
