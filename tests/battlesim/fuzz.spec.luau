--!strict
-- Random battles from the content roster: always terminate, never produce bad
-- numbers, and replay bit-identically from the same seed.

local Autoplay = require("../lib/Autoplay")
local BattleSim = require("../../src/shared/BattleSim")
local Fixtures = require("../lib/Fixtures")
local Mobs = require("../../src/shared/Data/Mobs")
local Replay = require("../../src/shared/Meta/Replay")
local Snapshot = require("../../src/shared/Content/Snapshot")
local Toolbox = require("../lib/Toolbox")
local Units = require("../../src/shared/Data/Units")

local BATTLES = 1000
local REPLAYS = 50
local TOOLBOX = 600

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

		t.it(`{TOOLBOX} battles with the whole enemy toolbox stay sane, and replay the same`, function()
			local gen = BattleSim.Rng.new(31)
			local seen: { [string]: number } = {}
			for i = 1, TOOLBOX do
				local a = randomTeam(gen, BattleSim.Rng.int(gen, 1, 4))
				local b = randomTeam(gen, BattleSim.Rng.int(gen, 1, 4))
				Toolbox.equip(gen, a)
				Toolbox.equip(gen, b)
				local options = Toolbox.options(gen)
				local state, log = BattleSim.run(a, b, i, options)
				t.expect(log[#log].type).toBe("BATTLE_END")
				t.expect(#log < 6000).toBe(true)
				local alive: { [string]: boolean } = {}
				for id in state.units do
					alive[id] = true
				end
				for _, e in log do
					seen[e.type] = (seen[e.type] or 0) + 1
					if e.type == "HIT_LANDED" or e.type == "STATUS_TICK" or e.type == "HEAL_APPLIED" then
						if not (isInt(e.damage or e.amount) and isInt(e.hp)) then
							error(`battle {i}: bad numbers in {e.type}`)
						end
						t.expect(alive[e.target]).toBe(true)
					elseif e.type == "UNIT_DEFEATED" then
						alive[e.unit] = false
					elseif e.type == "UNIT_REVIVED" then
						t.expect(alive[e.unit]).toBe(false)
						alive[e.unit] = true
					end
				end
				for id, unit in state.units do
					t.expect(unit.alive).toBe(alive[id])
					t.expect(unit.hp >= 0 and unit.hp <= unit.maxHp and unit.hp == math.floor(unit.hp)).toBe(true)
				end
				local _, again = BattleSim.run(a, b, i, options)
				t.expect(Fixtures.serialize(log) == Fixtures.serialize(again)).toBe(true)
				-- What the server makes of the player's inputs.
				local played = table.clone(options)
				played.manual = { A = true }
				local ticket: any = { teamA = a, teamB = b, seed = i, options = played }
				local outcome: any = Replay.run(ticket, Autoplay(ticket))
				t.expect(outcome.ok).toBe(true)
				t.expect(outcome.won).toBe(state.winner == "A")
				t.expect(outcome.turns).toBe(state.turnCount)
			end
			for _, event in
				{
					"PHASE_STARTED",
					"FIELD_TRIGGERED",
					"UNIT_REVIVED",
					"STATUS_BROKEN",
					"DAMAGE_BLOCKED",
					"FREEZE_SKIPPED_TURN",
					"SLEEP_SKIPPED_TURN",
				}
			do
				t.expect((seen[event] or 0) > 20).toBe(true)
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
