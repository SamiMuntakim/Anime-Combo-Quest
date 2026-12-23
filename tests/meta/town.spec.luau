--!strict
-- The townsfolk's rules: who has moved in, what they still have to say, and errands
-- that only count what happened after they were taken.

local Counters = require("../../src/shared/Meta/Counters")
local Errands = require("../../src/shared/Meta/Errands")
local Fixtures = require("../lib/MetaFixtures")
local Meta = require("../../src/shared/Meta")
local Profile = require("../../src/shared/Meta/Profile")
local StageData = require("../../src/shared/Data/Stages")
local Town = require("../../src/shared/Meta/Domains/Town")
local Townsfolk = require("../../src/shared/Data/Townsfolk")

-- Wins the story up to a stage.
local function winTo(p: any, last: string)
	for _, chapter in StageData.chapters do
		for _, id in chapter.stages do
			p.story.stars[id] = 1
			if id == last then
				return
			end
		end
	end
end

local function setup(last: string): (any, any)
	local ctx = Fixtures.ctx()
	local p = Fixtures.profile(ctx)
	p.ftue.step = "DONE"
	winTo(p, last)
	return p, ctx
end

local function run(p: any, ctx: any, name: string, args: any): any
	return (Meta.run(p, ctx, "Town." .. name, args, true))
end

local function settle(p: any, ctx: any, stageId: string, more: any?): any
	local args = { stageId = stageId, won = true, maxCombo = 0, chases = 0, alliesLost = 0, rounds = 3 } :: any
	for key, value in more or {} do
		args[key] = value
	end
	local result: any = Meta.run(p, ctx, "Stages.settle", args)
	assert(result.ok, result.err)
	return result
end

local function ids(p: any, ctx: any): string
	local out = {}
	for _, neighbor in Town.view(p, ctx) do
		if neighbor.here then
			table.insert(out, neighbor.person.id)
		end
	end
	return table.concat(out, " ")
end

