--!strict
-- Pet data: small numbers, art for everyone, and rewards that name real pets.

local Economy = require("../../src/shared/Data/Economy")
local Events = require("../../src/shared/Data/Events")
local PetData = require("../../src/client/UI/PetData")
local Pets = require("../../src/shared/Data/Pets")
local Quests = require("../../src/shared/Data/Quests")
local Raids = require("../../src/shared/Data/Raids")
local Stages = require("../../src/shared/Data/Stages")

return function(t)
	t.describe("Pet data", function()
		t.it("eight Rare, eight Epic, five Legendary, three Mythic, all different", function()
			local count: { [string]: number } = {}
			local names = {}
			for _, petId in Pets.order do
				local def = Pets.byId[petId]
				count[def.rarity] = (count[def.rarity] or 0) + 1
				t.expect(names[def.name] or names[def.start.name]).toBe(nil)
				names[def.name], names[def.start.name] = true, true
				t.expect(#def.text > 10 and #def.text <= 60).toBe(true)
			end
			t.expect(count.RARE).toBe(8)
			t.expect(count.EPIC).toBe(8)
			t.expect(count.LEGENDARY).toBe(5)
			t.expect(count.MYTHIC).toBe(3)
		end)

		t.it("bonuses are small and grow with every level", function()
			for _, petId in Pets.order do
				local def = Pets.byId[petId]
				local total = 0
				for stat, top in def.team do
					total += top
					for level = 2, Pets.MAX_LEVEL do
						t.expect((Pets.team(petId, level) :: any)[stat] > (Pets.team(petId, level - 1) :: any)[stat])
							.toBe(true)
					end
					t.expect(math.abs((Pets.team(petId, Pets.MAX_LEVEL) :: any)[stat] - top) < 1e-9).toBe(true)
				end
				t.expect(total > 0 and total <= 0.11).toBe(true)
			end
			t.expect(#Economy.PET_HEARTS).toBe(Pets.MAX_LEVEL - 1)
		end)

		t.it("every pet has its own row of art", function()
			local rows = {}
			for _, petId in Pets.order do
				local at = (PetData.pets :: any)[petId]
				t.expect(at ~= nil and rows[at.row] == nil).toBe(true)
				rows[at.row] = true
				t.expect((at.row + 1) * PetData.cell <= PetData.height).toBe(true)
			end
		end)

		t.it("every pet can be earned outside the Den, without paying", function()
			local found = {}
			local function add(reward: any)
				for _, petId in if reward then reward.pets or {} else {} do
					t.expect(Pets.byId[petId] ~= nil).toBe(true)
					found[petId] = true
				end
			end
			for _, chapters in { Stages.chapters, Stages.hard } do
				for _, chapter in chapters do
					for _, stageId in chapter.stages do
						add((Stages.get(stageId) :: any).firstClear)
					end
				end
			end
			for n = 1, 200 do
				add(Stages.wave(n).firstClear)
			end
			for _, boss in Raids.ROTATION do
				add({ pets = { boss.pet } })
			end
			for _, def in Quests.achievements do
				for _, tier in def.tiers do
					add(tier.reward)
				end
			end
			for _, petId in Pets.order do
				t.expect(found[petId]).toBe(true)
			end
			for _, event in Events.list do
				for _, item in event.shop do
					add(item.reward)
				end
			end
		end)
	end)
end
