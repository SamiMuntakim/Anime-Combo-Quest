--!strict
-- Pets in battle: what they add, and that a battle without one is exactly what
-- it was before pets existed.

local BattleSim = require("../../src/shared/BattleSim")
local Fixtures = require("../lib/Fixtures")
local Pets = require("../../src/shared/Data/Pets")
local Snapshot = require("../../src/shared/Content/Snapshot")

local F = Fixtures

-- Two teams that use every effect and most passives, with numbers of their own,
-- so tuning the real roster never changes this fight.
local function fighters(): { any }
	local function unit(name: string, element: string, stats: any, kit: any, passive: any)
		return F.unit({ defId = name, name = name, element = element, stats = stats, kit = kit, passive = passive })
	end
	local function passive(fields: any): any
		fields.id, fields.name = "p", "P"
		return fields
	end
	return {
		unit("burner", "FIRE", { hp = 900, atk = 140, def = 60, critRate = 0.2 }, {
			ATTACK = F.move("ATTACK", {
				hits = 3,
				effects = { { op = "DAMAGE", mult = 1 }, { op = "COMBO", state = "LOW_FLOAT" } },
			}),
			SKILL = F.move("SKILL", {
				target = "SPLASH_ENEMY",
				effects = { { op = "DAMAGE", mult = 0.8 }, { op = "STATUS", status = "BURN" } },
			}),
			ULT = F.move("ULT", { target = "AOE_ENEMY", hits = 5 }),
			CHASE = F.move("CHASE", { triggers = { "KNOCKDOWN" } }),
		}, passive({ onKill = { { op = "SKILL_CHARGE", count = 9 }, { op = "STATUS", status = "ATTACK_UP" } } })),
		unit("healer", "WATER", { hp = 1000, atk = 110, def = 80, critRate = 0.05 }, {
			SKILL = F.move("SKILL", {
				target = "LOWEST_HP_ALLY",
				effects = { { op = "HEAL", mult = 2 }, { op = "CLEANSE", count = 2 } },
			}),
			ULT = F.move("ULT", {
				target = "AOE_ALLY",
				effects = {
					{ op = "HEAL", mult = 1.5 },
					{ op = "STATUS", status = "REGEN" },
					{ op = "SHIELD", mult = 0.1, scale = "MAX_HP" },
				},
			}),
			CHASE = F.move("CHASE", { triggers = { "HIGH_FLOAT" } }),
		}, passive({ healingPct = 0.15, overhealShield = 0.5 })),
		unit(
			"dodger",
			"WIND",
			{ hp = 800, atk = 130, def = 50, critRate = 0.15 },
			{
				SKILL = F.move("SKILL", {
					effects = {
						{ op = "DISPEL" },
						{ op = "DAMAGE", mult = 1.4 },
						{ op = "COMBO", state = "HIGH_FLOAT" },
						{ op = "STATUS", status = "STUN", chance = 0.5 },
					},
				}),
				ULT = F.move("ULT", {
					effects = { { op = "DAMAGE", mult = 2, ignoreDef = true }, { op = "STATUS", status = "POISON" } },
				}),
				CHASE = F.move("CHASE", {
					triggers = { "LOW_FLOAT" },
					effects = { { op = "DAMAGE", mult = 0.6 }, { op = "COMBO", state = "KNOCKDOWN" } },
				}),
			},
			passive({
				onBattleStart = { { op = "STATUS", status = "DODGE" } },
				onDodge = { { op = "STATUS", status = "SILENCE" } },
			})
		),
		unit("tank", "DARK", { hp = 1300, atk = 90, def = 120, critRate = 0 }, {
			SKILL = F.move("SKILL", {
				target = "SELF",
				effects = {
					{ op = "TAUNT", duration = 2 },
					{ op = "GUARD", duration = 2 },
					{ op = "STATUS", status = "COUNTERATTACK" },
				},
			}),
			ULT = F.move("ULT", {
				target = "AOE_ENEMY",
				effects = { { op = "DAMAGE", mult = 0.7 }, { op = "STATUS", status = "DEFENSE_DOWN" } },
			}),
			CHASE = F.move("CHASE", { triggers = { "KNOCKDOWN", "KNOCKBACK" } }),
		}, passive({ maxHpPct = 0.2, lastStand = { { op = "HEAL", mult = 0.2, scale = "MAX_HP" } } })),
	}
end

-- One number for a whole event log.
local function digest(text: string): number
	local hash = 5381
	for i = 1, #text do
		hash = (hash * 33 + string.byte(text, i)) % 4294967296
	end
	return hash
end

-- How many of a full team each target is.
local REACH: { [string]: number } = { ALLIES = 4, ENEMIES = 4, FRONT_ALLIES = 2, FRONT_ENEMIES = 2, FRONT_ENEMY = 1 }

