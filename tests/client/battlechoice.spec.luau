--!strict
-- What the fight screen says under each enemy before the player picks a move.

local BattleHost = require("../lib/BattleHost")
local BattleSim = require("../../src/shared/BattleSim")
local Snapshot = require("../../src/shared/Content/Snapshot")

return function(t)
	t.describe("Choosing a move", function()
		t.it("says TEAM COMBO and NO LAUNCH under the enemies where that is so", function()
			local page = BattleHost.page({
				state = "everything",
				device = "phone",
				edit = function(state: any)
					state.profile.settings.autoBattle = false
				end,
			})
			assert(page:open("Battle", { stageId = "s1-05" }))
			page:step(1)
			local rig = page:module("Screens/Battle/Rig").mount(page:find("Battle"))
			local controls = rig.controls
			controls:cancel()
			rig.clock:reset()

			-- Tidebreaker first: his moves bring everybody in. Nobody can launch Limitless Frost.
			local ids = { "tidebreaker", "orange_fox_ninja", "crimson_crow", "lightning_avenger" }
			local foes = Snapshot.team({ "iron_monk", "limitless_frost", "venom_shade" })
			for _, foe in foes do
				foe.stats.hp *= 20
			end
			local state = BattleSim.new(Snapshot.team(ids), foes, 1, { manual = { A = true } } :: any) :: any
			state.units.A1.bar = 1
			local events, awaiting = BattleSim.step(state)
			while not awaiting do
				page:run(function()
					rig.player:play(events)
				end)
				events, awaiting = BattleSim.step(state)
			end
			t.expect(awaiting.unitId).toBe("A1")
			local answer: any = nil
			page:run(function()
				rig.player:play(events)
				answer = controls:request(state, awaiting)
			end)
			page:step(4)

			local combos = 0
			for _, slot in { "ATTACK", "SKILL" } do
				page:click(`Dock.{slot}`)
				page:step(0.1)
				for _, id in { "B1", "B2", "B3" } do
					local told = BattleSim.forecast(state, "A1", slot :: any, id)
					local chain = controls.boxes[id].chain
					t.expect(chain:FindFirstChild("TeamCombo") ~= nil).toBe(told.team)
					t.expect(chain:FindFirstChild("NoLaunch") ~= nil).toBe(id == "B2")
					combos += if told.team then 1 else 0
				end
			end
			t.expect(combos).toBe(4)

			-- Picked: the words are gone.
			page:click("Targets.B1")
			page:step(0.1)
			t.expect(answer).toEqual({ slot = "SKILL", targetId = "B1" })
			t.expect(controls.boxes.B1.chain:FindFirstChild("TeamCombo")).toBe(nil)
			t.expect(page.world.errors).toEqual({})
		end)
	end)
end
