--!strict
-- Who comes next, on the turn track of a fight.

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

	t.describe("The turn track", function()
		t.it("shows faces side by side and marks who acts next", function()
			local page, rig = fight()
			local hud = rig.hud
			local function marked(): { string }
				local out = {}
				local gold = page:module("Battle/Theme").GOLD
				for id, token in hud.tokens do
					if token.edge.BackgroundColor3 == gold then
						table.insert(out, id)
					end
				end
				return out
			end
			local bars = { A1 = 1, A2 = 0.98, A3 = 0.97, A4 = 0.96, B1 = 0.99, B2 = 0.5, B3 = 0.5, B4 = 0 }
			hud:startTurn("A1", bars, { "A1", "ROUND", "B1", "A2" })
			page:step(0.5)
			t.expect(marked()).toEqual({ "B1" })
			for id, token in hud.tokens do
				for other, behind in hud.tokens do
					if
						id ~= other
						and token.shown
						and behind.shown
						and string.sub(id, 1, 1) == string.sub(other, 1, 1)
					then
						assert(math.abs(token.x - behind.x) >= token.root.Size.X.Offset, `{id} covers {other}`)
					end
				end
				assert(token.x >= 100 or not token.shown, `{id} left the track`)
			end
			hud:moveTurn("A2", 1, { "A1", "A2", "B1" }) -- a boost
			t.expect(marked()).toEqual({ "A2" })
			hud:markDead("A2")
			t.expect(marked()).toEqual({ "B1" })
			hud:startTurn("B1", bars, { "B1", "B1", "A3" }) -- twice in a row: it stands at the end already
			t.expect(marked()).toEqual({ "B1" })
			page:step(0.5)
			t.expect(hud.tokens.B1.root.Visible).toBe(false)
		end)
	end)
end
