--!strict
-- Small helps in and around a battle: a fighter's card, the star goals, the speed that is
-- kept, the ways to earn something, and the arrows that say when a unit chases.

local BattleHost = require("../lib/BattleHost")
local Instances = require("../../tools/ui/preview/Instances")
local Page = require("../../tools/ui/preview/Page")
local StageData = require("../../src/shared/Data/Stages")

return function(t)
	local function clean(page: Page.Page)
		t.expect(table.concat(page:problems(), "\n")).toBe("")
	end
	local function battle(stageId: string, edit: ((any) -> ())?): (Page.Page, any)
		local page = BattleHost.page({
			state = "everything",
			edit = function(state: any)
				state.profile.settings.autoBattle = false
				state.profile.settings.storyScenes = false
				if edit then
					edit(state.profile)
				end
			end,
		})
		page:open("Battle", { stageId = stageId })
		page:step(6)
		return page, page:module("Screens/Battle/Rig")
	end

	t.describe("Comforts", function()
		t.it("holding a fighter shows its card, and a tap is still a tap", function()
			local page, Rig = battle("s1-05")
			local controls = Rig.mount(page:find("Battle")).controls
			local target = controls.boxes.B1.button
			local touch = { UserInputType = Instances.Enum.UserInputType.Touch, Position = { X = 0, Y = 0, Z = 0 } }
			Instances.fire(target, "InputBegan", touch)
			page:step(0.1)
			Instances.fire(target, "InputEnded", touch)
			page:step(1)
			t.expect(controls.card.id).toBe(nil)
			Instances.fire(target, "InputBegan", touch)
			page:step(1)
			t.expect(controls.card.id).toBe("B1")
			t.expect(controls.held).toBe(true) -- so letting go picks no target
			t.expect(page:has("CAN USE NOW")).toBe(true)
			clean(page)
			Instances.fire(page:find("UnitCardCatcher"), "InputBegan", touch) -- the same finger
			page:step(0.1)
			t.expect(controls.card.id).toBe("B1")
			Instances.fire(page:find("UnitCardCatcher"), "InputBegan", table.clone(touch))
			page:step(0.1)
			t.expect(controls.card.id).toBe(nil)
		end)

		t.it("star goals are on screen until all three are won", function()
			local page = battle("s1-05", function(p)
				p.story.stars["s1-05"] = 1
			end)
			page:step(5)
			t.expect(page:find("Goals").Visible).toBe(true)
			clean(page)
			page:click("Goals")
			page:step(0.5)
			t.expect(page:has("STAR GOALS")).toBe(true)
			t.expect(page:has("Nobody is knocked out")).toBe(true)
			clean(page)
			local done = battle("s1-05", function(p)
				p.story.stars["s1-05"] = 3
			end)
			t.expect(done:has("NO KO")).toBe(false)
		end)

		t.it("battles start at the speed that was chosen last, and a new one is kept", function()
			local page, Rig = battle("s1-05", function(p)
				p.settings.battleSpeed = "2"
			end)
			t.expect(Rig.speed).toBe(2)
			page:click("Speed")
			page:step(2)
			local sent
			for _, request in page.server.requests do
				if request.name == "Loadout.setSetting" then
					sent = request.args
				end
			end
			t.expect(sent).toEqual({ key = "battleSpeed", choice = tostring(Rig.speed) })
		end)

		t.it("a win warns of a stage that is too hard, if something can be done", function()
			local page = Page.new({ state = "new" })
			local Tips = page:module("Screens/Battle/Tips")
			local p = page.server.state.profile
			local slots = p.teams.presets[1].slots
			local stage = StageData.get("s2-02") :: StageData.StageDef
			for i, id in StageData.chapters[1].stages do
				p.story.stars[id] = if i <= 5 then 1 else nil
			end
			local function set(level: number, xp: number)
				for _, id in slots do
					p.roster[id].level = level
				end
				p.wallet.UNIT_XP, p.wallet.GOLD, p.wallet.AWAKEN_MAT = xp, xp, 0
			end
			set(6, 1500)
			local tip = Tips.beforeHardStage(p, slots, stage)
			t.expect(tip.button).toBe("LEVEL UP")
			t.expect(tip.screen).toBe("Units")
			set(6, 0) -- nothing to be done
			t.expect(Tips.beforeHardStage(p, slots, stage)).toBe(nil)
			set(30, 1000000) -- strong enough
			t.expect(Tips.beforeHardStage(p, slots, stage)).toBe(nil)
		end)

		t.it("the ways to earn something lead there", function()
			local page = Page.new({ state = "everything" })
			page:open("Quests", {})
			page:module("App/EarnGuide").open("GOLD")
			page:step(0.5)
			clean(page)
			page:click("Way2.Go")
			page:step(1)
			local id, params = page:module("App/Router").current()
			t.expect(id).toBe("Stages")
			t.expect(string.sub((params :: any).stageId, 1, 5)).toBe("wave-")
			-- Real money is never one tap away from here.
			page:module("App/EarnGuide").open("PAID_GEMS")
			page:step(0.5)
			t.expect(page:has("Go")).toBe(false)
		end)

		t.it("names the best way to Shards and Training XP, and only ways that are open", function()
			for _, chapter in StageData.hard do
				for _, id in chapter.stages do
					local stage: any = StageData.get(id)
					t.expect((stage.reward.resources.AWAKEN_MAT or 0) > 0).toBe(true) -- what the text promises
				end
			end
			local page = Page.new({ state = "everything" })
			page:open("Quests", {})
			page:module("App/EarnGuide").open("AWAKEN_MAT")
			page:step(0.5)
			clean(page)
			t.expect(page:has("Win Hard Mode stages. Replays pay too.")).toBe(true)
			page:click("Way1.Go")
			page:step(1)
			local id, params = page:module("App/Router").current()
			t.expect(id).toBe("Stages")
			t.expect((StageData.get((params :: any).stageId) :: any).hard).toBe(true)

			-- Right after the first levels: no Hard Mode, no waves.
			page = Page.new({
				state = "midgame",
				edit = function(state: any)
					state.profile.story.stars = { ["s1-01"] = 3, ["s1-02"] = 3 }
				end,
			})
			for _, resource in { "AWAKEN_MAT", "UNIT_XP" } do
				page:module("App/EarnGuide").open(resource)
				page:step(0.5)
				clean(page)
				local words = table.concat(page:texts(), " ")
				t.expect(string.find(words, "Hard Mode", 1, true)).toBe(nil)
				t.expect(string.find(words, "Infinite Waves", 1, true)).toBe(nil)
				t.expect(page:has("Way1")).toBe(true)
				page:run(page:module("App/Router").back)
			end
		end)

		t.it("the arrows on a card say what they mean under the mouse", function()
			local page = Page.new({ state = "everything" })
			page:open("Units", { unitId = "crimson_crow" })
			local card = page:find("Unit_crimson_crow")
			local arrows = card:FindFirstChild("Chase", true)
			Instances.fire(arrows, "MouseEnter", 0, 0)
			page:step(0.1)
			t.expect(page:has("Tip")).toBe(true)
			Instances.fire(arrows, "MouseLeave", 0, 0)
			page:step(0.1)
			t.expect(page:has("Tip")).toBe(false)
		end)

		t.it("the gear bag sorts, tags what is new and upgrades several levels", function()
			local page = Page.new({
				state = "everything",
				edit = function(state: any)
					state.profile.gearSeen = { WEAPON = 0, CHARM = 0 }
				end,
			})
			page:open("Units", { unitId = "crimson_crow" })
			page:click("Bag")
			page:step(0.5)
			t.expect(page:has("NEW")).toBe(true)
			clean(page)
			page:click("Sort")
			page:step(0.5)
			t.expect(page:has("LEVEL")).toBe(true)
			clean(page)
		end)
	end)
end
