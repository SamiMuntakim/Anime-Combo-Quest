--!strict
-- How much the effect of each unique item helps in even fights: random formations of units
-- that can use it, each played twice so that both sides have the item once. One unit wears
-- it, as in the game, and it is one that has a use for it. Prints how often that side wins
-- (50% would be no help), and as a yardstick what a few percent more HP and ATK for the
-- whole side would do: an item may be worth about 3% power at most.
--   lune run tools/item_matrix [battles=3000] [unitLevel=30] [item,item,...]

local process = require("@lune/process")

local BattleSim = require("../src/shared/BattleSim")
local Gear = require("../src/shared/Data/Gear")
local Snapshot = require("../src/shared/Content/Snapshot")
local Units = require("../src/shared/Data/Units")

local BATTLES = tonumber(process.args[1]) or 3000
local LEVEL = tonumber(process.args[2]) or 30
local ONLY = if process.args[3] then string.split(process.args[3], ",") else Gear.itemOrder

-- Whether anything in a unit's kit heals.
local function heals(unitId: string): boolean
	for _, move in Snapshot.unit(unitId).kit :: any do
		for _, effect in move.effects do
			if effect.op == "HEAL" then
				return true
			end
		end
	end
	return false
end

-- Four units; if the item needs something, at least one of them brings it.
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

local function changed(team: any, change: (unit: any, team: any) -> ()): any
	local out = {}
	for i, unit in team do
		out[i] = table.clone(unit)
		out[i].stats = table.clone(unit.stats)
	end
	for _, unit in out do
		change(unit, out)
	end
	return out
end

local function play(change: (unit: any, team: any) -> (), need: ((unitId: string) -> boolean)?): number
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
for _, share in { 0.01, 0.03 } do
	local wins = play(function(unit)
		unit.stats.hp *= 1 + share
		unit.stats.atk *= 1 + share
	end)
	print(string.format("  +%d%% HP and ATK   %+5.1f", share * 100, wins - 50))
end
for _, id in ONLY do
	local item = Gear.items[id]
	local need = if item.effect.healing then heals else nil
	local wins = play(function(unit, team)
		-- Weapons go to whoever hits hardest, charms to whoever stands in front.
		local best = nil
		for _, other in team do
			if not need or need(other.defId) then
				if best == nil or (item.slot == "WEAPON" and other.stats.atk > best.stats.atk) then
					best = other
				end
			end
		end
		unit.items = if unit == best then { item.effect } else nil
	end, need)
	print(string.format("  %-20s %+5.1f", item.name, wins - 50))
end
