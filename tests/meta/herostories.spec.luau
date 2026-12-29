--!strict
-- Hero Stories, the rules: what is open, who may play what, and paying once.

local Counters = require("../../src/shared/Meta/Counters")
local Data = require("../../src/shared/Data/HeroStories")
local Fixtures = require("../lib/MetaFixtures")
local Ftue = require("../../src/shared/Meta/Domains/Ftue")
local HeroStories = require("../../src/shared/Meta/Domains/HeroStories")
local Loadout = require("../../src/shared/Meta/Domains/Loadout")
local Meta = require("../../src/shared/Meta")
local Profile = require("../../src/shared/Meta/Profile")
local Snapshot = require("../../src/shared/Content/Snapshot")

local OPENS = Ftue.opensAt("HERO_STORIES") :: string -- the stage that opens them

local function open(): any
	local ctx = Fixtures.ctx()
	ctx.flags.HERO_STORIES = true
	return ctx
end

local function player(ctx: any, stage: string): any
	local p = Fixtures.profile(ctx)
	p.ftue.step = "DONE"
	p.story.stars[stage] = 1
	p.roster.black_wolf = nil
	table.clear(ctx.log)
	return p
end

local function begin(p: any, ctx: any, stageId: string): any
	return (Meta.run(p, ctx, "HeroStories.begin", { stageId = stageId, battleId = "b1", seed = 7 }))
end

local function settle(p: any, ctx: any, stageId: string, won: boolean): any
	return (Meta.run(p, ctx, "HeroStories.settle", { stageId = stageId, won = won }))
end

