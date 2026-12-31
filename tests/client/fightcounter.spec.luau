--!strict
-- The combo counter shows what stars and Best Combo count.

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

	t.describe("The combo counter", function()
		t.it("agrees with the log when a target falls before the last hit", function()
			local page, rig = fight()
			local player, hud = rig.player, rig.hud
			player.actors.B1.maxHp = 100
			local done = false
			page:run(function()
				player:play({
					{
						type = "CHASE_TRIGGERED",
						chaser = "A1",
						target = "B1",
						trigger = "HIGH_FLOAT",
						moveId = "orange_fox_ninja_chase",
						chaseIndex = 1,
						comboCount = 9,
					},
					{ type = "HIT_LANDED", attacker = "A1", target = "B1", damage = 5, hp = 0, hitIndex = 1 },
					{ type = "UNIT_DEFEATED", unit = "B1" },
				})
				done = true
			end)
			for _ = 1, 200 do
				if done then
					break
				end
				page:step(1 / 30)
			end
			t.expect(done).toBe(true)
			t.expect(hud.comboNumber.Text).toBe("9")
			player:catchUp(4) -- never back down
			t.expect(hud.comboNumber.Text).toBe("9")
		end)
	end)
end
