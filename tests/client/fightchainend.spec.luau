--!strict
-- What a chain came to, shown as it ends.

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

	local function hit(attacker: string, target: string, damage: number): any
		return { type = "HIT_LANDED", attacker = attacker, target = target, damage = damage, hp = 100, hitIndex = 1 }
	end

	t.describe("The end of a chain", function()
		t.it("adds up what the chain did, from the move that began it", function()
			local page = fight()
			local damageOf = page:module("Battle/ChainEnd").damageOf
			local log: { any } = {
				hit("A2", "B1", 999), -- the turn before
				{ type = "ACTION_CAST", caster = "A1" },
				hit("A1", "B1", 30),
				{ type = "GUARD_REDIRECT", guardian = "B2", ally = "B1", damage = 10 },
				hit("B3", "A1", 500), -- a counter is not theirs
				{ type = "CHASE_TRIGGERED", chaser = "A2" },
				hit("A2", "B1", 25),
				{ type = "CHAIN_END", target = "B1", chases = 1, comboCount = 5 },
			}
			t.expect(damageOf(log, #log)).toBe(65)
			table.insert(log, 7, { type = "TEAM_FINISH" }) -- which shows its own total
			t.expect(damageOf(log, #log)).toBe(nil)
		end)

		t.it("stands where the counter was, and goes by itself", function()
			local page, rig, heard = fight()
			local player, hud = rig.player, rig.hud
			hud:setCombo(12)
			player.chainDamage = 340
			local waited = false
			page:run(function()
				player:handle({ type = "CHAIN_END", target = "B1", chases = 2, comboCount = 12 })
				waited = true
			end)
			page:step(0.45)
			t.expect(waited).toBe(true) -- no longer than before
			t.expect(hud.combo.Visible).toBe(false)
			t.expect(hud.banner.Visible).toBe(false)
			local shown = hud.chainEnd
			t.expect(shown.root.Visible).toBe(true)
			t.expect(shown.number.Text).toBe("12")
			t.expect(shown.damage.Text).toBe("340 DAMAGE")
			t.expect(heard[1].name).toBe("heavy")
			local below = hud:floor(426, 10) -- for health bars, too
			page:step(1)
			t.expect(shown.root.Visible).toBe(false)
			t.expect(below > hud:floor(426, 10)).toBe(true)
		end)

		t.it("is modest for the enemy and gives way to the next counter", function()
			local page, rig, heard = fight()
			local shown = rig.hud.chainEnd
			rig.player.chainDamage = 340
			page:run(function()
				rig.player:handle({ type = "CHAIN_END", target = "A1", chases = 2, comboCount = 7 })
			end)
			t.expect(shown.root.Visible).toBe(true)
			t.expect(shown.damage.Visible).toBe(false)
			t.expect(#heard).toBe(0)
			rig.hud:setCombo(2)
			t.expect(shown.root.Visible).toBe(false)
			t.expect(rig.hud.combo.Visible).toBe(true)
		end)
	end)
end
