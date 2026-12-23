--!strict
-- How much each gear set helps in even fights: random formations of units that
-- can use it, each played twice so that both sides wear the set once. The whole
-- side wears it. Prints how often that side wins (50% would be no help), and as a
-- yardstick what a few percent more HP and ATK would do: a set may be worth about
-- 6% power at most.
--   lune run tools/set_matrix [battles=4000] [unitLevel=30] [set,set,...]

local process = require("@lune/process")

local BattleSim = require("../src/shared/BattleSim")
local Gear = require("../src/shared/Data/Gear")
local Snapshot = require("../src/shared/Content/Snapshot")
local Units = require("../src/shared/Data/Units")

local BATTLES = tonumber(process.args[1]) or 4000
local LEVEL = tonumber(process.args[2]) or 30
local ONLY = if process.args[3] then string.split(process.args[3], ",") else Gear.setOrder

local HEALS = { HEAL = true, SHIELD = true }

-- Whether anything in a unit's kit heals, or gives one of these statuses.
local function can(unitId: string, statuses: { string }?): boolean
	for _, move in Snapshot.unit(unitId).kit :: any do
		for _, effect in move.effects do
			if if statuses then table.find(statuses, effect.status or "") ~= nil else HEALS[effect.op] then
				return true
			end
		end
	end
	return false
end

-- Four units; if the set needs something, at least one of them brings it.
local function formation(rng: any, need: ((unitId: string) -> boolean)?): any
	while true do
		local pool, ids, met = table.clone(Units.roster), {}, need == nil
		for _ = 1, 4 do
			local id = table.remove(pool, BattleSim.Rng.int(rng, 1, #pool)) :: string
			met = met or (need :: any)(id)
			table.insert(ids, id)
		end
		if met then
			return Snapshot.team(ids, { level = LEVEL, awakening = 2 })
		end
	end
end

local function changed(team: any, change: (unit: any) -> ()): any
	local out = {}
	for i, unit in team do
		out[i] = table.clone(unit)
		out[i].stats = table.clone(unit.stats)
		change(out[i])
	end
	return out
end

local function play(change: (unit: any) -> (), need: ((unitId: string) -> boolean)?): number
	local rng, won, decided = BattleSim.Rng.new(11), 0, 0
	for seed = 1, BATTLES // 2 do
		local a, b = formation(rng, need), formation(rng, need)
		for _, side in { "A", "B" } do
			local state = BattleSim.run(
				if side == "A" then changed(a, change) else a,
				if side == "B" then changed(b, change) else b,
				seed * 7919,
				{ secondSideShield = BattleSim.Config.SECOND_SIDE_SHIELD }
			)
			if state.winner == "A" or state.winner == "B" then
				decided += 1
				won += if state.winner == side then 1 else 0
			end
		end
	end
	return won / math.max(1, decided) * 100
end

print(`{BATTLES} battles each, units at level {LEVEL}`)
for _, share in { 0.03, 0.06 } do
	local wins = play(function(unit)
		unit.stats.hp *= 1 + share
		unit.stats.atk *= 1 + share
	end)
	print(string.format("  +%d%% HP and ATK   %+5.1f", share * 100, wins - 50))
end
for _, id in ONLY do
	local bonus = Gear.sets[id].bonus
	local need: ((unitId: string) -> boolean)? = nil
	if bonus.healing or bonus.versus then
		need = function(unitId)
			return can(unitId, if bonus.versus then bonus.versus.statuses :: any else nil)
		end
	end
	local wins = play(function(unit)
		unit.set = bonus
	end, need)
	print(string.format("  %-15s %+5.1f", Gear.sets[id].name, wins - 50))
end
