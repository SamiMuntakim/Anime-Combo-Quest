--!strict
-- What a knockout looks and sounds like in a fight.

local BattleHost = require("../lib/BattleHost")
local BattleSim = require("../../src/shared/BattleSim")
local Snapshot = require("../../src/shared/Content/Snapshot")

return function(t: any)
	-- The battle screen with these heroes against the same four, nobody moving yet. `heard` is every
	-- sound from then on.
	local function fight(): (any, any, { { name: string, pitch: number? } })
		local page = BattleHost.page({ state = "midgame" })
		assert(page:open("Battle", { stageId = "s1-05" }), "the battle didn't open")
		page:step(1)
		local rig: any = page:module("Screens/Battle/Rig").mount(page:find("Battle"))
		rig.controls:cancel()
		rig.clock:reset()
		local ids = { "orange_fox_ninja", "crimson_crow", "tidebreaker", "lightning_avenger" }
		local events = BattleSim.step(BattleSim.new(Snapshot.team(ids), Snapshot.team(ids), 1))
		rig.player:handle(events[1])
		local heard = {}
		rig.player.sfx = setmetatable({
			play = function(_, name: string, pitch: number?)
				table.insert(heard, { name = name, pitch = pitch })
			end,
		}, { __index = rig.player.sfx })
		return page, rig, heard
	end

	t.describe("Knockouts", function()
		t.it("have a word and one sound, also when two fall at once", function()
			local page, rig, heard = fight()
			local player = rig.player
			page:run(function()
				player:handle({ type = "UNIT_DEFEATED", unit = "B1" })
				player:handle({ type = "UNIT_DEFEATED", unit = "B2" })
			end)
			page:step(0.1)
			local word = rig.fx:numberLayer():FindFirstChild("KO")
			t.expect(word.Text).toBe("KO!")
			page:step(0.2)
			t.expect(player.actors.B2.alive).toBe(false)
			t.expect(heard).toEqual({ { name = "ko", pitch = 1.25 } })
			page:step(2)
			t.expect(rig.fx:numberLayer():FindFirstChild("KO")).toBe(nil)
			page:run(function()
				player:handle({ type = "UNIT_DEFEATED", unit = "A1" })
			end)
			t.expect(heard[2]).toEqual({ name = "ko", pitch = 0.85 })
		end)

		t.it("leave the sound to the blow that ends the battle", function()
			local page, rig, heard = fight()
			local player = rig.player
			player:finalBlow(player.actors.B1)
			page:run(function()
				player:handle({ type = "UNIT_DEFEATED", unit = "B1" })
			end)
			t.expect(#heard).toBe(1)
			t.expect(rig.fx:numberLayer():FindFirstChild("KO") ~= nil).toBe(true)
		end)
	end)
end