return function(t)
	t.describe("Hero Stories rules", function()
		t.it("open after Stage 2-5, and close with the flag", function()
			local ctx = open()
			local p = player(ctx, "s2-05")
			t.expect(HeroStories.isOpen(p, ctx)).toBe(false)
			t.expect(begin(p, ctx, "hero-black_wolf-1").err).toBe("STORIES_LOCKED")
			p.story.stars[OPENS] = 1
			t.expect(HeroStories.isOpen(p, ctx)).toBe(true)
			t.expect(begin(p, ctx, "hero-black_wolf-1").ok).toBe(true)
			ctx.flags.HERO_STORIES = false
			t.expect(HeroStories.isOpen(p, ctx)).toBe(false)
			t.expect(begin(p, ctx, "hero-black_wolf-1").err).toBe("FEATURE_OFF")
		end)

		t.it("lets everyone play the first episode, and only the hero's owner the rest", function()
			local ctx = open()
			local p = player(ctx, OPENS)
			local story = Data.byId.black_wolf
			t.expect(HeroStories.next(p, "black_wolf")).toBe(story.episodes[1])
			t.expect(begin(p, ctx, "hero-black_wolf-2").err).toBe("EPISODE_NEEDS_HERO")
			t.expect(settle(p, ctx, "hero-black_wolf-1", true).data.first).toBe(true)
			t.expect(HeroStories.next(p, "black_wolf")).toBe(nil)
			t.expect(begin(p, ctx, "hero-black_wolf-2").err).toBe("EPISODE_NEEDS_HERO")
			p.roster.black_wolf = table.clone(p.roster[next(p.roster) :: string])
			t.expect(begin(p, ctx, "hero-black_wolf-3").err).toBe("EPISODE_LOCKED")
			t.expect(begin(p, ctx, "hero-black_wolf-2").ok).toBe(true)
			t.expect(begin(p, ctx, "hero-black_wolf-1").ok).toBe(true) -- again, for fun
		end)

		t.it("sends the fixed team at the fixed level, in the player's skins", function()
			local ctx = open()
			local p = player(ctx, OPENS)
			local episode = Data.byId.gale_ronin.episodes[1]
			p.roster.gale_ronin = p.roster.gale_ronin or table.clone(p.roster[next(p.roster) :: string])
			p.roster.gale_ronin.level = 60
			p.roster.gale_ronin.skin = "skin_test"
			local ticket = begin(p, ctx, "hero-gale_ronin-1").data
			for i, unitId in episode.team do
				t.expect(ticket.teamA[i].defId).toBe(unitId)
				local stats = Snapshot.unit(unitId, { level = 10 }).stats
				stats.spd = nil -- turns go by slot in a Hero Story
				t.expect(ticket.teamA[i].stats).toEqual(stats)
			end
			t.expect(#ticket.teamB).toBe(#episode.enemies)
			t.expect(ticket.options.field.id).toBe("tale_tailwind")
			t.expect(ticket.mode.kind).toBe("HERO_STORY")
			t.expect(ticket.mode.skins[`A{table.find(episode.team, "gale_ronin")}`]).toBe("skin_test")
			for _, bad in { "hero-gale_ronin", "hero-gale_ronin-4", "hero-gale_ronin-0", "hero-nobody-1", "hero-" } do
				t.expect(begin(p, ctx, bad).err).toBe("BAD_ARGS")
			end
			t.expect(Meta.actions["HeroStories.begin"].internal and Meta.actions["HeroStories.settle"].internal)
				.toBe(true)
		end)

		t.it("pays every episode once, and the last with 20 Gems and a title", function()
			local ctx = open()
			local p = player(ctx, OPENS)
			local hero = "gale_ronin"
			p.roster[hero] = p.roster[hero] or table.clone(p.roster[next(p.roster) :: string])
			local gold, gems = p.wallet.GOLD, p.wallet.FREE_GEMS
			t.expect(settle(p, ctx, `hero-{hero}-1`, false).data.first).toBe(false)
			t.expect(p.wallet.GOLD).toBe(gold)
			for i = 1, 3 do
				for again = 1, 2 do
					local data = settle(p, ctx, `hero-{hero}-{i}`, true).data
					t.expect(data.first).toBe(again == 1)
					t.expect(data.granted ~= nil).toBe(again == 1)
					t.expect(data.finished).toBe(i == 3 and again == 1)
				end
			end
			t.expect(p.wallet.GOLD).toBe(gold + 1300)
			t.expect(p.wallet.FREE_GEMS).toBe(gems + 20)
			assert(p.cosmetics.title_story_gale_ronin, "no title")
			t.expect(HeroStories.finished(p)).toBe(1)
			t.expect(Counters.get(p, "life", "HERO_STORIES")).toBe(1)
			-- A lent team on repeat isn't a way to finish other goals.
			for _, id in { "BATTLES_WON", "CHASES_TRIGGERED", "MAX_COMBO_REACHED", "REPEAT_WINS" } :: { any } do
				t.expect(Counters.get(p, "life", id)).toBe(0)
			end
		end)

		t.it("doesn't pay an episode whose turn it isn't", function()
			local ctx = open()
			local p = player(ctx, OPENS)
			t.expect(settle(p, ctx, "hero-gale_ronin-3", true).data.first).toBe(false)
			t.expect(p.heroStories.won).toEqual({})
		end)

		t.it("still pays a battle that was running when it was switched off", function()
			local ctx = open()
			local p = player(ctx, OPENS)
			ctx.flags.HERO_STORIES = false
			t.expect(settle(p, ctx, "hero-iron_monk-1", true).data.first).toBe(true)
		end)

		t.it("gives old saves an empty page, and hides its titles while it is off", function()
			local old: any = Profile.new(0)
			old.heroStories = nil
			t.expect(Profile.upgrade(old, 0).heroStories).toEqual({ won = {} })
			local ctx = open()
			t.expect(Loadout.obtainable(ctx, "title_story_black_wolf")).toBe(true)
			ctx.flags.HERO_STORIES = false
			t.expect(Loadout.obtainable(ctx, "title_story_black_wolf")).toBe(false)
		end)
	end)
end
