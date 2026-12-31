--!strict
-- The red dots that lead to free power: a copy to use, an awakening, an empty gear place.

local Page = require("../../tools/ui/preview/Page")

return function(t)
	local function copy(unitId: string): any
		return { unitId = unitId, paid = false, originSource = "summon", createdAt = 1 }
	end
	-- The team wears everything it can and has no Shards, so nothing waits.
	local function calm(change: ((any) -> ())?): Page.Page
		local page = Page.new({
			state = "midgame",
			edit = function(state: any)
				state.profile.wallet.AWAKEN_MAT = 0
				state.profile.copies = {}
				state.profile.gear = {}
				for _, unit in state.profile.roster do
					unit.weapon, unit.charm = nil, nil
				end
				if change then
					change(state.profile)
				end
			end,
		})
		return page
	end
	local function ready(page: Page.Page): boolean
		return page:module("App/Ready").check("Units")
	end
	local function piece(defId: string): any
		return {
			defId = defId,
			level = 0,
			secondary = "HP",
			origin = "test",
			paidDerived = false,
			bound = true,
			favorite = false,
			createdAt = 0,
		}
	end

	t.describe("Waiting", function()
		t.it("has no dot when nothing waits, however much there is to level with", function()
			local page = calm(function(p)
				p.wallet.GOLD, p.wallet.UNIT_XP = 1000000, 1000000
			end)
			t.expect(ready(page)).toBe(false)
		end)

		t.it("leads to a copy, for a hero outside the team too, and goes away with it", function()
			local page = calm(function(p)
				p.roster.limitless_frost = { level = 1, awakening = 0, grade = 3, obtainedAt = 1 }
				p.copies.c1 = copy("limitless_frost")
			end)
			t.expect(ready(page)).toBe(true)
			page:open("Units", { unitId = "yellow_flash" })
			t.expect(page:has("Unit_limitless_frost.Ready")).toBe(true)
			t.expect(page:has("Unit_yellow_flash.Ready")).toBe(false)
			page:click("Unit_limitless_frost")
			t.expect(page:has("Grade.Ready")).toBe(true)
			page:click("Grade")
			page:step(0.4)
			page:click("UseCopy")
			page:step(0.5)
			t.expect(ready(page)).toBe(false)
			t.expect(page:has("Unit_limitless_frost.Ready")).toBe(false)
			t.expect(table.concat(page:problems(), "\n")).toBe("")
		end)

		t.it("says nothing about a copy that a +5 hero can't use", function()
			local page = calm(function(p)
				p.roster.yellow_flash.grade = 5
				p.copies.c1 = copy("yellow_flash")
			end)
			t.expect(ready(page)).toBe(false)
		end)

		t.it("leads to an empty gear place while the bag has something for it", function()
			local page = calm(function(p)
				p.gear.w = piece("weapon_common")
				for id, unit in p.roster do -- one place, one piece
					if id ~= "yellow_flash" then
						p.gear["w_" .. id] = piece("weapon_common")
						unit.weapon = "w_" .. id
					end
				end
			end)
			t.expect(ready(page)).toBe(true)
			page:open("Units", { unitId = "yellow_flash", tab = "gear" })
			t.expect(page:has("Unit_yellow_flash.Ready")).toBe(true)
			t.expect(page:has("Slot_WEAPON.Add.Ready")).toBe(true)
			t.expect(page:has("Slot_CHARM.Add.Ready")).toBe(false)
			page:click("EquipBest")
			page:step(1)
			t.expect(ready(page)).toBe(false)
			t.expect(page:has("Unit_yellow_flash.Ready")).toBe(false)
			-- One on the bench doesn't count, and neither does gear before it opens.
			local bench = calm(function(p)
				p.gear.w = piece("weapon_common")
				p.teams.presets[p.teams.active].slots = { "", "", "", "" }
			end)
			t.expect(ready(bench)).toBe(false)
			local early = calm(function(p)
				p.gear.w = piece("weapon_common")
				p.story.stars = { ["s1-01"] = 3 }
			end)
			t.expect(ready(early)).toBe(false)
		end)

		t.it("marks an awakening for the team only", function()
			local page = calm(function(p)
				p.wallet.AWAKEN_MAT, p.wallet.GOLD = 25, 500
			end)
			t.expect(ready(page)).toBe(true)
			local bench = calm(function(p)
				p.wallet.AWAKEN_MAT, p.wallet.GOLD = 25, 500
				p.teams.presets[p.teams.active].slots = { "", "", "", "" }
			end)
			t.expect(ready(bench)).toBe(false)
		end)
	end)
end
