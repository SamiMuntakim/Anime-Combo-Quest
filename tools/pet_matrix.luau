--!strict
-- How much each pet helps in even fights: random formations from the roster,
-- each played twice so that both teams have the pet once. Prints how often the
-- side with the pet wins (50% would be no help), and how much more damage its
-- first act leads to in round 1.
--   lune run tools/pet_matrix [battles=4000] [petLevel=10] [unitLevel=10] [pet,pet,...]

local process = require("@lune/process")

local BattleSim = require("../src/shared/BattleSim")
local Pets = require("../src/shared/Data/Pets")
local Snapshot = require("../src/shared/Content/Snapshot")
local Units = require("../src/shared/Data/Units")

local SPREAD = 7919 -- small seeds all begin with a very small number, so any chance comes true
local BATTLES = tonumber(process.args[1]) or 4000
local PET_LEVEL = tonumber(process.args[2]) or Pets.MAX_LEVEL
local UNIT_LEVEL = tonumber(process.args[3]) or 10
local ONLY = if process.args[4] then string.split(process.args[4], ",") else Pets.order

local function formation(rng: any): any
	local pool, ids = table.clone(Units.roster), {}
	for _ = 1, 4 do
		table.insert(ids, table.remove(pool, BattleSim.Rng.int(rng, 1, #pool)))
	end
	return Snapshot.team(ids, { level = UNIT_LEVEL })
end

type Tally = { won: number, decided: number, dealt: number }

-- `pet` is on side A in half of the battles and on side B in the other half.
local function play(pet: any): Tally
	local rng = BattleSim.Rng.new(11)
	local out: Tally = { won = 0, decided = 0, dealt = 0 }
	for seed = 1, BATTLES // 2 do
		local a, b = formation(rng), formation(rng)
		for _, side in { "A", "B" } :: { "A" | "B" } do
			local state, log = BattleSim.run(a, b, seed * SPREAD, {
				secondSideShield = BattleSim.Config.SECOND_SIDE_SHIELD,
				pets = if pet then { [side] = pet } else nil,
			})
			local hp = 0
			for _, unit in state.units do
				hp += if unit.side ~= side then unit.maxHp else 0
			end
			for _, e in log do
				if e.type == "ROUND_START" and e.round == 2 then
					break
				elseif (e.type == "HIT_LANDED" or e.type == "STATUS_TICK") and string.sub(e.target, 1, 1) ~= side then
					out.dealt += e.damage / hp
				end
			end
			if state.winner then
				out.decided += 1
				out.won += if state.winner == side then 1 else 0
			end
		end
	end
	return out
end

local BASE = play(nil)
print(`{BATTLES} battles each, pets at level {PET_LEVEL}, units at level {UNIT_LEVEL}`)
print(string.format("Round 1 damage without a pet: %.1f%% of the enemy team's HP", BASE.dealt / BATTLES * 100))
print("")
print("Pet              Wins     Bonus only   Act only   Round 1 damage from the act")
for _, petId in ONLY do
	local pet = Pets.snapshot(petId, PET_LEVEL)
	local bonus, act = table.clone(pet), table.clone(pet)
	bonus.start = { name = "", on = "ALLIES", effects = {} }
	act.team = {}
	local whole, half, other = play(pet), play(bonus), play(act)
	local function wins(tally: Tally): number
		return (tally.won / tally.decided - BASE.won / BASE.decided) * 100
	end
	print(
		string.format(
			"%-15s %+5.1f      %+5.1f        %+5.1f      %+5.1f",
			petId,
			wins(whole),
			wins(half),
			wins(other),
			(other.dealt - BASE.dealt) / BATTLES * 100
		)
	)
end
