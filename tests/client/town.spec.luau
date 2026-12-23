--!strict
-- The townsfolk on a simulated client: who stands where, talking to them, errands, the
-- TOWN tab, and the pedestals next to the shop.

local Page = require("../../tools/ui/preview/Page")
local PlazaData = require("../../src/shared/Data/Plaza")
local Townsfolk = require("../../src/shared/Data/Townsfolk")

local HALF: { [string]: number } = -- half the width of what stands there
	{ Auction = 160, Shop = 150, Quests = 104, Altar = 150, Gate = 176, Leaders = 64, Arena = 190 }

return function(t)
	local function asked(page: any, name: string): { any }
		local out = {}
		for _, request in page.server.requests do
			if request.name == name then
				table.insert(out, request.args)
			end
		end
		return out
	end
	local function stand(page: any, x: number)
		local me = page:module("App/Plaza").me
		me.x, me.toX = x, x
		page:step(2)
	end
	local function clean(page: any)
		t.expect(table.concat(page:problems(), "\n")).toBe("")
	end
	local function there(page: any, id: string): boolean
		return page.world.gui:FindFirstChild("Folk_" .. id, true) ~= nil
	end
	-- Everybody but one has told all they know.
	local function heardAll(state: any, except: string?)
		for _, id in Townsfolk.order do
			state.profile.hub.heard[id] = if id == except then nil else 9999
		end
	end

	t.describe("Townsfolk on screen", function()
		t.it("nobody and no home ever stands in front of a station", function()
			local spans = {}
			for _, station in PlazaData.STATIONS do
				table.insert(spans, { station.x - HALF[station.id], station.x + HALF[station.id] })
			end
			for _, podium in PlazaData.PODIUMS do
				table.insert(spans, { podium.x - 118, podium.x + 118 })
			end
			local function free(what: string, from: number, to: number)
				for _, span in spans do
					assert(to <= span[1] or from >= span[2], `{what} covers what is at {span[1]} to {span[2]}`)
				end
			end
			for i, home in PlazaData.HOMES do
				t.expect(home.person).toBe(Townsfolk.order[i + 1]) -- Crease has the perch
				free(home.person .. "'s home", home.x - 64, home.x + 64)
				free(home.person, home.from - 30, home.to + 30)
			end
			for _, x in PlazaData.PEDESTALS do
				free("a pedestal", x - 60, x + 60)
			end
		end)

		t.it("they move in with their chapter, and are drawn only near the camera", function()
			local page = Page.new({ state = "at-1-10" })
			page:step(0.5)
			t.expect(there(page, "crease")).toBe(true)
			t.expect(there(page, "doc")).toBe(true)
			t.expect(there(page, "pip")).toBe(false)
			stand(page, 400)
			t.expect(there(page, "doc")).toBe(false)
			clean(page)
			local new = Page.new({ state = "new" })
			new:step(0.5)
			t.expect(there(new, "crease")).toBe(false)
			clean(new)
		end)

		t.it("are gone when the server switches the town off", function()
			local page = Page.new({
				state = "at-10-10",
				edit = function(state)
					state.flags.TOWN = false
				end,
			})
			page:step(0.5)
			t.expect(there(page, "crease")).toBe(false)
			page:open("Quests")
			t.expect(page:has("TOWN")).toBe(false)
			clean(page)
		end)

		t.it("nobody talks before they are tapped; then they tell it once and ask for help", function()
			local page = Page.new({ state = "at-1-10", device = "phone" })
			stand(page, 2600)
			page:step(5)
			t.expect(page:has("Scene.Tap")).toBe(false)
			page:click("Over_doc.Sign")
			page:step(0.6)
			t.expect(page:has("Doc Brine")).toBe(true)
			t.expect(asked(page, "Town.hear")[1].mark).toBe(Townsfolk.byId.doc.talks[1].mark)
			page:click("Skip")
			page:step(0.6)
			t.expect(page:has("ERRAND")).toBe(true)
			page:click("Take")
			page:step(0.6)
			t.expect(asked(page, "Town.take")[1].errand).toBe("errand_doc_1")
			local Store = page:module("App/Store")
			t.expect(Store.profile.hub.errands.errand_doc_1 ~= nil).toBe(true)
			-- They wave for nothing now.
			t.expect(page.world.gui:FindFirstChild("Over_doc", true):FindFirstChild("Sign")).toBe(nil)
			clean(page)
		end)

		t.it("can be tapped by name when we stand in front of them", function()
			local page = Page.new({
				state = "at-1-10",
				edit = function(state)
					heardAll(state)
				end,
			})
			local doc = PlazaData.HOMES[1]
			stand(page, doc.from)
			page:click("Over_doc.TapName")
			page:step(0.6)
			t.expect(page:has("Scene.Tap")).toBe(true)
			clean(page)
		end)

		t.it("walks up to somebody who is tapped from further away", function()
			local page = Page.new({ state = "at-1-10" })
			stand(page, 2300)
			page:click("Folk_doc.TapFolk")
			t.expect(page:has("Scene.Tap")).toBe(false)
			page:step(3)
			t.expect(page:has("Scene.Tap")).toBe(true)
			clean(page)
		end)

		t.it("a finished errand pays when they are tapped", function()
			local page = Page.new({
				state = "at-1-10",
				edit = function(state)
					heardAll(state)
					state.profile.hub.errands.errand_doc_1 = { from = 0, done = 99 }
				end,
			})
			stand(page, 2600)
			local Store = page:module("App/Store")
			local gold = Store.profile.wallet.GOLD
			page:click("Over_doc.Sign")
			page:step(0.6)
			t.expect(Store.profile.wallet.GOLD).toBe(gold + Townsfolk.errands.errand_doc_1.reward.resources.GOLD)
			page:click("Skip")
			page:step(0.8)
			t.expect(page:has("THANK YOU!")).toBe(true)
			clean(page)
		end)

		t.it("the TOWN tab lists everybody, rewards first, and shows who is away", function()
			local page = Page.new({
				state = "at-9-10",
				device = "phone",
				edit = function(state)
					heardAll(state, "pip")
					state.profile.hub.errands.errand_lou_1 = { from = 0, done = 0 }
					state.profile.hub.errands.errand_doc_1 = { from = 0, done = 99 }
				end,
			})
			page:open("Quests", { tab = "town" })
			page:step(0.5)
			local names = {}
			for _, neighbor in page:module("Screens/Quests/TownTab").list() do
				table.insert(names, neighbor.person.id)
			end
			t.expect(names[1]).toBe("doc")
			t.expect(names[2]).toBe("lou")
			t.expect(names[#names]).toBe("crease") -- away until the last page is won
			t.expect(page:has("doc.Act")).toBe(true)
			clean(page)
		end)

		t.it("every errand has a way to its place, or needs none", function()
			local page = Page.new({ state = "everything", stubs = true })
			local Errand = page:module("Screens/Quests/Errand")
			for id, errand in Townsfolk.errands do
				assert(Errand.canGo(errand), `{id} leads nowhere`)
			end
		end)
	end)

	t.describe("Pedestals", function()
		t.it("show featured skins and open the shop on them", function()
			local page = Page.new({ state = "at-6-10" })
			stand(page, 600)
			local Pedestal = page:module("Screens/Home/Pedestal")
			local featured = Pedestal.featured()
			t.expect(#featured).toBe(#PlazaData.PEDESTALS)
			page:click(`Pedestal_{featured[1].cosmeticId}.TapPedestal`)
			page:step(0.6)
			t.expect(page:module("App/Router").current()).toBe("Shop")
			clean(page)
		end)

		t.it("are flowers without a featured shelf", function()
			local page = Page.new({
				state = "at-6-10",
				edit = function(state)
					state.flags.ROTATING_SHOP = false
				end,
			})
			stand(page, 600)
			t.expect(#page:module("Screens/Home/Pedestal").featured()).toBe(0)
			clean(page)
		end)
	end)
end
