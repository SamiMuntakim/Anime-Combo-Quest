--!strict
-- What builds up on the screen during a long chain.

local BattleHost = require("../lib/BattleHost")
local BattleSim = require("../../src/shared/BattleSim")
local Snapshot = require("../../src/shared/Content/Snapshot")

return function(t: any)
	-- The battle screen with these heroes against the same four, nobody moving yet.
	local function fight(): (any, any)
		local page = BattleHost.page({ state = "midgame" })
		assert(page:open("Battle", { stageId = "s1-05" }), "the battle didn't open")
		page:step(1)
		local rig: any = page:module("Screens/Battle/Rig").mount(page:find("Battle"))
		rig.controls:cancel()
		rig.clock:reset()
		local ids = { "orange_fox_ninja", "crimson_crow", "tidebreaker", "lightning_avenger" }
		local events = BattleSim.step(BattleSim.new(Snapshot.team(ids), Snapshot.team(ids), 1))
		rig.player:handle(events[1])
		return page, rig
	end

	t.describe("A long chain", function()
		local function lines(rig: any): number
			local edges = rig.stage.canvas:FindFirstChild("Rush"):FindFirstChild("Edges")
			local count = 0
			for _, line in if edges.Visible then edges:GetChildren() else {} do
				count += if line.Visible then 1 else 0
			end
			return count
		end

		t.it("builds up at the edges of the screen and is gone with the counter", function()
			local page, rig = fight()
			local hud = rig.hud
			hud.acting = "A1"
			local pieces = #rig.stage.canvas:GetDescendants()
			for _, case in { { 9, 0 }, { 10, 8 }, { 16, 12 }, { 20, 16 } } do
				hud:setCombo(case[1])
				page:step(0.1)
				t.expect(lines(rig)).toBe(case[2])
			end
			t.expect(#rig.stage.canvas:GetDescendants()).toBe(pieces) -- nothing is made on the way
			hud:hideCombo()
			page:step(0.1)
			t.expect(lines(rig)).toBe(0)
		end)

		t.it("leaves the enemy's chains and reduced motion alone", function()
			local page, rig = fight()
			rig.hud.acting = "B1"
			rig.hud:setCombo(20)
			page:step(0.1)
			t.expect(lines(rig)).toBe(0)
			rig.hud.acting = "A1"
			rig.stage.calm = true
			page:step(0.1)
			t.expect(lines(rig)).toBe(0)
			t.expect(rig.stage.shakeAmount).toBe(0)
		end)
	end)
end
