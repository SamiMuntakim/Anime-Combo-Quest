--!strict
-- What only raid bosses use: HP shared between battles, a passive that long
-- chains set off, and healing that Burn or Poison stops.

local Autoplay = require("../lib/Autoplay")
local BattleSim = require("../../src/shared/BattleSim")
local Moves = require("../../src/shared/Data/Moves")
local Raids = require("../../src/shared/Data/Raids")
local Replay = require("../../src/shared/Meta/Replay")
local Snapshot = require("../../src/shared/Content/Snapshot")
local Table = require("../../src/shared/Meta/Table")

local CHAINS = { "tidebreaker", "orange_fox_ninja", "crimson_crow", "lotus_sage" }

-- Nobody here cleanses, stuns or silences.
local QUIET = { "gale_ronin", "flame_fist", "venom_shade", "iron_monk" }

local function boss(id: string, hp: number, max: number): any
	return Raids.snapshot(Raids.bosses[id], Raids.difficulties.NORMAL, Moves, hp, max)
end

local function run(team: { string }, enemy: any, seed: number): (any, { any })
	return BattleSim.run(
		Snapshot.team(team, { level = 25 }),
		{ enemy },
		seed,
		{ opener = "A", maxRounds = Raids.ROUNDS }
	)
end

local function count(log: { any }, matches: (any) -> boolean): number
	local n = 0
	for _, e in log do
		n += if matches(e) then 1 else 0
	end
	return n
end

return function(t)
	t.describe("Raid bosses", function()
		t.it("start with what is left of their HP", function()
			local state = BattleSim.new(
				Snapshot.team(CHAINS),
				{ boss("raid_redmoon", 1234, 50000) },
				1,
				{ opener = "A" }
			)
			t.expect(state.units.B1.hp).toBe(1234)
			t.expect(state.units.B1.maxHp).toBe(50000)
			local won = run(CHAINS, boss("raid_redmoon", 1234, 50000), 1)
			t.expect(won.winner).toBe("A")
		end)

		t.it("take Poison from a fixed amount, not from the whole pool", function()
			local team = { "gale_ronin", "flame_fist", "venom_shade", "lotus_sage" }
			local _, log = run(team, boss("raid_redmoon", 200000, 200000), 3)
			local ticks = count(log, function(e)
				return e.type == "STATUS_TICK" and e.status == "POISON" and e.target == "B1"
			end)
			assert(ticks > 0, "no poison in this battle")
			for _, e in log do
				if e.type == "STATUS_TICK" and e.status == "POISON" and e.target == "B1" then
					assert(e.damage <= Raids.POISON_HP * 0.05 * 5, `{e.damage}`)
				end
			end
		end)

		t.it("lose their shell to a chain of three", function()
			local broken, longest = 0, 0
			for seed = 1, 20 do
				local _, log = run(CHAINS, boss("raid_basalt", 60000, 60000), seed)
				local chases, shield = 0, false
				for _, e in log do
					if e.type == "CHASE_TRIGGERED" then
						chases = e.chainIndex or chases + 1
						longest = math.max(longest, chases)
					elseif e.type == "TURN_START" then
						chases = 0
					elseif e.type == "STATUS_APPLIED" and e.target == "B1" and e.status == "SHIELD" then
						shield = true
					elseif e.type == "STATUS_APPLIED" and e.target == "B1" and e.status == "DEFENSE_DOWN" then
						broken += if shield and chases >= 3 then 1 else 0
						shield = false
					end
				end
			end
			t.expect(longest >= 3).toBe(true)
			t.expect(broken > 0).toBe(true)
		end)

		t.it("can't heal while they burn or are poisoned", function()
			local poison = { "gale_ronin", "flame_fist", "venom_shade", "lotus_sage" }
			local plain = { "tidebreaker", "orange_fox_ninja", "crimson_crow", "cherry_blossom_medic" }
			local healed = {}
			for i, team in { poison, plain } do
				local state = BattleSim.new(
					Snapshot.team(team, { level = 25 }),
					{ boss("raid_wildroot", 40000, 60000) },
					7,
					{ opener = "A", maxRounds = Raids.ROUNDS }
				)
				healed[i] = 0
				while state.phase ~= "ENDED" do
					local before = state.units.B1.statuses
					local sick = before.BURN ~= nil or before.POISON ~= nil
					for _, e in BattleSim.step(state) do
						if e.type == "HEAL_APPLIED" and e.target == "B1" then
							local after = state.units.B1.statuses
							assert(not (sick and (after.BURN or after.POISON)), "healed anyway")
							healed[i] += e.amount
						end
					end
				end
			end
			t.expect(healed[2] > 5 * healed[1]).toBe(true)
		end)

		t.it("get angry in round 5, and not before", function()
			for seed = 1, 10 do
				local _, log = run(CHAINS, boss("raid_redmoon", 60000, 60000), seed)
				local round, angry = 0, 0
				for _, e in log do
					round = if e.type == "ROUND_START" then e.round else round
					if e.type == "STATUS_APPLIED" and e.target == "B1" and e.status == "ATTACK_UP" then
						angry = round
					end
				end
				t.expect(angry).toBe(5)
			end
		end)

		t.it("change nothing for anyone else", function()
			for seed = 1, 30 do
				local enemies = Snapshot.team(
					{ "iron_monk", "venom_shade", "flame_fist", "lotus_sage" },
					{ level = 10 }
				)
				local same = Table.clone(enemies)
				for _, unit in same do
					unit.startHp = math.huge
				end
				local _, a = BattleSim.run(Snapshot.team(CHAINS, { level = 10 }), enemies, seed)
				local _, b = BattleSim.run(Snapshot.team(CHAINS, { level = 10 }), same, seed)
				t.expect(Table.equal(a, b)).toBe(true)
			end
		end)
	end)

	t.describe("Replay damage", function()
		t.it("is what the enemy team lost, healing counted", function()
			for seed = 1, 10 do
				for id in Raids.bosses do
					local ticket: any = {
						teamA = Snapshot.team(CHAINS, { level = 25 }),
						teamB = Raids.team(Raids.bosses[id], Raids.difficulties.NORMAL, Moves, 30000, 50000),
						seed = seed,
						mode = { kind = "RAID" },
						options = {
							opener = "A",
							manual = { A = true },
							maxRounds = Raids.ROUNDS,
						},
					}
					local outcome: any = Replay.run(ticket, Autoplay(ticket))
					t.expect(outcome.ok).toBe(true)
					local state = BattleSim.run(ticket.teamA, ticket.teamB, seed, {
						opener = "A",
						maxRounds = Raids.ROUNDS,
					})
					t.expect(outcome.damage).toBe(30000 - state.units.B1.hp)
				end
			end
		end)
	end)
end
