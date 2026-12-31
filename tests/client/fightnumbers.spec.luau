--!strict
-- Damage numbers of a fight: in front of the health bars, clear of the HP in them.

local roblox = require("@lune/roblox")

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

	t.describe("Damage numbers", function()
		t.it("lie in front of the health bars and beside the HP", function()
			local _, rig = fight()
			local player, stage = rig.player, rig.stage
			local numbers = rig.fx:numberLayer()
			t.expect(numbers.Parent).toBe(stage.numbers)
			t.expect(stage.numbers.ZIndex > stage.overlays.ZIndex).toBe(true)
			t.expect(stage.numbers.ZIndex < stage.callouts.ZIndex).toBe(true)

			local target = player.actors.B1
			player:applyHit(nil, { type = "HIT_LANDED", target = "B1", hp = target.hp - 50, damage = 50 })
			local label = numbers:FindFirstChildOfClass("TextLabel")
			t.expect(label.Text).toBe("50")
			-- To the right here: the hit counter is on the left.
			t.expect(label.Position.X.Offset > target.pos.X + 30).toBe(true)
			local far = player.actors.B4
			local foot = far.pos - roblox.Vector2.new(0, 85)
			t.expect(player:numberSpot(far, foot).X < foot.X).toBe(true)
			-- Far under the bar it stays in the middle.
			local at = target.pos + target.pos
			t.expect(player:numberSpot(target, at)).toBe(at)
		end)

		t.it("go with the battle and with the words over it", function()
			local _, rig = fight()
			rig.fx:numberLayer()
			rig.player:showWords(false)
			t.expect(rig.fx:numberLayer().Visible).toBe(false)
			rig.stage:clearWorld()
			t.expect(#rig.stage.numbers:GetChildren()).toBe(0)
			t.expect(rig.fx:numberLayer().Visible).toBe(true)
		end)
	end)
end
