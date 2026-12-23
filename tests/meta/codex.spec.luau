--!strict
-- What the Codex counts as met and beaten, and its goals.

local Codex = require("../../src/shared/Meta/Domains/Codex")
local Data = require("../../src/shared/Data/Codex")
local Fixtures = require("../lib/MetaFixtures")
local Ftue = require("../../src/shared/Meta/Domains/Ftue")
local Meta = require("../../src/shared/Meta")
local Profile = require("../../src/shared/Meta/Profile")
local Stages = require("../../src/shared/Data/Stages")
local serde = require("@lune/serde")

local OPENS = Ftue.opensAt("CODEX") :: string
local KIP = "redwake_deckhand"

local function run(p: any, ctx: any, action: string, args: any?): any
	return (Meta.run(p, ctx, action, args or {}))
end

local function settle(p: any, ctx: any, stageId: string, won: boolean): any
	return run(p, ctx, "Stages.settle", {
		stageId = stageId,
		won = won,
		alliesLost = 0,
		rounds = 5,
		maxCombo = 3,
		chases = 0,
	})
end

-- Has won every story stage before `stageId`.
local function reader(ctx: any, stageId: string): any
	local p = Fixtures.profile(ctx)
	p.ftue.step = "DONE"
	for _, chapter in Stages.chapters do
		for _, id in chapter.stages do
			if id == stageId then
				return p
			end
			p.story.stars[id] = 3
		end
	end
	return p
end

return function(t)
	t.describe("Codex", function()
		t.it("knows whom older players have beaten from their stars", function()
			local ctx = Fixtures.ctx()
			local p = Fixtures.profile(ctx)
			t.expect(Codex.met(p, KIP)).toBe(false)
			for _, stageId in Data.byId[KIP].stages do
				p.story.stars[stageId] = 1
			end
			t.expect(Codex.met(p, KIP)).toBe(true)
			t.expect(Codex.wins(p, KIP)).toBe(#Data.byId[KIP].stages)
			t.expect(next(p.codex.beaten)).toBe(nil)
		end)

		t.it("gives a save from before it an empty book", function()
			local ctx = Fixtures.ctx()
			local p: any = Fixtures.profile(ctx)
			p.codex = nil
			local loaded: any = Profile.upgrade(p, ctx.now)
			t.expect(loaded.codex.beaten).toEqual({})
			t.expect(loaded.codex.claimed).toEqual({})
		end)

		t.it("counts a first win once, and repeats up to the secret", function()
			local ctx = Fixtures.ctx()
			local p = reader(ctx, "s1-01")
			settle(p, ctx, "s1-01", false)
			t.expect(Codex.seen(p, KIP).met).toBe(true)
			t.expect(Codex.wins(p, KIP)).toBe(0)
			settle(p, ctx, "s1-01", true)
			t.expect(Codex.wins(p, KIP)).toBe(1)
			t.expect(p.codex.beaten[KIP]).toBe(nil)
			local secret = Data.byId[KIP].secret
			for _ = 1, secret + 4 do
				settle(p, ctx, "s1-01", true)
			end
			t.expect(p.codex.beaten[KIP]).toBe(secret)
			t.expect(Codex.seen(p, KIP).secret).toBe(true)
		end)

		t.it("opens facts first and the secret later", function()
			local ctx = Fixtures.ctx()
			local p = Fixtures.profile(ctx)
			local entry = Data.byId[KIP]
			for wins = 1, entry.secret do
				Codex.record(p, { KIP, KIP }, true) -- two of a kind are one win
				local seen = Codex.seen(p, KIP)
				t.expect(seen.wins).toBe(wins)
				t.expect(seen.facts).toBe(wins >= entry.facts)
				t.expect(seen.secret).toBe(wins >= entry.secret)
			end
		end)

		t.it("skips whoever has no page", function()
			local ctx = Fixtures.ctx()
			local p = Fixtures.profile(ctx)
			Codex.record(p, { "gale_ronin", "nobody" }, true)
			t.expect(p.codex.beaten).toEqual({})
		end)

		t.it("marks new pages only once the book is open, and a few at most", function()
			local ctx = Fixtures.ctx()
			local p = Fixtures.profile(ctx)
			Codex.record(p, { KIP }, false)
			t.expect(#p.codex.fresh).toBe(0)
			p.ftue.step = "DONE"
			p.story.stars[OPENS] = 1
			Codex.record(p, Data.worlds[9], false)
			Codex.record(p, Data.worlds[10], false)
			t.expect(#p.codex.fresh).toBe(12)
			t.expect(p.codex.fresh[12]).toBe(Data.worlds[10][#Data.worlds[10]])
			t.expect(run(p, ctx, "Codex.looked").ok).toBe(true)
			t.expect(#p.codex.fresh).toBe(0)
		end)

		t.it("stays small when everything is in it", function()
			local ctx = Fixtures.ctx()
			local p = Fixtures.profile(ctx)
			for _, ids in Data.worlds do
				for _ = 1, 9 do
					Codex.record(p, ids, true)
				end
			end
			for _, goal in Data.goals do
				p.codex.claimed[goal.id] = true
			end
			local size = #serde.encode("json", p.codex)
			assert(size < 4500, `the whole book takes {size} bytes`)
		end)
	end)

	t.describe("Codex goals", function()
		t.it("pay once, one by one or all together", function()
			local ctx = Fixtures.ctx()
			local p = reader(ctx, "s4-01")
			t.expect(Codex.ready(p, ctx)).toBe(true)
			local gold = p.wallet.GOLD
			t.expect(run(p, ctx, "Codex.claim", { goal = "pages_1" }).ok).toBe(true)
			t.expect(p.wallet.GOLD - gold).toBe(250)
			t.expect(run(p, ctx, "Codex.claim", { goal = "pages_1" }).err).toBe("ALREADY_CLAIMED")
			t.expect(run(p, ctx, "Codex.claim", { goal = "pages_9" }).err).toBe("NOT_FINISHED")
			t.expect(run(p, ctx, "Codex.claim", { goal = "pages_99" }).err).toBe("BAD_ARGS")
			local all = run(p, ctx, "Codex.claim")
			t.expect(all.ok).toBe(true)
			t.expect(table.find(all.data.claimed, "pages_2") ~= nil).toBe(true)
			t.expect(run(p, ctx, "Codex.claim").err).toBe("NOT_FINISHED")
			t.expect(Codex.ready(p, ctx)).toBe(false)
		end)

		t.it("give the titles and the frame", function()
			local ctx = Fixtures.ctx()
			local p = reader(ctx, "none")
			for _, ids in Data.worlds do
				for _ = 1, 5 do
					Codex.record(p, ids, true)
				end
			end
			t.expect(run(p, ctx, "Codex.claim").ok).toBe(true)
			for _, goal in Data.goals do
				for _, id in goal.reward.cosmetics or {} do
					t.expect(p.cosmetics[id] ~= nil).toBe(true)
				end
			end
		end)

		t.it("wait for the stage that opens the book, and for its flag", function()
			local ctx = Fixtures.ctx()
			local p = reader(ctx, OPENS)
			t.expect(run(p, ctx, "Codex.claim").err).toBe("CODEX_LOCKED")
			t.expect(Codex.ready(p, ctx)).toBe(false)
			p.story.stars[OPENS] = 1
			ctx.flags = table.clone(ctx.flags)
			ctx.flags.CODEX = false
			t.expect(run(p, ctx, "Codex.claim").err).toBe("FEATURE_OFF")
		end)
	end)
end
