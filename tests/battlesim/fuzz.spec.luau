--!strict
-- Random battles from the content roster: always terminate, never produce bad
-- numbers, and replay bit-identically from the same seed.

local BattleSim = require("../../src/shared/BattleSim")
local Fixtures = require("../lib/Fixtures")
local Mobs = require("../../src/shared/Data/Mobs")
local Snapshot = require("../../src/shared/Content/Snapshot")
local Units = require("../../src/shared/Data/Units")

local BATTLES = 1000
local REPLAYS = 50

local function randomTeam(rng, size: number)
	local pool = table.clone(Units.order)
	table.move(Mobs.order, 1, #Mobs.order, #pool + 1, pool)
	local ids = {}
	for _ = 1, size do
		local i = BattleSim.Rng.int(rng, 1, #pool)
		table.insert(ids, table.remove(pool, i))
	end
	return Snapshot.team(ids, { level = BattleSim.Rng.int(rng, 1, 20) })
end

local function isInt(n: any): boolean
	return type(n) == "number" and n == n and n == math.floor(n) and n >= 0
end

return function(t)
	t.describe("Fuzz", function()
		t.it(`{BATTLES} random battles terminate with sane numbers`, function()
			local gen = BattleSim.Rng.new(2026)
			for i = 1, BATTLES do
				local a = randomTeam(gen, BattleSim.Rng.int(gen, 1, 4))
				local b = randomTeam(gen, BattleSim.Rng.int(gen, 1, 4))
				local opener = if BattleSim.Rng.chance(gen, 0.5) then "A" else "B"
				local state, log = BattleSim.run(a, b, i, { opener = opener })

				t.expect(state.phase).toBe("ENDED")
				t.expect(log[#log].type).toBe("BATTLE_END")
				for _, e in log do
					if e.type == "HIT_LANDED" or e.type == "STATUS_TICK" or e.type == "HEAL_APPLIED" then
						if not (isInt(e.damage or e.amount) and isInt(e.hp)) then
							error(`battle {i}: bad numbers in {e.type}`)
						end
					end
				end
				for _, unit in state.units do
					if unit.hp < 0 or unit.hp > unit.maxHp or unit.hp ~= math.floor(unit.hp) then
						error(`battle {i}: {unit.id} hp {unit.hp}/{unit.maxHp}`)
					end
				end
			end
		end)

		t.it(`same seed replays identically ({REPLAYS} battles)`, function()
			local gen = BattleSim.Rng.new(7)
			for i = 1, REPLAYS do
				local a = randomTeam(gen, 4)
				local b = randomTeam(gen, 4)
				local _, log1 = BattleSim.run(a, b, i * 7919)
				local _, log2 = BattleSim.run(a, b, i * 7919)
				t.expect(Fixtures.serialize(log1) == Fixtures.serialize(log2)).toBeTruthy()
			end
		end)

		t.it("different seeds can produce different battles", function()
			local a = Snapshot.team({ "gale_ronin", "flame_fist", "iron_monk", "venom_shade" })
			local b = Snapshot.team({ "lotus_sage", "iron_monk", "venom_shade", "flame_fist" })
			local seen = {}
			local distinct = 0
			for seed = 1, 10 do
				local _, log = BattleSim.run(a, b, seed)
				local key = Fixtures.serialize(log)
				if not seen[key] then
					seen[key] = true
					distinct += 1
				end
			end
			t.expect(distinct > 1).toBeTruthy()
		end)
	end)
end
