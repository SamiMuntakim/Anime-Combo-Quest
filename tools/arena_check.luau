--!strict
-- Arena balance: how often the attacker wins on Auto against teams of random
-- units, at different power gaps, with the Arena's own rules (shield, GAP).
--   lune run tools/arena_check [battles=2000]

local process = require("@lune/process")

local Arena = require("../src/shared/Data/Arena")
local ArenaDomain = require("../src/shared/Meta/Domains/Arena")
local ArenaTeam = require("../src/shared/Content/ArenaTeam")
local BattleSim = require("../src/shared/BattleSim")
local Units = require("../src/shared/Data/Units")

local battles = tonumber(process.args[1]) or 2000
local dice = BattleSim.Rng.new(5)

local function roll(): number
	return BattleSim.Rng.float(dice)
end

-- Four different units, leveled one by one until the team is this strong.
local function randomTeam(power: number): { string }
	local pool, ids = table.clone(Units.roster), {}
	for i = 1, 4 do
		ids[i] = table.remove(pool, BattleSim.Rng.int(dice, 1, #pool)) :: string
	end
	return ArenaDomain.teamOf(ids, power)
end

local function measure(name: string, make: () -> ({ string }, { string }))
	local wins, draws, rounds = 0, 0, 0
	for seed = 1, battles do
		local a, b = ArenaTeam.fight(make())
		local state = BattleSim.run(a, b, seed, { opener = "B", secondSideShield = Arena.SHIELD })
		wins += if state.winner == "A" then 1 else 0
		draws += if state.winner == nil then 1 else 0
		rounds += state.round
	end
	print(
		string.format(
			"%-34s attacker wins %5.1f%%   held to the round limit %4.1f%%   rounds %4.1f",
			name,
			wins / battles * 100,
			draws / battles * 100,
			rounds / battles
		)
	)
end

print(`{battles} battles each, shield {Arena.SHIELD}, gap {Arena.GAP}`)
for _, power in { 1900, 2800, 4000 } do
	measure(`equal power, {power}`, function()
		return randomTeam(power), randomTeam(power)
	end)
end
for _, gap in { 0.5, 0.8, 0.9, 0.95, 1.05, 1.1, 1.25, 2 } do
	measure(string.format("attacker at x%.2f power", gap), function()
		return randomTeam(2800 * math.min(1, gap)), randomTeam(2800 * math.min(1, 1 / gap))
	end)
end
for i, share in Arena.BOT_POWER do
	measure(`training rival {i} (x{share})`, function()
		return randomTeam(2800), ArenaDomain.bot(1000, 2800 * share, roll).team
	end)
end
