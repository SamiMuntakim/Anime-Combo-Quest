--!strict
-- The Pets screen, pets in battle, and rewards that hold one.

local BattleSim = require("../../src/shared/BattleSim")
local Data = require("../../src/shared/Data/Pets")
local Economy = require("../../src/shared/Data/Economy")
local Page = require("../../tools/ui/preview/Page")
local Snapshot = require("../../src/shared/Content/Snapshot")

return function(t)
	local function open(options: any, params: any?): Page.Page
		local page = Page.new(options)
		assert(page:open("Pets", params), "Pets didn't open")
		return page
	end
	local function pets(page: Page.Page): any
		return page.server.state.profile.pets
	end
	local function spares(page: Page.Page, petId: string): { string }
		local out = {}
		for uid, pet in pets(page).owned do
			if pet.petId == petId and uid ~= pets(page).active then
				table.insert(out, uid)
			end
		end
		table.sort(out)
		return out
	end
	local function clean(page: Page.Page)
		t.expect(table.concat(page:problems(), "\n")).toBe("")
	end

	t.describe("Pets", function()
		t.it("picks who helps, and the helper can rest", function()
			local page = open({ state = "rich" })
			page:click("Pet_lantern_moth")
			page:click("Detail.Help")
			page:step(0.5)
			t.expect(pets(page).owned[pets(page).active].petId).toBe("lantern_moth")
			t.expect(page:has("HELPING!")).toBe(true)
			page:click("Rest")
			page:step(0.5)
			t.expect(pets(page).active).toBe("")
			clean(page)
		end)

		t.it("says what every pet does, on a phone too", function()
			for _, device in { "desktop", "phone" } do
				local page = open({
					state = "rich",
					device = device,
					edit = function(state: any)
						for _, petId in Data.order do
							state.profile.pets.owned[`all_{petId}`] =
								{ petId = petId, level = 10, hearts = 0, favorite = false, at = 0 }
						end
					end,
				})
				for _, petId in Data.order do
					page:open("Pets", { uid = `all_{petId}` })
					page:step(0.4)
					local start = Data.byId[petId].start
					local moment = if start.round then `AS ROUND {start.round} STARTS` else "AS THE BATTLE STARTS"
					t.expect(page:has(`{string.upper(start.name)}, {moment}`)).toBe(true)
					clean(page)
				end
			end
		end)

		t.it("a raid boss's pet says which boss, and which raid", function()
			local page = open({ state = "rich" }, { petId = "sock_bat" })
			t.expect(page:has("Extreme Raid: first win of the week against Lord Redmoon")).toBe(true)
			clean(page)
		end)

		t.it("shows the result of a fuse first, then gives exactly that", function()
			local page = open({ state = "rich" })
			local uid = pets(page).active
			page:click("Grow")
			page:click("Spare_" .. spares(page, "dewdrop")[1])
			page:click("Spare_" .. spares(page, "lantern_moth")[1])
			local level = tonumber(string.match(page:find("Result.Level").Text, "(%d+)$"))
			clean(page)
			page:click("Fuse")
			page:step(0.5)
			t.expect(pets(page).owned[uid].level).toBe(level)
			t.expect(#spares(page, "dewdrop")).toBe(1)
			clean(page)
		end)

		t.it("says goodbye only after asking", function()
			local page = open({ state = "rich" })
			page:click("Pet_button_mouse")
			page:click("Release")
			page:step(0.4)
			t.expect(#spares(page, "button_mouse")).toBe(1)
			page:click("RELEASE")
			page:step(0.5)
			t.expect(#spares(page, "button_mouse")).toBe(0)
			clean(page)
		end)

		t.it("a missing pet says where to find it and leads there", function()
			local page = open({ state = "rich" }, { petId = "star_whale" })
			t.expect(page:has("Find 9 different pets")).toBe(true)
			page:click("Way1.Go")
			page:step(0.8)
			t.expect(page:module("App/Router").current()).toBe("Quests")
			t.expect(page:has("CLOSEST LOOK")).toBe(true) -- only on the achievements tab
		end)

		t.it("hatches in the Den, and the red dot goes with the tracks", function()
			local page = open({
				state = "rich",
				edit = function(state: any)
					local life = state.profile.counters.life.values
					state.profile.pets.den.since = life.BATTLES_WON - Economy.PET_TRACKS.EPIC
				end,
			}, { tab = "den" })
			local ready = page:module("App/Ready")
			t.expect(ready.check("Pets")).toBe(true)
			local count = 0
			for _ in pets(page).owned do
				count += 1
			end
			page:click("Hatch")
			page:step(2.5)
			local after = 0
			for _ in pets(page).owned do
				after += 1
			end
			t.expect(after).toBe(count + 1)
			t.expect(page:has("Words.PetName")).toBe(true)
			clean(page)
			page:click("Words.Close")
			page:step(0.4)
			t.expect(page:has("HATCHED!")).toBe(true)
			t.expect(ready.check("Pets")).toBe(false)
		end)

		t.it("nothing of it shows while the flag is off", function()
			local page = Page.new({
				state = "rich",
				edit = function(state: any)
					state.flags.PETS = false
				end,
			})
			t.expect(page:open("Pets")).toBe(false)
			t.expect(page:module("App/Ready").check("Pets")).toBe(false)
			local entries = page:module("UI").rewardEntries({ pets = { "dewdrop" }, resources = { GOLD = 5 } })
			t.expect(#entries).toBe(1)
		end)

		t.it("a failed request leaves everything as it was", function()
			local page = open({ state = "rich" })
			page.server.failWith = "TRY_AGAIN"
			page:click("Pet_lantern_moth")
			page:click("Detail.Help")
			page:step(0.5)
			t.expect(page:has("That didn't go through. Please try again.")).toBe(true)
			t.expect(page:find("Detail.Help") ~= nil).toBe(true)
		end)
	end)

	t.describe("Pets in battle", function()
		-- Plays the start of a battle with every pet on both sides, in turn.
		t.it("act on both sides, and the HP shown is the sim's", function()
			local page = Page.new({ state = "rich" })
			page:open("Settings")
			local Rig = page:module("Screens/Battle/Rig")
			local rig: any
			page:run(function()
				rig = Rig.mount(page:find("Settings").Parent)
			end)
			local team = Snapshot.team({ "tidebreaker", "orange_fox_ninja", "crimson_crow", "jade_empress" })
			for i, petId in Data.order do
				page:run(function()
					Rig.reset(rig, nil, nil, false)
				end)
				rig.player.skip = i % 2 == 0
				local other = Data.order[#Data.order + 1 - i]
				local state = BattleSim.new(team, team, i, {
					manual = { A = true },
					pets = { A = Data.snapshot(petId, 10), B = Data.snapshot(other, 5) },
				})
				local events = table.clone(state.events)
				page.world.spawn(function()
					rig.player:play(events)
				end)
				page:step(4)
				t.expect(rig.player.pets.A.info.id).toBe(petId)
				t.expect(rig.player.pets.B.info.id).toBe(other)
				for id, unit in state.units do
					t.expect(rig.player.actors[id].hp).toBe(unit.hp)
				end
			end
			page:run(function()
				Rig.release(rig)
			end)
			t.expect(next(rig.player.pets)).toBe(nil)
			t.expect(#page.world.errors).toBe(0)
		end)
	end)
end
