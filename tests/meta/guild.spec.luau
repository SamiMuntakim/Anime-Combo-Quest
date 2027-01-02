--!strict
-- Guilds, one player's side: points, rewards, the boss and coming and going.

local Autoplay = require("../lib/Autoplay")
local Calendar = require("../../src/shared/Meta/Calendar")
local Data = require("../../src/shared/Data/Guilds")
local Fixtures = require("../lib/MetaFixtures")
local Ftue = require("../../src/shared/Meta/Domains/Ftue")
local Guild = require("../../src/shared/Meta/Domains/Guild")
local GuildPoints = require("../../src/shared/Meta/GuildPoints")
local Meta = require("../../src/shared/Meta")
local Quests = require("../../src/shared/Data/Quests")
local Replay = require("../../src/shared/Meta/Replay")

local WEEK = Calendar.week(Fixtures.NOW)

return function(t)
	local function player(overrides: any?): (any, any)
		local ctx: any = Fixtures.ctx(overrides)
		local p: any = Fixtures.profile(ctx, { GOLD = Data.COST })
		p.ftue.step = "DONE"
		p.story.stars[Ftue.opensAt("GUILDS") :: string] = 1
		for _, unit in p.roster do
			unit.level = 12
		end
		Meta.refresh(p, ctx)
		return p, ctx
	end
	local function run(p: any, ctx: any, name: string, args: any?): any
		return (Meta.run(p, ctx, `Guild.{name}`, args or {}))
	end
	local function inside(overrides: any?): (any, any)
		local p, ctx = player(overrides)
		assert(run(p, ctx, "create", { guildId = "g1" }).ok)
		return p, ctx
	end
	local function progress(points: number, damage: number, week: number?, total: number?): any
		return { weeks = { { week = week or WEEK, points = points, damage = damage } }, total = total or 0 }
	end

	t.describe("Guilds", function()
		t.it("have tiers that grow, and a boss for every week", function()
			for _, tiers in { Data.CHEST, Data.BOSS } do
				local last = 0
				for _, tier in tiers do
					t.expect(tier.need > last).toBe(true)
					last = tier.need
				end
			end
			t.expect(Data.boss(1) ~= Data.boss(2)).toBe(true)
			t.expect(Data.boss(1)).toBe(Data.boss(4))
			t.expect(Data.bossState(0)).toEqual({ level = 0, hp = 200000, max = 200000 })
			t.expect(Data.bossState(250000)).toEqual({ level = 1, hp = 300000, max = 350000 })
			t.expect(Data.bossState(9e6).level).toBe(#Data.BOSS)
			t.expect(Data.level(4999)).toBe(1)
			t.expect(Data.level(5000)).toBe(2)
			t.expect(Data.level(9e9)).toBe(#Data.LEVELS)
			t.expect(Data.cleanName("  Paper   Cranes ")).toBe("Paper Cranes")
			for _, bad in { "ab", "far too long for a guild", "no_way", "" } do
				t.expect(Data.cleanName(bad)).toBe(nil)
			end
			-- What Domains/Quests goes by.
			for _, set in Quests.DAILY_SETS do
				for _, id in set do
					t.expect(string.sub(id, 1, 2)).toBe("d_")
				end
			end
		end)

		t.it("cost Gold to make, and need the stage and the switch", function()
			local p, ctx = inside()
			t.expect(p.wallet.GOLD).toBe(0)
			t.expect(p.guild.id).toBe("g1")
			t.expect(run(p, ctx, "create", { guildId = "g2" }).err).toBe("IN_A_GUILD")
			local q, qctx = player()
			q.wallet.GOLD = Data.COST - 1
			t.expect(run(q, qctx, "create", { guildId = "g1" }).err).toBe("NOT_ENOUGH_GOLD")
			q.story.stars = {}
			t.expect(run(q, qctx, "create", { guildId = "g1" }).err).toBe("GUILD_LOCKED")
			qctx.flags.GUILDS = false
			t.expect(run(q, qctx, "create", { guildId = "g1" }).err).toBe("FEATURE_OFF")
			-- Nothing of it is for clients to call.
			for name in Guild.actions do
				t.expect((Meta.run(p, ctx, `Guild.{name}`, {}, true)).ok).toBe(false)
			end
		end)

		t.it("count points up to a limit each day", function()
			local p, ctx = inside()
			for _ = 1, 9 do
				for source in Data.POINTS do
					GuildPoints.earn(p, ctx, source)
				end
			end
			local most = 0
			for _, rule in Data.POINTS do
				most += rule.points * rule.most
			end
			t.expect(most).toBe(100)
			t.expect(p.guild.weeks[tostring(WEEK)].points).toBe(100)
			ctx.now += Calendar.DAY
			Meta.refresh(p, ctx)
			GuildPoints.earn(p, ctx, "QUEST")
			t.expect(p.guild.weeks[tostring(WEEK)].points).toBe(110)
			-- Nobody earns any without a guild.
			local q, qctx = player()
			GuildPoints.earn(q, qctx, "QUEST")
			t.expect(next(q.guild.weeks)).toBe(nil)
		end)

		t.it("get points from a collected daily quest", function()
			local p, ctx = inside()
			for id, value in { BATTLES_WON = 50, CHASES_TRIGGERED = 500, STORY_WON = 50, MAX_COMBO_REACHED = 50 } do
				p.counters.day.values[id] = value
			end
			local result: any = Meta.run(p, ctx, "Quests.claimAll", {}, true)
			t.expect(result.ok).toBe(true)
			local daily = 0
			for _, id in result.data.claimed do
				daily += if string.sub(id, 1, 2) == "d_" then 1 else 0
			end
			t.expect(daily > 0).toBe(true)
			local track = if table.find(result.data.claimed, "daily_track") then 10 else 0
			t.expect(p.guild.weeks[tostring(WEEK)].points).toBe(math.min(daily, 3) * 10 + track)
		end)

		t.it("pay every tier once, to those who did their part", function()
			local p, ctx = inside()
			local all = progress(Data.CHEST[2].need, Data.BOSS[1].need)
			t.expect(run(p, ctx, "collect", { progress = all }).err).toBe("NOTHING_TO_CLAIM")
			GuildPoints.work(p, WEEK).points = Data.OWN_POINTS
			t.expect(#Guild.claims(p, ctx.now, all)).toBe(2)
			local gold = p.wallet.GOLD
			t.expect(run(p, ctx, "collect", { progress = all }).ok).toBe(true)
			t.expect(p.wallet.GOLD - gold).toBe(2500)
			GuildPoints.work(p, WEEK).attacks = Data.ATTACKS_NEEDED
			t.expect(run(p, ctx, "collect", { progress = all }).data.granted.resources.GOLD).toBe(500)
			t.expect(run(p, ctx, "collect", { progress = all }).err).toBe("NOTHING_TO_CLAIM")
			-- Another guild in the same week doesn't pay them again.
			assert(run(p, ctx, "leave", { progress = all, sent = true }).ok)
			assert(run(p, ctx, "join", { guildId = "g2", weeks = {} }).ok)
			GuildPoints.work(p, WEEK).points = Data.OWN_POINTS
			t.expect(#Guild.claims(p, ctx.now, all)).toBe(0)
		end)

		t.it("keep last week's rewards for one more week", function()
			local p, ctx = inside()
			GuildPoints.work(p, WEEK).points = Data.OWN_POINTS
			local all = progress(Data.CHEST[1].need, 0)
			ctx.now = Calendar.nextWeek(ctx.now) + 5
			Meta.refresh(p, ctx)
			t.expect(#Guild.claims(p, ctx.now, all)).toBe(1)
			ctx.now = Calendar.nextWeek(ctx.now) + 5
			t.expect(#Guild.claims(p, ctx.now, all)).toBe(0)
			Meta.refresh(p, ctx)
			t.expect(next(p.guild.weeks)).toBe(nil)
		end)

		t.it("pay what was reached on the way out, and make those who leave wait", function()
			local p, ctx = inside()
			GuildPoints.work(p, WEEK).points = Data.OWN_POINTS
			local result = run(p, ctx, "leave", { progress = progress(Data.CHEST[1].need, 0), sent = false })
			t.expect(result.data.granted.resources.GOLD).toBe(1000)
			t.expect(p.guild.id).toBe("")
			t.expect(Guild.cantJoin(p, ctx)).toBe("GUILD_COOLDOWN")
			ctx.now += Data.COOLDOWN
			t.expect(Guild.cantJoin(p, ctx)).toBe(nil)
		end)

		t.it("give the frame of the last level once", function()
			local p, ctx = inside()
			local all = progress(0, 0, WEEK, Data.LEVELS[#Data.LEVELS])
			t.expect(Guild.ready(p, ctx.now, all)).toBe(true)
			run(p, ctx, "collect", { progress = all })
			t.expect(p.cosmetics[Data.TOP_FRAME] ~= nil).toBe(true)
			t.expect(Guild.ready(p, ctx.now, all)).toBe(false)
		end)
	end)

	t.describe("Guild boss", function()
		local function begin(p: any, ctx: any, id: string?): any
			return run(p, ctx, "begin", { battleId = id or "b1", seed = 4242 })
		end

		t.it("takes one attack a day, and pays for it", function()
			local p, ctx = inside()
			local begun = begin(p, ctx)
			t.expect(begun.ok).toBe(true)
			t.expect(begun.data.teamB[1].stats.hp).toBe(Data.BOSS_HP)
			local outcome: any = Replay.run(begun.data, Autoplay(begun.data))
			t.expect(outcome.damage > 0 and outcome.damage < Data.BOSS_HP).toBe(true)
			local done = run(p, ctx, "settle", {
				battleId = "b1",
				damage = outcome.damage,
				maxCombo = outcome.maxCombo,
				chases = outcome.chases,
			})
			t.expect(done.data.granted.resources).toEqual(Data.ATTACK_REWARD.resources)
			t.expect(p.guild.weeks[tostring(WEEK)]).toEqual({ points = 0, damage = outcome.damage, attacks = 1 })
			t.expect(begin(p, ctx, "b2").err).toBe("GUILD_ATTACKED")
			t.expect(run(p, ctx, "settle", { battleId = "b1", damage = 1, maxCombo = 0, chases = 0 }).err)
				.toBe("BATTLE_NOT_FOUND")
			ctx.now += Calendar.DAY
			t.expect(begin(p, ctx, "b2").ok).toBe(true)
		end)

		t.it("goes on with the same battle after a crash, once", function()
			local p, ctx = inside()
			local first = begin(p, ctx)
			p.roster.yellow_flash.level = 40 -- changes nothing about a battle that has started
			t.expect(begin(p, ctx, "b2")).toEqual(first)
			t.expect(begin(p, ctx, "b3").err).toBe("GUILD_SPENT")
			t.expect(run(p, ctx, "giveUp").ok).toBe(true)
			t.expect(begin(p, ctx, "b3").err).toBe("GUILD_ATTACKED")
		end)

		t.it("counts for the week it was started in, and not if you walk out", function()
			local p, ctx = inside()
			ctx.now = Calendar.nextWeek(ctx.now) - 5
			begin(p, ctx)
			ctx.now += 10
			run(p, ctx, "settle", { battleId = "b1", damage = 500, maxCombo = 1, chases = 0 })
			t.expect(p.guild.weeks[tostring(WEEK)].damage).toBe(500)
			t.expect(begin(p, ctx, "b2").ok).toBe(true)
			t.expect(run(p, ctx, "giveUp", { battleId = "b2" }).ok).toBe(true)
			t.expect(p.guild.weeks[tostring(WEEK + 1)]).toBe(nil)
		end)

		t.it("has its own switch", function()
			local p, ctx = inside()
			ctx.flags.GUILD_BOSS = false
			t.expect(begin(p, ctx).err).toBe("FEATURE_OFF")
			t.expect(begin(player()).err).toBe("NO_GUILD")
		end)
	end)
end
