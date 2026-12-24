--!strict
-- Balance harness: random teams of four from the roster against each other, Auto
-- vs Auto, and the numbers the PRD cares about.
--   lune run tools/sim_matrix [battles=20000] [level=1] [all]
-- `all` adds the upcoming units (Data/Units). A "<" marks what is outside its band:
-- a unit's team win rate by rarity, or a pair of neighbours that wins too much.

local process = require("@lune/process")

local BattleSim = require("../src/shared/BattleSim")
local Snapshot = require("../src/shared/Content/Snapshot")
local Units = require("../src/shared/Data/Units")

local BATTLES = tonumber(process.args[1]) or 20000
local LEVEL = tonumber(process.args[2]) or 1
local SHOWN = 5
local BANDS: { [string]: { number } } =
	{ RARE = { 40, 50 }, EPIC = { 45, 55 }, LEGENDARY = { 50, 60 }, MYTHIC = { 56, 65 } }
local PAIR_MAX = 78

local everyone = table.clone(Units.roster)
if table.find(process.args, "all") then
	table.move(Units.upcoming, 1, #Units.upcoming, #everyone + 1, everyone)
end

type Record = { name: string, plays: number, wins: number }

local units: { [string]: Record }, pairsInOrder: { [string]: Record } = {}, {}

local function count(records: { [string]: Record }, name: string, won: boolean)
	local record = records[name] or { name = name, plays = 0, wins = 0 }
	record.plays += 1
	record.wins += if won then 1 else 0
	records[name] = record
end

local function sorted(records: { [string]: Record }): { Record }
	local out = {}
	for _, record in records do
		table.insert(out, record)
	end
	table.sort(out, function(a, b)
		return a.wins / a.plays > b.wins / b.plays
	end)
	return out
end

local rng = BattleSim.Rng.new(1)
local function formation(): { string }
	local pool, ids = table.clone(everyone), {}
	for _ = 1, 4 do
		table.insert(ids, table.remove(pool, BattleSim.Rng.int(rng, 1, #pool)) :: string)
	end
	return ids
end

local draws, openerWins, rounds = 0, 0, 0
local openingSum, openingMax = 0, 0
local comboSum, chains = 0, 0

for seed = 1, BATTLES do
	local teams = { A = formation(), B = formation() }
	local state, log = BattleSim.run(
		Snapshot.team(teams.A, { level = LEVEL }),
		Snapshot.team(teams.B, { level = LEVEL }),
		seed,
		{ secondSideShield = BattleSim.Config.SECOND_SIDE_SHIELD }
	)
	rounds += state.round

	-- The opening is everything the first unit does on the very first turn.
	local opening, turns, combo = 0, 0, 0
	for _, e in log do
		if e.type == "TURN_START" then
			turns += 1
		elseif e.type == "HIT_LANDED" and turns == 1 then
			opening += e.damage
		elseif e.type == "CHAIN_END" then
			chains += 1
			combo = math.max(combo, e.comboCount)
		end
	end
	comboSum += combo
	local hp = 0
	for _, id in state.sides[if state.opener == "A" then "B" else "A"] do
		hp += state.units[id].maxHp
	end
	openingSum += opening / hp
	openingMax = math.max(openingMax, opening / hp)

	if state.winner == nil then
		draws += 1
	elseif state.winner == state.opener then
		openerWins += 1
	end
	for side, ids in teams do
		for i, id in ids do
			count(units, id, state.winner == side)
			if ids[i + 1] then
				count(pairsInOrder, `{id} > {ids[i + 1]}`, state.winner == side)
			end
		end
	end
end

local function line(record: Record, outside: boolean?)
	local percent = record.wins / record.plays * 100
	print(string.format("  %5.1f%%  %s%s", percent, record.name, if outside then "  <" else ""))
end

print(`{BATTLES} battles at level {LEVEL}`)
print(string.format("Rounds per battle      %.2f   (target 4-6)", rounds / BATTLES))
print(string.format("Draws (round limit)    %.1f%%", draws / BATTLES * 100))
print(string.format("Opener wins            %.1f%%", openerWins / (BATTLES - draws) * 100))
print(
	string.format(
		"Opening turn           %.1f%% of enemy team HP, at most %.1f%%   (target up to 30-40%%)",
		openingSum / BATTLES * 100,
		openingMax * 100
	)
)
print(string.format("Chains per battle      %.2f", chains / BATTLES))
print(string.format("Best combo per battle  %.1f hits   (target 10-20)", comboSum / BATTLES))
print("\nHow often a unit's team wins:")
for _, rarity in { "MYTHIC", "LEGENDARY", "EPIC", "RARE" } do
	local band = BANDS[rarity]
	print(`  {rarity} {band[1]}-{band[2]}%`)
	for _, record in sorted(units) do
		if Units.byId[record.name].rarity == rarity then
			local percent = record.wins / record.plays * 100
			line(record, percent < band[1] or percent > band[2])
		end
	end
end
local ranked = sorted(pairsInOrder)
print("\nBest neighbours, in slot order:")
for i = 1, SHOWN do
	line(ranked[i], ranked[i].wins / ranked[i].plays * 100 > PAIR_MAX)
end
print("Worst:")
for i = #ranked - SHOWN + 1, #ranked do
	line(ranked[i])
end
