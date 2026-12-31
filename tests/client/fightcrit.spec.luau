--!strict
-- What a critical hit looks like.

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

	t.describe("A critical hit", function()
		t.it("cuts once through each target, also with a move that has its own art", function()
			local _, rig = fight()
			local player = rig.player
			local cuts = 0
			player.fx = setmetatable({
				slash = function()
					cuts += 1
				end,
			}, { __index = player.fx })
			local beat = player:buildBeat(
				{ type = "ACTION_CAST", caster = "A1", primary = "B1", moveId = "orange_fox_ninja_attack" },
				{
					{ type = "HIT_LANDED", attacker = "A1", target = "B1", damage = 5, hp = 90, hitIndex = 1 },
				}
			)
			t.expect(beat.clip ~= nil).toBe(true)
			local function hit(target: string, isCrit: boolean)
				player:applyHit(beat, { type = "HIT_LANDED", target = target, damage = 5, hp = 90, isCrit = isCrit })
			end
			hit("B1", false)
			t.expect(cuts).toBe(0)
			hit("B1", true)
			hit("B1", true)
			t.expect(cuts).toBe(1)
			hit("B2", true)
			t.expect(cuts).toBe(2)
			-- A normal hit's number grows by about a third as it pops, this one more.
			t.expect(player:tally(player.actors.B2) ~= nil).toBe(true)
			local most = 0
			for _, label in player.fx:numberLayer():GetChildren() do
				local scale = label:FindFirstChildOfClass("UIScale")
				most = math.max(most, if scale then scale.Scale else 0)
			end
			t.expect(most > 1.5).toBe(true)
		end)
	end)
end
