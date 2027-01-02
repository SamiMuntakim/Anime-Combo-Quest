--!strict
-- Raid balance on Auto, against free teams (tests/lib/Ladder): the damage one
-- battle does to each boss, and how much of a boss's HP a party of four gets
-- through when everyone uses the best teams they have.
--   lune run tools/raid_check [battles=40] [boss id]
--   lune run tools/raid_check [battles=40] guild   the weekly boss of guilds instead

local process = require("@lune/process")

local BattleSim = require("../src/shared/BattleSim")
local Guilds = require("../src/shared/Data/Guilds")
local Ladder = require("../tests/lib/Ladder")
local Moves = require("../src/shared/Data/Moves")
local Raids = require("../src/shared/Data/Raids")

local battles = tonumber(process.args[1]) or 40
local forGuilds = process.args[2] == "guild"

local TEAMS = {
	{ "gale_ronin", "flame_fist", "venom_shade", "lotus_sage" },
	{ "tidebreaker", "orange_fox_ninja", "crimson_crow", "lotus_sage" },
	{ "tidebreaker", "orange_fox_ninja", "crimson_crow", "cherry_blossom_medic" },
	{ "yellow_flash", "crimson_crow", "lightning_avenger", "flame_fist" },
	{ "iron_monk", "tidebreaker", "gale_ronin", "cherry_blossom_medic" },
	{ "iron_monk", "orange_fox_ninja", "shrine_tyrant", "cherry_blossom_medic" },
	{ "yellow_flash", "lightning_avenger", "shrine_tyrant", "jade_empress" },
}

-- Each player's teams, by strength (a step of the Ladder).
local PLAYERS = {
	{ name = "week two", steps = { 16, 10 } },
	{ name = "month one", steps = { 27, 18 } },
	{ name = "month three", steps = { 37, 30, 22 } },
	{ name = "chapter nine", steps = { 71, 58, 40 } },
}

local function damage(units: { string }, step: number, boss: Raids.BossDef, difficulty: Raids.DifficultyDef): number
	local max = Raids.pool(boss, difficulty, Raids.SIZE)
	local hp, total = math.floor(max * 0.7), 0
	if forGuilds then
		max, hp = Guilds.BOSS_HP, Guilds.BOSS_HP
	end
	for seed = 1, battles do
		local enemies = Raids.team(boss, difficulty, Moves, hp, max)
		local options: BattleSim.BattleOptions = { opener = "A", maxRounds = Raids.ROUNDS }
		local state = BattleSim.run(Ladder.team(units, step), enemies, seed * 7919, options)
		total += math.max(0, hp - state.units.B1.hp) / battles
	end
	return total
end

local function overlap(units: { string }, used: { [string]: boolean }): boolean
	for _, id in units do
		if used[id] then
			return true
		end
	end
	return false
end

for _, boss in Raids.BOSSES do
	if forGuilds then
		print(`\n{boss.name}, one attack for a guild`)
		for _, player in PLAYERS do
			local best, sum = 0, 0
			for _, units in TEAMS do
				local dealt = damage(units, player.steps[1], boss, Raids.difficulties[Guilds.DIFFICULTY])
				best = math.max(best, dealt)
				sum += dealt / #TEAMS
			end
			print(string.format("  %-12s best team %5.1fk, all teams %5.1fk", player.name, best / 1000, sum / 1000))
		end
		continue
	end
	if process.args[2] and boss.id ~= process.args[2] then
		continue
	end
	for _, difficulty in Raids.DIFFICULTIES do
		print(`\n{boss.name}, {difficulty.name}`)
		for _, player in PLAYERS do
			local used, total, each = {}, 0, {}
			for _, step in player.steps do
				local best, bestUnits = -1, {} :: { string }
				for _, units in TEAMS do
					local dealt = if overlap(units, used) then -1 else damage(units, step, boss, difficulty)
					if dealt > best then
						best, bestUnits = dealt, units
					end
				end
				for _, id in bestUnits do
					used[id] = true
				end
				total += math.max(0, best)
				table.insert(each, string.format("%.1fk", math.max(0, best) / 1000))
			end
			print(
				string.format(
					"  %-12s power %4d   four %3.0f%%, main team only %3.0f%%   alone %3.0f%%   teams %s",
					player.name,
					Ladder.power(TEAMS[1], player.steps[1]),
					total * 4 / Raids.pool(boss, difficulty, 4) * 100,
					(tonumber(string.match(each[1], "[%d.]+")) or 0) * 4000 / Raids.pool(boss, difficulty, 4) * 100,
					total / Raids.pool(boss, difficulty, 1) * 100,
					table.concat(each, " ")
				)
			)
		end
	end
end
