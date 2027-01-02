--!strict
-- First session: starter grants, guided steps, skipping, feature unlocks.

local Counters = require("../../src/shared/Meta/Counters")
local Economy = require("../../src/shared/Data/Economy")
local Fixtures = require("../lib/MetaFixtures")
local Ftue = require("../../src/shared/Meta/Domains/Ftue")
local Meta = require("../../src/shared/Meta")
local Profile = require("../../src/shared/Meta/Profile")
local StageData = require("../../src/shared/Data/Stages")
local Stages = require("../../src/shared/Meta/Domains/Stages")
local Table = require("../../src/shared/Meta/Table")

local function fresh(): (any, any)
	local ctx = Fixtures.ctx()
	return Profile.new(ctx.now), ctx
end

local function clear(p: any, last: number)
	for n = 1, last do
		p.story.stars[string.format("s1-%02d", n)] = 1
	end
end

return function(t)
	t.describe("Ftue", function()
		t.it("hands over the starters and the first gems exactly once", function()
			local p, ctx = fresh()
			t.expect(Meta.run(p, ctx, "Ftue.finishPrologue", {}, true).err).toBe("UNKNOWN_ACTION") -- not for clients
			t.expect(Meta.run(p, ctx, "Ftue.finishPrologue", {}).ok).toBe(true)
			t.expect(p.wallet.FREE_GEMS).toBe(Economy.PROLOGUE_GEMS)
			t.expect(p.teams.presets[1].slots).toEqual(Table.clone(Profile.STARTERS))
			t.expect(p.teams.showcase).toBe(Profile.STARTERS[1])
			for _, id in Profile.STARTERS do
				t.expect(p.roster[id].level).toBe(1)
			end
			local before = Table.clone(p)
			t.expect(Meta.run(p, ctx, "Ftue.finishPrologue", {}).err).toBe("ALREADY_DONE")
			t.expect(p).toEqual(before)
		end)

		t.it("follows real progress, not the client's word", function()
			local p, ctx = fresh()
			local function step(): string
				return Ftue.view(p, ctx).step
			end
			local function advance(id: string): any
				return Meta.run(p, ctx, "Ftue.advance", { step = id }, true)
			end
			t.expect(step()).toBe("PROLOGUE")
			t.expect(advance("PROLOGUE").err).toBe("NOT_FINISHED")
			Meta.run(p, ctx, "Ftue.finishPrologue", {})
			t.expect(Ftue.view(p, ctx).target).toBe("Home.Summon")
			t.expect(advance("SUMMON").err).toBe("NOT_FINISHED")
			t.expect(advance("QUESTS").err).toBe("WRONG_STEP")
			Counters.add(p, "SUMMONS_PERFORMED")
			t.expect(step()).toBe("SUMMON") -- there are gems left
			Counters.add(p, "SUMMONS_PERFORMED", Economy.PROLOGUE_GEMS // Economy.PULL_COST - 1)
			t.expect(step()).toBe("STAGE_1")
			clear(p, 1)
			t.expect(step()).toBe("LEVEL_UP")
			Counters.add(p, "UNITS_LEVELED")
			t.expect(step()).toBe("STAGE_2")
			clear(p, 2)
			t.expect(step()).toBe("QUESTS_FIRST")
			t.expect(advance("QUESTS_FIRST").data.step).toBe("STAGE_3")
			clear(p, 4)
			t.expect(step()).toBe("TEAM_ORDER")
			t.expect(Ftue.view(p, ctx).look).toBe(true)
			t.expect(advance("TEAM_ORDER").data.step).toBe("STAGE_5")
			clear(p, 6)
			t.expect(step()).toBe("GEAR")
			p.roster.orange_fox_ninja.weapon = "uid"
			t.expect(step()).toBe("STAGE_8")
			clear(p, 8)
			t.expect(step()).toBe("STAGE_10") -- can't afford an awakening yet
			p.wallet.AWAKEN_MAT, p.wallet.GOLD = 25, 500
			t.expect(step()).toBe("AWAKEN")
			clear(p, 10)
			t.expect(step()).toBe("QUESTS")
			t.expect(advance("QUESTS").data.step).toBe("WORLDS")
			t.expect(advance("WORLDS").data.step).toBe("DONE")
			t.expect(advance("DONE").err).toBe("NOT_FINISHED")
		end)

		t.it("doesn't nag players who run ahead", function()
			local p, ctx = fresh()
			Meta.run(p, ctx, "Ftue.finishPrologue", {})
			clear(p, 5) -- never summoned or leveled
			t.expect(Ftue.view(p, ctx).step).toBe("STAGE_6")
		end)

		t.it("can be skipped after the prologue, keeping everything", function()
			local p, ctx = fresh()
			t.expect(Meta.run(p, ctx, "Ftue.skip", {}, true).err).toBe("PROLOGUE_FIRST")
			Meta.run(p, ctx, "Ftue.finishPrologue", {})
			t.expect(Meta.run(p, ctx, "Ftue.skip", {}, true).data.step).toBe("DONE")
			t.expect(p.ftue.skipped).toBe(true)
			t.expect(Meta.run(p, ctx, "Ftue.resume", {}, true).data.step ~= "DONE").toBe(true)
			t.expect(p.ftue.skipped).toBe(false)
			t.expect(Meta.run(p, ctx, "Ftue.resume", {}, true).err).toBe("ALREADY_DONE")
			Meta.run(p, ctx, "Ftue.skip", {}, true)
			t.expect(p.ftue.skipped).toBe(true)
			t.expect(p.wallet.FREE_GEMS).toBe(Economy.PROLOGUE_GEMS)
			t.expect(Ftue.unlocked(p, "SUMMON")).toBe(true)
			t.expect(Ftue.unlocked(p, "WAVES")).toBe(false)
		end)

		t.it("opens features by progress and teases one stage ahead", function()
			local p, ctx = fresh()
			t.expect(Ftue.unlocked(p, "SUMMON")).toBe(false)
			t.expect(Ftue.unlocked(p, "HUB")).toBe(true)
			Meta.run(p, ctx, "Ftue.finishPrologue", {})
			t.expect(Ftue.unlocked(p, "SHOP")).toBe(true)
			t.expect(Ftue.unlocked(p, "QUESTS")).toBe(false)
			t.expect(Ftue.teased(p, "QUESTS")).toBe(true)
			t.expect(Ftue.teased(p, "GEAR")).toBe(false)
			clear(p, 5)
			t.expect(Ftue.teased(p, "GEAR")).toBe(true)
			t.expect(Ftue.unlocked(p, "EVENTS")).toBe(true)
			clear(p, 10)
			t.expect(Ftue.unlocked(p, "WAVES")).toBe(true)
			t.expect(Ftue.teased(p, "WAVES")).toBe(false)
			t.expect(Ftue.unlocked(p, "TRIALS")).toBe(false)
			t.expect(Ftue.teased(p, "TRIALS")).toBe(false)
			p.story.stars["s2-01"] = 1
			t.expect(Ftue.teased(p, "TRIALS")).toBe(true)
			p.story.stars["s2-02"] = 1
			t.expect(Ftue.unlocked(p, "TRIALS")).toBe(true)
			t.expect(Ftue.unlocked(p, "HARD_MODE")).toBe(false)
			t.expect(Ftue.unlocked(p, "NO_SUCH_THING")).toBe(false)
		end)

		t.it("opens one new thing at a time, and one every few stages up to chapter 6", function()
			local at, order = {}, {}
			local n = 0
			for _, chapter in StageData.chapters do
				for _, stageId in chapter.stages do
					n += 1
					at[stageId] = n
				end
			end
			local last = 0
			for _, id in Ftue.NEWS do
				local opens = at[Ftue.opensAt(id) :: string]
				t.expect(opens > last).toBe(true) -- in story order, never two together
				table.insert(order, opens)
				last = opens
			end
			-- The first session keeps to the guide; from the Waves to chapter 6 the
			-- longest wait is ten stages.
			for i = 3, #order - 1 do
				t.expect(order[i] - order[i - 1] <= 10).toBe(true)
			end
		end)

		t.it("leaves open what an older save had used", function()
			local USED: { [string]: (p: any) -> () } = {
				ARENA = function(p)
					p.arena.season = 3
				end,
				PETS = function(p)
					p.pets.den.since = 0
				end,
				RAIDS = function(p)
					p.counters.life.values.RAIDS_WON = 1
				end,
				GUILDS = function(p)
					p.guild.id = "g1"
				end,
				AUCTION = function(p)
					p.auction.today.listed = 1
				end,
				SEASON = function(p)
					p.season.premium = true
				end,
				HERO_STORIES = function(p)
					p.heroStories.won.iron_monk = 1
				end,
				TRIALS = function(p)
					p.trials.solved["t1-01"] = true
				end,
				TRIALS_3 = function(p)
					p.trials.solved["t3-02"] = true
				end,
				HARD_MODE = function(p)
					p.story.stars["h1-01"] = 1
				end,
			}
			for id, use in USED do
				local p = Fixtures.profile(Fixtures.ctx())
				p.ftue.step = "DONE"
				p.story.stars = {}
				clear(p, 10)
				Profile.upgrade(p, 0)
				t.expect(p.ftue.seen).toEqual({}) -- a save that used nothing keeps nothing
				t.expect(Ftue.unlocked(p, id)).toBe(false)
				use(p)
				Profile.upgrade(p, 0)
				t.expect(Ftue.unlocked(p, id)).toBe(true)
				t.expect(Ftue.teased(p, id)).toBe(false)
			end
			-- And the stages themselves.
			local p = Fixtures.profile(Fixtures.ctx())
			p.story.stars = { ["s1-10"] = 1, ["h1-01"] = 2 }
			t.expect(Stages.unlocked(p, StageData.get("h1-01") :: any)).toBe(true)
			t.expect(Stages.unlocked(p, StageData.get("h1-02") :: any)).toBe(true)
			t.expect(Stages.unlocked(p, StageData.get("h1-03") :: any)).toBe(false)
		end)

		t.it("remembers what was visited, only once it is open", function()
			local p, ctx = fresh()
			Meta.run(p, ctx, "Ftue.finishPrologue", {})
			t.expect(Meta.run(p, ctx, "Ftue.visit", { feature = "WAVES" }, true).err).toBe("STAGE_LOCKED")
			t.expect(Meta.run(p, ctx, "Ftue.visit", { feature = "SHOP" }, true).err).toBe("UNKNOWN_FEATURE")
			clear(p, 10)
			t.expect(Meta.run(p, ctx, "Ftue.visit", { feature = "WAVES" }, true).ok).toBe(true)
			t.expect(p.ftue.seen).toEqual({ WAVES = true })
		end)
	end)
end
