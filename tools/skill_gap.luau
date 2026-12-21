--!strict
-- Does manual play matter? Side A tries every legal action, rolls each forward a
-- few rounds with the normal AI, and keeps the best. Side B is plain Auto.
-- Compared with Auto vs Auto on the same seeds.
--   lune run tools/skill_gap [battles=60]

local process = require("@lune/process")

local BattleSim = require("../src/shared/BattleSim")
local Snapshot = require("../src/shared/Content/Snapshot")
local Units = require("../src/shared/Data/Units")

local BATTLES = tonumber(process.args[1]) or 60
local LOOKAHEAD_TURNS = 16
local ROLLOUTS = 3
local SHIELD = BattleSim.Config.SECOND_SIDE_SHIELD

-- A random formation of the playable roster for each battle.
local function formation(rng: any): { string }
	local pool = table.clone(Units.roster)
	local ids = {}
	for _ = 1, 4 do
		table.insert(ids, table.remove(pool, BattleSim.Rng.int(rng, 1, #pool)))
	end
	return ids
end

local function deepClone(v: any): any
	if type(v) ~= "table" or table.isfrozen(v) then
		return v
	end
	local out = {}
	for k, x in v do
		out[k] = if k == "kit" or k == "passive" then x else deepClone(x)
	end
	return out
end

local function score(state: any): number
	local total = 0
	for id, unit in state.units do
		local value = if unit.alive then 0.35 + unit.hp / unit.maxHp else 0
		total += if string.sub(id, 1, 1) == "A" then value else -value
	end
	return total
end

local stats = { same = 0, total = 0 }

local function think(state: any, awaiting: any): any
	local auto = BattleSim.suggest(state, awaiting.unitId)
	local best, bestScore = auto, -math.huge
	for _, action in awaiting.actions do
		local targets = if #action.targets > 0 then action.targets else { false }
		for _, target in targets :: { any } do
			local input = { slot = action.slot, targetId = target or nil }
			local sum = 0
			for r = 1, ROLLOUTS do
				local copy = deepClone(state)
				copy.rng = BattleSim.Rng.new(r * 7919) -- the player can't see future rolls
				BattleSim.step(copy, input)
				copy.options = { opener = copy.options.opener }
				for _ = 1, LOOKAHEAD_TURNS do
					if copy.phase == "ENDED" then
						break
					end
					BattleSim.step(copy)
				end
				sum += score(copy)
			end
			if sum > bestScore then
				best, bestScore = input, sum
			end
		end
	end
	stats.total += 1
	if best.slot == auto.slot and best.targetId == auto.targetId then
		stats.same += 1
	end
	return best
end

for _, opener in { "A", "B" } do
	local smartWins, autoWins, rounds = 0, 0, 0
	for seed = 1, BATTLES do
		local rng = BattleSim.Rng.new(seed * 104729)
		local a, b = Snapshot.team(formation(rng)), Snapshot.team(formation(rng))
		local auto = BattleSim.run(a, b, seed, { opener = opener :: any, secondSideShield = SHIELD })
		autoWins += if auto.winner == "A" then 1 else 0

		local state =
			BattleSim.new(a, b, seed, { opener = opener :: any, secondSideShield = SHIELD, manual = { A = true } })
		local input: any = nil
		while state.phase ~= "ENDED" do
			local _, awaiting = BattleSim.step(state, input)
			input = if awaiting then think(state, awaiting) else nil
		end
		smartWins += if state.winner == "A" then 1 else 0
		rounds += state.round
	end
	print(
		`{opener} opens:  Auto wins {autoWins}/{BATTLES}   thinking player wins {smartWins}/{BATTLES}   ({rounds / BATTLES} rounds)`
	)
end
print(string.format("Thinking player agreed with Auto on %.0f%% of turns", stats.same / stats.total * 100))
