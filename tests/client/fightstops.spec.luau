--!strict
-- Stuns, blocks and broken shields can be heard.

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

	t.describe("What stops somebody", function()
		t.it("is heard, once a move", function()
			local page, rig, heard = fight()
			local function play(events: { any }): { any }
				table.clear(heard)
				page:step(0.5)
				page:run(function()
					for _, e in events do
						rig.player:handle(e)
					end
				end)
				page:step(0.5)
				return table.clone(heard)
			end
			local function status(name: string): any
				return {
					type = "STATUS_APPLIED",
					target = "B1",
					source = "A1",
					status = name,
					duration = 1,
					stacks = 1,
					value = 0,
				}
			end
			t.expect(play({ status("STUN") })).toEqual({ { name = "mark", pitch = 0.8 } })
			t.expect(play({ status("BURN") })).toEqual({})
			t.expect(play({ { type = "STUN_SKIPPED_TURN", unit = "B1" } })).toEqual({ { name = "mark", pitch = 0.8 } })
			t.expect(play({ { type = "SHIELD_BROKEN", target = "B1", status = "SHIELD" } }))
				.toEqual({ { name = "shatter" } })
			t.expect(play({
				{ type = "STATUS_BLOCKED", target = "B1", status = "STUN" },
				{ type = "COMBO_STATE_BLOCKED", target = "B1", state = "HIGH_FLOAT" },
				{ type = "STATUS_BLOCKED", target = "B2", status = "STUN" },
			})).toEqual({ { name = "shield", pitch = 1.6 } })
		end)
	end)
end
