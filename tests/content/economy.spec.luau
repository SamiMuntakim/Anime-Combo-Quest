--!strict
-- Gear, banners, stages and economy tables: legal content, and gem totals that
-- match the budget in docs/04-economy-and-liveops/currency-and-sinks.md.

local Banners = require("../../src/shared/Data/Banners")
local Cosmetics = require("../../src/shared/Data/Cosmetics")
local Economy = require("../../src/shared/Data/Economy")
local Gear = require("../../src/shared/Data/Gear")
local Mobs = require("../../src/shared/Data/Mobs")
local Snapshot = require("../../src/shared/Content/Snapshot")
local StageData = require("../../src/shared/Data/Stages")
local Units = require("../../src/shared/Data/Units")

local QUALITIES = { "COMMON", "REFINED", "MASTERWORK" }

return function(t)
	local function checkReward(where: string, reward: any)
		for resource, amount in reward.resources or {} do
			if not table.find(Economy.RESOURCES, resource) or amount <= 0 or amount % 1 ~= 0 then
				error(`{where}: bad {resource} {amount}`)
			end
		end
		for _, item in reward.gear or {} do
			if not Gear.byId[item.defId] then
				error(`{where}: unknown gear {item.defId}`)
			elseif not table.find(Gear.legalSecondaries(item.defId), item.secondary or "CRIT_RATE") then
				error(`{where}: {item.defId} can't have {item.secondary}`)
			end
		end
		for _, id in reward.cosmetics or {} do
			if not Cosmetics.byId[id] then
				error(`{where}: unknown cosmetic {id}`)
			end
		end
	end

	t.describe("Economy content", function()
		t.it("gear comes in every quality, and better quality is always stronger", function()
			for _, main in { "ATK", "HP", "DEF" } do
				local last = 0
				for _, quality in QUALITIES do
					local found = nil
					for _, id in Gear.order do
						local def = Gear.byId[id]
						if def.main == main and def.quality == quality then
							found = def
						end
					end
					local def = found :: Gear.GearDef
					t.expect(def.slot).toBe(if main == "ATK" then "WEAPON" else "CHARM")
					local amount = (Gear.bonuses(def.id, 0, "CRIT_RATE") :: any)[main]
					t.expect(amount > last).toBe(true)
					last = amount
				end
			end
		end)

		t.it("stages have real enemies, legal rewards and plain numbers", function()
			local stages = { StageData.get("prologue") :: StageData.StageDef }
			for _, id in StageData.chapters[1].stages do
				table.insert(stages, StageData.get(id) :: StageData.StageDef)
			end
			for n = 1, 100 do
				table.insert(stages, StageData.wave(n))
			end
			for _, stage in stages do
				t.expect(#stage.enemies >= 1 and #stage.enemies <= 4).toBe(true)
				for _, enemy in stage.enemies do
					if not (Units.byId[enemy.unitId] or Mobs.byId[enemy.unitId]) then
						error(`{stage.id}: unknown enemy {enemy.unitId}`)
					end
				end
				for _, unit in Snapshot.enemies(stage) do
					for _, stat in { unit.stats.hp, unit.stats.atk, unit.stats.def } do
						t.expect(stat % 1).toBe(0)
					end
				end
				t.expect(#stage.tint).toBe(3)
				checkReward(stage.id, stage.reward)
				checkReward(stage.id, stage.firstClear or {})
			end
			for _, chest in StageData.chapters[1].chests do
				checkReward(`chest {chest.stars}`, chest.reward)
			end
		end)

		t.it("chapter 1 has ten stages with a mid-boss, a boss and rising power", function()
			local stages = StageData.chapters[1].stages
			t.expect(#stages).toBe(10)
			local last = 0
			for i, id in stages do
				local stage = StageData.get(id) :: StageData.StageDef
				t.expect(stage.boss).toBe(i == 5 or i == 10)
				t.expect(stage.star ~= nil).toBe(true)
				t.expect(stage.power > last).toBe(true)
				last = stage.power
			end
		end)

		t.it("gems from play match the budget", function()
			local story = 0
			for i, id in StageData.chapters[1].stages do
				local stage = StageData.get(id) :: any
				t.expect(stage.reward.resources.FREE_GEMS).toBe(nil)
				local gems = stage.firstClear.resources.FREE_GEMS or 0
				t.expect(gems).toBe(if i == 5 then 100 elseif i == 10 then 500 else 0)
				story += gems
			end
			for _, chest in StageData.chapters[1].chests do
				t.expect((chest.reward.resources :: any).FREE_GEMS).toBe(nil)
			end
			local waves = 0
			for n = 1, 60 do -- as far as a free player gets in a month
				local wave = StageData.wave(n) :: any
				t.expect(wave.reward.resources.FREE_GEMS).toBe(nil)
				waves += if wave.firstClear then wave.firstClear.resources.FREE_GEMS or 0 else 0
			end
			local function total(days: number, weeks: number): number
				return Economy.PROLOGUE_GEMS + Economy.CHECK_IN_GEMS * days + Economy.WEEKLY_TRACK_GEMS * weeks + story
			end
			t.expect(total(1, 0)).toBe(1000)
			t.expect(total(7, 1)).toBe(2000)
			t.expect(total(30, 4)).toBe(5500)
			t.expect(waves <= 5500 * 0.03).toBe(true)
		end)

		t.it("odds sum to 100, and players only ever get finished units", function()
			local sum = 0
			for _, weight in Economy.RARITY_WEIGHT do
				sum += weight
			end
			t.expect(sum).toBe(100)
			for _, id in Banners.standard(false).units do
				t.expect(Units.byId[id].isFixture).toBe(nil)
			end
		end)
	end)
end
