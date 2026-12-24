--!strict
-- The deep waves (61 and on): line-ups the rules of Data/WaveCrews make, what is
-- special about them, and their prizes. How often they are won: meta/stages.

local Fixtures = require("../lib/Fixtures")
local Gear = require("../../src/shared/Data/Gear")
local Mobs = require("../../src/shared/Data/Mobs")
local Moves = require("../../src/shared/Data/Moves")
local Snapshot = require("../../src/shared/Content/Snapshot")
local Stages = require("../../src/shared/Data/Stages")
local WaveCrews = require("../../src/shared/Data/WaveCrews")
local WaveTrim = require("../../src/shared/Data/WaveTrim")

local FIRST, LAST = 61, 160 -- once around

local function digest(text: string): number
	local hash = 5381
	for i = 1, #text do
		hash = (hash * 33 + string.byte(text, i)) % 4294967296
	end
	return hash
end

local function wave(n: number): any
	return Stages.wave(n)
end

return function(t)
	t.describe("Infinite Waves", function()
		t.it("one to sixty are what they always were", function()
			local all = {}
			for n = 1, 60 do
				all[n] = Fixtures.serialize({ wave(n) })
			end
			-- Taken when the deep waves came, from the waves as they were before.
			t.expect(digest(table.concat(all, "\n"))).toBe(3872634481)
		end)

		t.it("deep ones have no two of the same, and one of each job", function()
			for n = FIRST, LAST do
				local stage = wave(n)
				local seen: { [string]: boolean } = {}
				local helpers, hiders, giants, hitters = 0, 0, 0, 0
				t.expect(#stage.enemies).toBe(if stage.boss then 3 else 4)
				for i, enemy in stage.enemies do
					local mob = Mobs.byId[enemy.unitId]
					local passive: any = mob.passive or {}
					assert(not seen[mob.id], `wave {n}: two of {mob.id}`)
					seen[mob.id] = true
					t.expect(enemy.boss).toBe(stage.boss and i == 2)
					t.expect(mob.tier).toBe(if enemy.boss then "ELITE" else "NORMAL")
					local helps = string.find((Moves[mob.kit.ATTACK] :: any).target, "ALLY") ~= nil
					helpers += if helps then 1 else 0
					hitters += if helps then 0 else 1
					hiders += if passive.immuneWhile then 1 else 0
					giants += if mob.stats.hp > 2000 and not enemy.boss then 1 else 0
				end
				assert(helpers <= 1 and hiders <= 1 and giants <= 1 and hitters >= 2, `wave {n}: a lopsided line-up`)
			end
		end)

		t.it("ten in a row are in one world, with its crew, all different", function()
			for n = FIRST, LAST, 10 do
				local world = wave(n).world
				t.expect(world).toBe(((n - FIRST) // 10 + 2) % #Stages.chapters + 1)
				local crew = string.match(wave(n).enemies[1].unitId, "^%a+")
				local lineups: { [string]: boolean }, met, count = {}, {}, 0
				for i = 0, 9 do
					local stage = wave(n + i)
					t.expect(stage.world).toBe(world)
					t.expect(stage.modifier).toBe(wave(n).modifier)
					t.expect(stage.field).toBe(wave(n).field)
					local ids, guests = {}, 0
					for k, enemy in stage.enemies do
						ids[k] = enemy.unitId
						guests += if string.match(enemy.unitId, "^%a+") == crew then 0 else 1
						if not met[enemy.unitId] then
							met[enemy.unitId] = true
							count += 1
						end
					end
					t.expect(guests).toBe(if i == 8 then 1 else 0) -- somebody is early
					table.sort(ids)
					local key = table.concat(ids, ",")
					assert(not lineups[key], `wave {n + i}: that line-up was there before`)
					lineups[key] = true
				end
				assert(count >= 10, `world {world} shows only {count} of its crew`)
				t.expect(wave(n + 4).enemies[2].unitId ~= wave(n + 9).enemies[2].unitId).toBe(true)
			end
			t.expect(wave(60).world).toBe(nil)
		end)

		t.it("every line-up has been measured", function()
			for n = FIRST, LAST do
				local key = WaveCrews.key(n, WaveCrews.of(n).entries)
				assert(WaveTrim[key], `wave {n} changed ({key}): run lune run tools/wave_tune`)
			end
		end)

		t.it("a hundred waves on, the same crew is back and stronger", function()
			for n = FIRST, LAST, 7 do
				local now, later = wave(n), wave(n + 100)
				for i, enemy in now.enemies do
					t.expect(later.enemies[i].unitId).toBe(enemy.unitId)
					t.expect(later.enemies[i].level > enemy.level).toBe(true)
				end
			end
		end)

		t.it("deep modifiers and battlefields can be read, and are not all the same", function()
			local names: { [string]: boolean }, new = {}, 0
			for _, modifier in Stages.deepModifiers do
				t.expect(names[modifier.name]).toBe(nil)
				names[modifier.name] = true
				t.expect(#modifier.text <= 90).toBe(true)
				new += if table.find(Stages.modifiers, modifier) then 0 else 1
			end
			t.expect(new >= 4).toBe(true)
			local fields, count = {}, 0
			for n = FIRST, LAST, 10 do
				local field = wave(n).field
				if field then
					t.expect(fields[field.id]).toBe(nil)
					fields[field.id] = true
					count += 1
					t.expect(#field.name <= 16 and #field.text <= 90).toBe(true)
				end
			end
			t.expect(count).toBe(5)
			for n = 1, 60 do
				t.expect(wave(n).field).toBe(nil)
			end
		end)

		t.it("modifiers do what they say", function()
			local seen = {}
			for n = FIRST, LAST, 10 do
				local stage = wave(n)
				local modifier = stage.modifier
				local plain = table.clone(stage)
				plain.modifier = nil
				local with, without = Snapshot.enemies(stage), Snapshot.enemies(plain)
				seen[modifier.id] = true
				for i, unit in with do
					local before = without[i]
					t.expect(unit.stats.critRate).toBeCloseTo(before.stats.critRate + (modifier.crit or 0), 5)
					t.expect(unit.stats.hp).toBe(
						math.floor(
							Snapshot.stats(before.defId, stage.enemies[i].level).hp
								* stage.enemies[i].hp
								* (modifier.hp or 1)
						)
					)
					local immune = if unit.passive then unit.passive.immuneStatuses or {} else {}
					for _, status in modifier.immune or {} do
						t.expect(table.find(immune, status) ~= nil).toBe(true)
					end
					-- The trick the mob had is still there.
					if before.passive then
						t.expect((unit.passive :: any).name).toBe(before.passive.name)
					end
				end
			end
			t.expect(seen.WIDE_AWAKE and seen.GRUMPY and seen.LUCKY and seen.GLASSY and seen.BULKY).toBe(true)
		end)

		t.it("every ten pay a piece of a set, and by 200 all seven are whole", function()
			local halves: { [string]: number } = {}
			local last = 0
			for n = 70, 200, 10 do
				local first = wave(n).firstClear
				t.expect(#first.gear).toBe(1)
				local def = Gear.byId[first.gear[1].defId]
				halves[def.set :: string] = (halves[def.set :: string] or 0) + 1
				t.expect(table.find(Gear.legalSecondaries(def.id), first.gear[1].secondary) ~= nil).toBe(true)
				t.expect(first.resources.GEAR_ORE > last).toBe(true)
				last = first.resources.GEAR_ORE
				t.expect(first.resources.FREE_GEMS).toBe(if n % 25 == 0 then 50 else nil)
			end
			for _, id in Gear.setOrder do
				t.expect(halves[id]).toBe(2)
			end
			t.expect(wave(200).firstClear.pets).toEqual({ "sun_lion" })
		end)
	end)
end