return function(t)
	t.describe("Pets in battle", function()
		t.it("a battle without a pet always has the same event log", function()
			local team = fighters()
			local logs = {}
			for seed = 1, 60 do
				local other = { team[seed % 4 + 1], team[(seed + 1) % 4 + 1], team[(seed + 2) % 4 + 1] }
				if seed % 2 == 0 then
					table.insert(other, team[(seed + 3) % 4 + 1])
				end
				local _, log = BattleSim.run(team, other, seed, {
					opener = if seed % 3 == 0 then "B" else "A",
					secondSideShield = if seed % 5 == 0 then 0.12 else nil,
				})
				table.insert(logs, F.serialize(log))
			end
			-- Taken from the sim when turn bars came in. Retake it when the rules change.
			t.expect(digest(table.concat(logs, "\n"))).toBe(2529284552)
		end)

		-- The state right after the pets acted, and the log so far.
		local function begin(pets: any, fields: any?): (any, { any })
			local team = fighters()
			local options = table.clone(fields or {})
			options.pets = pets
			local state = BattleSim.new(team, team, 1, options)
			return state, state.events
		end
		local function of(log: { any }, kind: string): { any }
			local out = {}
			for _, e in log do
				if e.type == kind then
					table.insert(out, e)
				end
			end
			return out
		end

		t.it("adds its bonus to its own team only", function()
			local plain = begin(nil)
			local with = begin({ A = Pets.snapshot("star_whale", 10) })
			for i, id in with.sides.A do
				local before, after = plain.units[id], with.units[id]
				-- The bonus comes before the unit's own passive, rounded down each time.
				local own = if i == 4 then 1.2 else 1
				t.expect(math.abs(after.maxHp - before.maxHp * 1.05) <= own + 1).toBe(true)
				t.expect(after.stats.def).toBe(math.floor(before.stats.def * 1.03))
				t.expect(after.stats.atk).toBe(before.stats.atk)
			end
			for _, id in with.sides.B do
				t.expect(with.units[id].maxHp).toBe(plain.units[id].maxHp)
			end
		end)

		t.it("each pet does its thing once, on the right units", function()
			for _, petId in Pets.order do
				local def = Pets.byId[petId]
				local pet = Pets.snapshot(petId, 10)
				for _, effect in pet.start.effects do
					effect.chance = nil -- so it is seen every time
				end
				-- One that waits for a round is let loose at once: when it acts is below.
				pet.start.round = nil
				local state, log = begin({ B = pet })
				local acts = of(log, "PET_TRIGGERED")
				t.expect(#acts).toBe(1)
				t.expect(acts[1].side).toBe("B")
				t.expect(acts[1].petId).toBe(petId)
				local kinds: { [string]: boolean } = {}
				for _, effect in def.start.effects do
					kinds[effect.status or effect.op] = true
				end
				local touched = {}
				for _, e in log do
					local dodged = e.type == "MOVE_DODGED"
					if (e.source or e.attacker) == "petB" and e.target or dodged then
						touched[e.target] = true
						t.expect(dodged or e.type == "HIT_LANDED" or kinds[e.status]).toBe(true)
					end
				end
				local count = 0
				for id in touched do
					count += 1
					t.expect(string.sub(id, 1, 1)).toBe(if string.find(def.start.on, "ALLIES") then "B" else "A")
				end
				-- Charging Skills and Ults leaves nothing to see on anyone.
				if not kinds.ULT_CHARGE then
					t.expect(count).toBe(REACH[def.start.on])
				end
				t.expect(#of(log, "COMBO_STATE_APPLIED")).toBe(0)
				t.expect(state.units.petB).toBe(nil)
			end
		end)

		t.it("some wait for a round of the battle, and act once", function()
			local waiting = 0
			for _, petId in Pets.order do
				local round = Pets.byId[petId].start.round
				if round then
					waiting += 1
					local team = Snapshot.team({ "iron_monk", "iron_monk", "lotus_sage", "lotus_sage" }, { level = 5 })
					local _, log = BattleSim.run(team, team, 3, { pets = { A = Pets.snapshot(petId, 10) } })
					local now, at = 0, {}
					for _, e in log do
						now = if e.type == "ROUND_START" then e.round else now
						if e.type == "PET_TRIGGERED" then
							table.insert(at, now)
						end
					end
					t.expect(at).toEqual({ round })
				end
			end
			t.expect(waiting > 0).toBe(true)
		end)

		t.it("Drum Roll brings its own team's Ults closer, and nobody else's", function()
			local pet = Pets.snapshot("drum_tanuki", 10)
			pet.start.round = nil
			local plain, with = begin(nil), begin({ A = pet })
			for id, unit in with.units do
				local before = plain.units[id].cooldowns.ULT
				t.expect(unit.cooldowns.ULT).toBe(if unit.side == "A" then math.max(0, before - 1) else before)
			end
		end)

		-- 4-7 begins with three sleeping hunters. Waking them with the pet lost the fight.
		t.it("no pet's own hits wake a sleeping enemy up", function()
			for _, petId in { "button_mouse", "star_whale" } do
				local team = Snapshot.team({ "iron_monk", "lotus_sage" }, { level = 5 })
				local sleepy = Snapshot.team({ "railway_hunter", "railway_hunter" }, { level = 5 })
				local state = BattleSim.new(team, sleepy, 3, { pets = { A = Pets.snapshot(petId, 10) } })
				BattleSim.step(state)
				local hurt = 0
				for _, id in state.sides.B do
					local unit = state.units[id]
					hurt += if unit.hp < unit.maxHp then 1 else 0
					t.expect(unit.statuses.SLEEP ~= nil).toBe(true)
				end
				t.expect(hurt > 0).toBe(true)
			end
		end)

		t.it("Freeze and Sleep from a pet come only some of the time, more often as it grows", function()
			for _, petId in { "popsicle_penguin", "cloud_sheep" } do
				local small = Pets.snapshot(petId, 1).start.effects[1].chance :: number
				local big = Pets.snapshot(petId, 10).start.effects[1].chance :: number
				t.expect(small < big and big < 1).toBe(true)
			end
		end)

		t.it("a pet's shield comes on top of the second side's", function()
			local shield = { secondSideShield = 0.12 }
			local plain = begin(nil, shield)
			local with = begin({ B = Pets.snapshot("moon_rabbit", 10) }, shield)
			local before, after = plain.units.B1, with.units.B1
			local function value(unit: any): number
				for _, status in unit.statuses do
					if status.id == "SHIELD" then
						return status.value
					end
				end
				return 0
			end
			t.expect(value(after)).toBe(math.floor(after.maxHp * 0.12) + math.floor(after.maxHp * 0.05))
			t.expect(value(after) > value(before)).toBe(true)
		end)

		t.it("the side that opens lets its pet go first", function()
			local pets = { A = Pets.snapshot("dewdrop", 1), B = Pets.snapshot("dewdrop", 1) }
			for _, opener in { "A", "B" } do
				local _, log = begin(pets, { opener = opener })
				t.expect(of(log, "PET_TRIGGERED")[1].side).toBe(opener)
			end
		end)

		t.it("the same seed gives the same battle, with any pets", function()
			for i, petId in Pets.order do
				local options: any = {
					pets = {
						A = Pets.snapshot(petId, (i - 1) % Pets.MAX_LEVEL + 1),
						B = Pets.snapshot(Pets.order[#Pets.order + 1 - i], 10),
					},
				}
				local team = fighters()
				local _, one = BattleSim.run(team, team, i, options)
				local _, two = BattleSim.run(team, team, i, options)
				t.expect(F.serialize(one)).toBe(F.serialize(two))
			end
		end)

		-- What a pet's team deals until round 2 starts, as a share of the other team's HP. Without
		-- the strike of a full team combo: a pet can lead Auto to one, but it isn't the pet's.
		local function firstRound(petId: string?): number
			local names = { "yellow_flash", "tidebreaker", "jade_empress", "crimson_crow" }
			local a, b = Snapshot.team(names), Snapshot.team(names)
			local dealt, all, battles = 0, 0, 60
			for seed = 1, battles do
				local pets = if petId then { A = Pets.snapshot(petId, 10) } else nil
				local _, log = BattleSim.run(a, b, seed * 7919, { opener = "A", pets = pets :: any })
				local finishing = false
				for _, e in log do
					if e.type == "TEAM_FINISH" then
						finishing = true
					elseif e.type == "CHAIN_END" then
						finishing = false
					end
					if e.type == "BATTLE_START" then
						for _, unit in e.units do
							all += if unit.side == "B" then unit.maxHp else 0
						end
					elseif e.type == "ROUND_START" and e.round == 2 then
						break
					elseif
						(e.type == "HIT_LANDED" or e.type == "STATUS_TICK")
						and string.sub(e.target, 1, 1) == "B"
						and not finishing
					then
						dealt += e.damage
					end
				end
			end
			return dealt / all
		end

		t.it("no pet decides the first round", function()
			local base = firstRound(nil)
			for _, petId in Pets.order do
				local more = firstRound(petId) - base
				assert(more < 0.45 * base, string.format("%s: %.3f on top of %.3f", petId, more, base))
			end
		end)
	end)
end
