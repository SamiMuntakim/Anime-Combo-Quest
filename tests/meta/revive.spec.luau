--!strict
-- Reviving in Infinite Waves, and what ends a run.

local Economy = require("../../src/shared/Data/Economy")
local Fixtures = require("../lib/MetaFixtures")
local Meta = require("../../src/shared/Meta")
local Revive = require("../../src/shared/Meta/Domains/Revive")

return function(t)
	local function setup(credits: number?)
		local ctx = Fixtures.ctx()
		local p = Fixtures.profile(ctx)
		p.story.stars["s1-10"] = 3
		p.commerce.revives = credits or 0
		local function run(name: string, args: any?, fromClient: boolean?): any
			return (Meta.run(p, ctx, name, args or {}, fromClient))
		end
		local function fight(wave: number, won: boolean): any
			t.expect(run("Stages.begin", { stageId = `wave-{wave}`, seed = 1 }).ok).toBe(true)
			return run("Stages.settle", {
				stageId = `wave-{wave}`,
				won = won,
				maxCombo = 0,
				chases = 0,
				alliesLost = 0,
				rounds = 5,
			})
		end
		local function use(): any
			return run("Revive.use", {}, true)
		end
		-- A run that was lost on this wave.
		local function loseOn(wave: number)
			p.waves.run, p.waves.lost = wave - 1, 0
			fight(wave, false)
		end
		return p, { run = run, fight = fight, use = use, loseOn = loseOn }
	end

	t.describe("Revive", function()
		t.it("goes on from the wave that was lost, for one credit", function()
			local p, game = setup(1)
			game.loseOn(14)
			t.expect(p.waves.run).toBe(0)
			t.expect(Revive.view(p)).toEqual({ wave = 14, left = 3, credits = 1 })
			t.expect(game.use().data.wave).toBe(14)
			t.expect(p.commerce.revives).toBe(0)
			t.expect(game.fight(14, true).ok).toBe(true)
			t.expect(game.fight(15, true).ok).toBe(true)
			t.expect(p.waves.revives).toBe(1)
		end)

		t.it("works three times in one run, then again in the next", function()
			local p, game = setup(9)
			game.loseOn(14)
			for _ = 1, Revive.MAX do
				t.expect(game.use().ok).toBe(true)
				game.fight(14, false)
			end
			t.expect(game.use().err).toBe("REVIVE_LIMIT")
			t.expect(p.commerce.revives).toBe(6)
			game.fight(1, true) -- a new run
			t.expect(p.waves.revives).toBe(0)
			game.loseOn(3)
			t.expect(game.use().ok).toBe(true)
		end)

		t.it("starting over on wave 1 after losing it is a new run too", function()
			local p, game = setup(9)
			p.waves.revives = 2
			game.loseOn(2)
			game.fight(1, false)
			t.expect(p.waves.revives).toBe(0)
		end)

		t.it("says no when there is nothing to go on from, and keeps the credit", function()
			local p, game = setup(1)
			t.expect(game.use().err).toBe("NO_RUN_TO_REVIVE")
			game.fight(1, false)
			t.expect(game.use().err).toBe("REVIVE_NOT_NEEDED") -- wave 1 is always open
			p.waves.checkpoint = Economy.WAVE_CHECKPOINT_EVERY
			game.loseOn(Economy.WAVE_CHECKPOINT_EVERY + 1)
			t.expect(game.use().err).toBe("REVIVE_NOT_NEEDED")
			t.expect(p.commerce.revives).toBe(1)
			game.loseOn(14)
			t.expect(game.use().ok).toBe(true)
			t.expect(game.use().err).toBe("NO_RUN_TO_REVIVE") -- a second tap
			p.commerce.revives = 0
			game.loseOn(14)
			t.expect(game.use().err).toBe("NO_REVIVE")
		end)

		t.it("a receipt that comes late still gives a revive for next time", function()
			local p, game = setup()
			game.loseOn(14)
			game.fight(1, true) -- they started over meanwhile
			game.run("Store.grantPurchase", { purchaseId = "a", skuId = "PRODUCT_REVIVE", robux = 49 })
			t.expect(p.commerce.revives).toBe(1)
			t.expect(p.waves.run).toBe(1)
			game.loseOn(5)
			t.expect(game.use().ok).toBe(true)
		end)
	end)

	t.describe("A wave that is begun and not finished", function()
		local function begin(game: any, wave: number): any
			return game.run("Stages.begin", { stageId = `wave-{wave}`, seed = 1 })
		end

		t.it("can be taken up again once, then the run is lost and can be revived", function()
			local p, game = setup(1)
			p.waves.run, p.waves.checkpoint = 13, 10
			begin(game, 14)
			t.expect(begin(game, 14).ok).toBe(true)
			t.expect(begin(game, 14).err).toBe("WAVE_SPENT")
			t.expect(game.run("Stages.forfeit", {}, true).err).toBe("UNKNOWN_ACTION")
			game.run("Stages.forfeit")
			t.expect(p.waves.run).toBe(0)
			t.expect(begin(game, 14).err).toBe("STAGE_LOCKED")
			t.expect(game.use().data.wave).toBe(14)
			t.expect(begin(game, 14).ok).toBe(true)
		end)

		t.it("starts counting again with every win, and never for waves that are open anyway", function()
			local p, game = setup()
			p.waves.run, p.waves.checkpoint = 11, 10
			for wave = 12, 15 do
				begin(game, wave)
				t.expect(game.fight(wave, true).ok).toBe(true)
			end
			p.waves.run = 10
			for _ = 1, 5 do
				t.expect(begin(game, 11).ok).toBe(true)
				t.expect(begin(game, 1).ok).toBe(true)
			end
			t.expect(p.waves.tries).toBe(0)
		end)
	end)

	t.describe("Leaving a wave", function()
		t.it("ends the run, and only the server may say so", function()
			local p, game = setup(1)
			p.waves.run, p.waves.revives = 13, 1
			t.expect(game.run("Stages.leave", { stageId = "wave-14" }, true).err).toBe("UNKNOWN_ACTION")
			t.expect(game.run("Stages.leave", { stageId = "s1-01" }).ok).toBe(true)
			t.expect(p.waves.run).toBe(13)
			t.expect(game.run("Stages.leave", { stageId = "wave-14" }).ok).toBe(true)
			t.expect(p.waves.run).toBe(0)
			t.expect(p.waves.revives).toBe(0)
			t.expect(game.use().err).toBe("NO_RUN_TO_REVIVE")
		end)
	end)
end
