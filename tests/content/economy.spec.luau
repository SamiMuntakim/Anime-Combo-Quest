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
local Upgrades = require("../../src/shared/Meta/Upgrades")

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
			for id, def in Gear.byId do
				t.expect(Gear.QUALITY[def.quality] ~= nil and Upgrades.salvageOre(id) > 0).toBe(true)
			end
			for _, main in { "ATK", "HP", "DEF" } do
				local last = 0
				for _, quality in Gear.QUALITIES do
					local found = nil
					for _, id in Gear.order do
						local def = Gear.byId[id]
						-- (Plain gear stops at Legendary: only unique items are Mythic.)
						if def.main == main and def.quality == quality and (not def.item or quality == "MYTHIC") then
							found = def
						end
					end
					if not found then
						continue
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
			for _, book in { StageData.chapters, StageData.hard } do
				for _, chapter in book do
					for _, id in chapter.stages do
						table.insert(stages, StageData.get(id) :: StageData.StageDef)
					end
				end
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
			local story = {}
			for id, chapter in StageData.chapters do
				story[id] = 0
				for _, stageId in chapter.stages do
					local stage = StageData.get(stageId) :: any
					t.expect(stage.reward.resources.FREE_GEMS).toBe(nil)
					story[id] += stage.firstClear.resources.FREE_GEMS or 0
				end
				for _, chest in chapter.chests do
					t.expect((chest.reward.resources :: any).FREE_GEMS).toBe(nil)
				end
			end
			local waves = 0
			for n = 1, 60 do -- as far as a free player gets in a month
				local wave = StageData.wave(n) :: any
				t.expect(wave.reward.resources.FREE_GEMS).toBe(nil)
				waves += if wave.firstClear then wave.firstClear.resources.FREE_GEMS or 0 else 0
			end
			local function pulls(days: number, weeks: number, chapters: number): number
				local gems = Economy.PROLOGUE_GEMS
					+ (Economy.CHECK_IN_GEMS + Economy.DAILY_TRACK_GEMS) * days
					+ Economy.WEEKLY_TRACK_GEMS * weeks
				for id = 1, chapters do
					gems += story[id]
				end
				return gems / Economy.PULL_COST
			end
			local function between(value: number, low: number, high: number)
				if value < low or value > high then
					error(`{value} pulls, not {low} to {high}`)
				end
			end
			between(pulls(1, 0, 0), 10, 15) -- the first session
			between(pulls(7, 1, 2), Economy.PITY.LEGENDARY, 50) -- a Legendary for sure in week 1
			between(pulls(30, 4, 7), Economy.PITY.MYTHIC, 104) -- and a Mythic in month 1
			between(pulls(60, 8, 10), 150, 185)
			for id = 3, 9 do -- the new chapters add little; the finale is a feast
				t.expect(story[id] <= 150).toBe(true)
			end
			t.expect(story[10]).toBe(400)
			t.expect(waves <= 200).toBe(true)
		end)

		t.it("Legendary gear comes for sure from chapter 5 on, and waves as hard as that", function()
			local function legendary(reward: any): boolean
				for _, item in (reward or {}).gear or {} do
					if Gear.byId[item.defId].quality == "LEGENDARY" then
						return true
					end
				end
				return false
			end
			for id, chapter in StageData.chapters do
				local found = false
				for i, stageId in chapter.stages do
					found = found
						or legendary((StageData.get(stageId) :: any).firstClear)
						or legendary((StageData.get(StageData.hard[id].stages[i]) :: any).firstClear)
				end
				t.expect(found).toBe(id >= 5)
			end
			local first = (StageData.get(StageData.chapters[5].stages[1]) :: any).power
			for n = 1, 200 do
				local wave = StageData.wave(n)
				if legendary(wave.reward) or legendary(wave.firstClear) then
					t.expect(wave.power >= first).toBe(true)
				end
			end
		end)

		t.it("gear costs rise with every +, and +5 is a small part of +10", function()
			t.expect(#Economy.GEAR_UPGRADE).toBe(Economy.GEAR_MAX_LEVEL)
			local first, all, last = 0, 0, 0
			for level, step in Economy.GEAR_UPGRADE do
				t.expect(step.ore > last).toBe(true)
				last = step.ore
				all += step.ore
				first += if level <= 5 then step.ore else 0
			end
			t.expect(first * 3 < all).toBe(true)
		end)

		t.it("odds sum to 100, and players only ever get finished units", function()
			local sum = 0
			for _, weights in { Economy.RARITY_WEIGHT, Economy.PAID_RARITY_WEIGHT } do
				sum = 0
				for _, weight in weights do
					sum += weight
				end
				t.expect(sum).toBe(100)
			end
			for _, id in Banners.standard(false).units do
				t.expect(Units.byId[id].isFixture).toBe(nil)
			end
		end)
	end)
end
