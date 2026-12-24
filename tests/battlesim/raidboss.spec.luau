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

		-- A battle the way a raid has it: with the helper and the battlefield.
		local function raid(id: string, hp: number, seed: number, team: { string }?): (any, { any })
			local def = Raids.bosses[id]
			return BattleSim.run(
				Snapshot.team(team or CHAINS, { level = 25 }),
				Raids.team(def, Raids.difficulties.NORMAL, Moves, hp, hp),
				seed,
				{ opener = "A", maxRounds = Raids.ROUNDS, field = def.field }
			)
		end

		t.it("Grandpa Brrr's sneeze freezes whoever has a Mark, and nobody else", function()
			local frozen = 0
			for seed = 1, 20 do
				local _, log = raid("raid_brrr", 200000, seed, QUIET)
				local marked: { [string]: boolean } = {}
				for _, e in log do
					if e.status == "MARK" and e.type == "STATUS_APPLIED" then
						marked[e.target] = true
					elseif e.status == "MARK" and (e.type == "STATUS_EXPIRED" or e.type == "STATUS_CLEANSED") then
						marked[e.target] = nil
					elseif e.status == "FREEZE" and e.type == "STATUS_APPLIED" then
						frozen += 1
						assert(marked[e.target], "froze somebody without a Mark")
					end
				end
			end
			t.expect(frozen > 0).toBe(true)
		end)

		t.it("Duke Fairshare lets one move take the same HP, however big the pool is", function()
			local def, normal = Raids.bosses.raid_fairshare, Raids.difficulties.NORMAL
			for _, max in { 20000, 60000, 150000 } do
				local cap = (Raids.snapshot(def, normal, Moves, max, max).passive :: any).damageCap
				t.expect(cap * max).toBeCloseTo((def.cap :: number) * normal.power, 1)
			end
			-- And it is felt: a strong team does less than to somebody of the same numbers.
			local free = table.clone(def)
			free.cap = nil
			local function left(boss_: any): number
				local state = BattleSim.run(
					Snapshot.team(CHAINS, { level = 60 }),
					Raids.team(boss_, normal, Moves, 90000, 90000),
					4,
					{ opener = "A", maxRounds = Raids.ROUNDS }
				)
				return state.units.B1.hp
			end
			t.expect(left(def) > left(free)).toBe(true)
		end)

		t.it("Lady Lullaby's Echo takes hits for her, and leaves with her", function()
			local caught = 0
			for seed = 1, 10 do
				local state, log = raid("raid_lullaby", 9000, seed)
				local gone = false
				for _, e in log do
					if e.type == "UNIT_DEFEATED" and e.unit == "B2" then
						gone = true
					elseif e.type == "GUARD_REDIRECT" then
						caught += 1
						assert(not gone, "Echo still helps from the bus stop")
					end
				end
				t.expect(state.units.B1.alive or not state.units.B2.alive).toBe(true)
			end
			t.expect(caught > 0).toBe(true)
		end)

		t.it("Baron Boomerang hits back at whoever ends a chain of three", function()
			local back = 0
			for seed = 1, 20 do
				local _, log = raid("raid_boomerang", 200000, seed)
				local chases, last = 0, ""
				for i, e in log do
					if e.type == "TURN_START" then
						chases = 0
					elseif e.type == "CHASE_TRIGGERED" and string.sub(e.chaser, 1, 1) == "A" then
						chases, last = chases + 1, e.chaser
					elseif e.type == "PASSIVE_TRIGGERED" and e.passiveId == "raid_boomerang_passive" and chases > 0 then
						assert(chases >= 3, `after {chases} chases`)
						local hit = log[i + 1]
						if hit.type == "HIT_LANDED" then
							t.expect(hit.target).toBe(last)
							back += 1
						end
					end
				end
			end
			t.expect(back > 0).toBe(true)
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
							field = Raids.bosses[id].field,
						},
					}
					local outcome: any = Replay.run(ticket, Autoplay(ticket))
					t.expect(outcome.ok).toBe(true)
					local state = BattleSim.run(ticket.teamA, ticket.teamB, seed, {
						opener = "A",
						maxRounds = Raids.ROUNDS,
						field = Raids.bosses[id].field,
					})
					-- A helper's HP isn't the pool's.
					t.expect(outcome.damage).toBe(30000 - state.units.B1.hp)
				end
			end
		end)
	end)
end