return function(t)
	t.describe("Townsfolk rules", function()
		t.it("move in as worlds are saved, and Crease is away for the last chapter", function()
			local p, ctx = setup("s1-02")
			t.expect(ids(p, ctx)).toBe("")
			winTo(p, "s1-03")
			t.expect(ids(p, ctx)).toBe("crease")
			winTo(p, "s2-10")
			t.expect(ids(p, ctx)).toBe("crease doc pip")
			winTo(p, "s9-09")
			t.expect(ids(p, ctx)).toBe("doc pip fortythree snooze pemberton ladle wallflower lou")
			winTo(p, "s10-10")
			t.expect(ids(p, ctx)).toBe("crease doc pip fortythree snooze pemberton ladle wallflower lou rust bob")
			ctx.flags.TOWN = false
			t.expect(ids(p, ctx)).toBe("")
			t.expect(run(p, ctx, "take", { errand = "errand_doc_1" }).err).toBe("FEATURE_OFF")
		end)

		t.it("the team holds as many Links as the story says", function()
			for _, it in { { "s1-09", 0 }, { "s5-10", 5 }, { "s6-10", 5 }, { "s7-10", 7 }, { "s10-10", 10 } } :: { any } do
				local p = setup(it[1])
				t.expect(Town.links(p)).toBe(it[2])
			end
		end)

		t.it("tell each talk once, in order", function()
			local p, ctx = setup("s2-10")
			local crease = Townsfolk.byId.crease
			local heard = {}
			while true do
				local talk = Town.neighbor(p, ctx, crease).talk
				if not talk then
					break
				end
				table.insert(heard, talk.after)
				t.expect(run(p, ctx, "hear", { person = "crease", mark = talk.mark }).ok).toBe(true)
				-- The same message again changes nothing.
				t.expect(run(p, ctx, "hear", { person = "crease", mark = talk.mark }).err).toBe("UNKNOWN_SCENE")
			end
			t.expect(table.concat(heard, " ")).toBe("s1-03 s1-10 s2-10")
			t.expect(run(p, ctx, "hear", { person = "bob", mark = 1010 }).err).toBe("STAGE_LOCKED")
			t.expect(run(p, ctx, "hear", { person = "nobody", mark = 1 }).err).toBe("STAGE_LOCKED")
		end)

		t.it("count only from the moment an errand is taken", function()
			local p, ctx = setup("s1-03")
			Counters.add(p, "CHASES_TRIGGERED", 100)
			t.expect(run(p, ctx, "finish", { errand = "errand_crease_1" }).err).toBe("NOT_FINISHED")
			t.expect(run(p, ctx, "take", { errand = "errand_crease_1" }).ok).toBe(true)
			t.expect(run(p, ctx, "finish", { errand = "errand_crease_1" }).err).toBe("NOT_FINISHED")
			settle(p, ctx, "s1-01", { chases = 14 })
			-- Taking it again doesn't start it over.
			t.expect(run(p, ctx, "take", { errand = "errand_crease_1" }).ok).toBe(true)
			t.expect((Town.neighbor(p, ctx, Townsfolk.byId.crease).errand :: any).task.progress).toBe(14)
			t.expect(Town.ready(p, ctx)).toBe(false)
			settle(p, ctx, "s1-01", { chases = 1 })
			t.expect(Town.ready(p, ctx)).toBe(true)
			local gold = p.wallet.GOLD
			t.expect(run(p, ctx, "finish", { errand = "errand_crease_1" }).ok).toBe(true)
			t.expect(p.wallet.GOLD).toBe(gold + 200)
			t.expect(next(p.hub.errands)).toBe(nil)
			t.expect(run(p, ctx, "finish", { errand = "errand_crease_1" }).err).toBe("ALREADY_CLAIMED")
			t.expect(run(p, ctx, "take", { errand = "errand_crease_1" }).err).toBe("ALREADY_CLAIMED")
			-- The next one waits for its stage.
			local neighbor = Town.neighbor(p, ctx, Townsfolk.byId.crease)
			t.expect(neighbor.errand).toBe(nil)
			t.expect(neighbor.waitsFor).toBe("s1-06")
			t.expect(run(p, ctx, "take", { errand = "errand_crease_2" }).err).toBe("STAGE_LOCKED")
		end)

		t.it("count battles by stage, team, element, link, falls, rounds and chain", function()
			local battle = {
				stageId = "s3-08",
				alliesLost = 1,
				rounds = 4,
				maxCombo = 12,
				team = { "iron_monk", "gale_ronin" },
				links = { Errands.link("gale_ronin", "iron_monk") },
			}
			for _, it in
				{
					{ { stage = "s3-08" }, true },
					{ { stage = "s3-07" }, false },
					{ { unit = "iron_monk" }, true },
					{ { unit = "venom_shade" }, false },
					{ { element = "WATER" }, true },
					{ { element = "FIRE" }, false },
					{ { link = { "gale_ronin", "iron_monk" } }, true },
					{ { link = { "iron_monk", "gale_ronin" } }, false },
					{ { flawless = true }, false },
					{ { rounds = 4 }, true },
					{ { rounds = 3 }, false },
					{ { combo = 12 }, true },
					{ { combo = 13 }, false },
					{ { stage = "s3-08", element = "WATER", combo = 13 }, false },
				} :: { any }
			do
				t.expect(Errands.counts(it[1], battle)).toBe(it[2])
			end
		end)

		t.it("don't count a lost battle", function()
			local p, ctx = setup("s2-10")
			run(p, ctx, "take", { errand = "errand_pip_1" })
			settle(p, ctx, "s2-01", { won = false })
			t.expect(p.hub.errands.errand_pip_1.done).toBe(0)
			settle(p, ctx, "s2-01")
			t.expect(run(p, ctx, "finish", { errand = "errand_pip_1" }).ok).toBe(true)
		end)

		t.it("skip an errand whose feature is switched off, for as long as it is", function()
			local p, ctx = setup("s8-10")
			local snooze = Townsfolk.byId.snooze
			p.counters.life.claimed.errand_snooze_1 = true
			t.expect((Town.neighbor(p, ctx, snooze).errand :: any).errand.id).toBe("errand_snooze_2")
			ctx.flags.COMBO_TRIALS = false
			t.expect((Town.neighbor(p, ctx, snooze).errand :: any).errand.id).toBe("errand_snooze_3")
		end)

		t.it("every chain can be finished, and ends with its title", function()
			local p, ctx = setup("s10-10")
			for _, id in Townsfolk.order do
				local person = Townsfolk.byId[id]
				for _, errand in person.errands do
					t.expect(run(p, ctx, "take", { errand = errand.id }).ok).toBe(true)
					local goal: any = errand.goal
					if goal.win then
						p.hub.errands[errand.id].done = goal.target
					else
						Counters.add(p, goal.count or goal.best, goal.target)
					end
					local result = run(p, ctx, "finish", { errand = errand.id })
					assert(result.ok, `{errand.id}: {result.err}`)
				end
				t.expect(Town.neighbor(p, ctx, person).finished).toBe(true)
				t.expect(p.cosmetics[person.title.id] ~= nil).toBe(true)
			end
			t.expect(next(p.hub.errands)).toBe(nil)
		end)

		t.it("an old save gets the new fields", function()
			local ctx = Fixtures.ctx()
			local p: any = Fixtures.profile(ctx)
			p.hub = {}
			local loaded = Profile.upgrade(p, ctx.now)
			t.expect(loaded.hub).toEqual({ heard = {}, errands = {} })
		end)
	end)
end
