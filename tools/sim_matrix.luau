--!strict
-- Balance harness: plays 4-unit formations from the roster against each other
-- (auto vs auto) and prints the numbers the PRD cares about. Plays every pairing,
-- or an even random sample once there are more than MAX_BATTLES.
--   lune run tools/sim_matrix [seedsPerMatchup=20] [level=1]

local process = require("@lune/process")

local BattleSim = require("../src/shared/BattleSim")
local Snapshot = require("../src/shared/Content/Snapshot")
local Units = require("../src/shared/Data/Units")

local MAX_BATTLES = 60000

local seedsPer = tonumber(process.args[1]) or 20
local level = tonumber(process.args[2]) or 1

-- All ordered 4-unit formations without repeats.
local formations: { { string } } = {}
local function permute(pool: { string }, current: { string })
	if #current == math.min(4, #Units.roster) then
		table.insert(formations, table.clone(current))
		return
	end
	for i, id in pool do
		local rest = table.clone(pool)
		table.remove(rest, i)
		table.insert(current, id)
		permute(rest, current)
		table.remove(current)
	end
end
permute(table.clone(Units.roster), {})

local snapshots = {}
for i, f in formations do
	snapshots[i] = Snapshot.team(f, { level = level })
end

local battles, draws, openerWins, totalRounds = 0, 0, 0, 0
local openingPctSum, openingMax = 0, 0
local maxComboSum, chainsSum = 0, 0
local unitPlays: { [string]: number } = {}
local unitWins: { [string]: number } = {}
local formationWins: { number } = {}

local function teamHp(state, side): number
	local total = 0
	for _, id in state.sides[side] do
		total += state.units[id].maxHp
	end
	return total
end

local share = math.min(1, MAX_BATTLES / (#formations * (#formations - 1) * seedsPer))
if share < 1 then
	seedsPer = 1
	share = math.min(1, MAX_BATTLES / (#formations * (#formations - 1)))
end
local pick = BattleSim.Rng.new(1)
local formationPlays: { number } = {}

local seed = 0
for ai, a in snapshots do
	for bi, b in snapshots do
		if ai ~= bi and (share == 1 or BattleSim.Rng.chance(pick, share)) then
			formationPlays[ai] = (formationPlays[ai] or 0) + seedsPer
			formationPlays[bi] = (formationPlays[bi] or 0) + seedsPer
			for _ = 1, seedsPer do
				seed += 1
				local state, log = BattleSim.run(a, b, seed, { secondSideShield = BattleSim.Config.SECOND_SIDE_SHIELD })
				battles += 1
				totalRounds += state.round

				-- Opening turn: everything A1 does on the very first turn, as % of B's team HP.
				local opening, inFirst, turns = 0, false, 0
				local maxCombo = 0
				for _, e in log do
					if e.type == "TURN_START" then
						turns += 1
						inFirst = turns == 1
					elseif e.type == "HIT_LANDED" and inFirst then
						opening += e.damage
					elseif e.type == "CHAIN_END" then
						chainsSum += 1
						maxCombo = math.max(maxCombo, e.comboCount)
					end
				end
				local pct = opening / teamHp(state, "B") * 100
				openingPctSum += pct
				openingMax = math.max(openingMax, pct)
				maxComboSum += maxCombo

				if state.winner == nil then
					draws += 1
				else
					if state.winner == state.opener then
						openerWins += 1
					end
					local winnerFormation = if state.winner == "A" then ai else bi
					formationWins[winnerFormation] = (formationWins[winnerFormation] or 0) + 1
				end
				for side, formation in { A = formations[ai], B = formations[bi] } do
					for _, id in formation do
						unitPlays[id] = (unitPlays[id] or 0) + 1
						if state.winner == side then
							unitWins[id] = (unitWins[id] or 0) + 1
						end
					end
				end
			end
		end
	end
end

local function pct(n: number, d: number): string
	return string.format("%5.1f%%", n / math.max(1, d) * 100)
end

print(`Formations: {#formations}   Battles: {battles}   Level: {level}`)
print("")
print(string.format("Avg rounds per battle      %.2f   (target 4–6)", totalRounds / battles))
print(`Draws (round limit)        {pct(draws, battles)}`)
print(`Opener win rate            {pct(openerWins, battles - draws)}`)
print(
	string.format(
		"Opening turn dmg (avg/max) %.1f%% / %.1f%% of enemy team HP   (target ≤ 30–40%%)",
		openingPctSum / battles,
		openingMax
	)
)
print(string.format("Chains per battle          %.2f", chainsSum / battles))
print(string.format("Avg best combo per battle  %.1f hits   (target 10–20+)", maxComboSum / battles))
print("")
print("Unit win rate when fielded:")
for _, id in Units.roster do
	print(string.format("  %-22s %s", id, pct(unitWins[id] or 0, unitPlays[id] or 0)))
end

local ranked = {}
for i in formations do
	table.insert(ranked, i)
end
table.sort(ranked, function(x, y)
	return (formationWins[x] or 0) / (formationPlays[x] or 1) > (formationWins[y] or 0) / (formationPlays[y] or 1)
end)
print("")
print("Best formations (slot order):")
for r = 1, math.min(5, #ranked) do
	local i = ranked[r]
	print(`  {pct(formationWins[i] or 0, formationPlays[i] or 1)}  {table.concat(formations[i], " > ")}`)
end
print("Worst formations:")
for r = math.max(1, #ranked - 4), #ranked do
	local i = ranked[r]
	print(`  {pct(formationWins[i] or 0, formationPlays[i] or 1)}  {table.concat(formations[i], " > ")}`)
end
