--!strict
-- Hero Stories on the real server scripts: the server's own ticket and replay decide,
-- and an episode is paid once.

local Autoplay = require("../lib/Autoplay")
local BattleSim = require("../../src/shared/BattleSim")
local FakeServer = require("../lib/FakeServer")
local Fixtures = require("../lib/MetaFixtures")
local Ftue = require("../../src/shared/Meta/Domains/Ftue")

local OPENS = Ftue.opensAt("HERO_STORIES") :: string -- the stage that opens them

local MODULES = {
	["Services/CommerceService"] = { start = function() end } :: any,
	["Services/PolicyGate"] = { start = function() end } :: any,
}

local function start(flag: boolean, stage: string?): (any, any, any)
	local cloud = FakeServer.cloud()
	local data: any = Fixtures.profile(Fixtures.ctx(), { GOLD = 500 })
	data.ftue.step = "DONE"
	data.story.stars[stage or OPENS] = 1
	data.roster.black_wolf = nil
	cloud.stores.Profiles = {
		["1"] = {
			Data = data,
			MetaData = { ProfileCreateTime = 0, SessionLoadCount = 1, MetaTags = {} },
			RobloxMetaData = {},
			UserIds = {},
			GlobalUpdates = { 0, {} },
		},
	}
	cloud.stores.LiveConfig = { config = { flags = { HERO_STORIES = flag } } }
	local server = FakeServer.new(cloud, { modules = table.clone(MODULES), startAt = Fixtures.NOW } :: any)
	server.boot()
	local sessions = server.require("Services/SessionService")
	local player = server.join(1)
	server.waitFor("the save to load", function()
		return sessions.get(player)
	end)
	return server, player, sessions.get(player)
end

return function(t)
	t.describe("HeroStoryService", function()
		t.it("pays a won episode once, from its own replay", function()
			local server, player, session = start(true)
			-- The server picks the seed, so now and then Auto loses.
			for _ = 1, 12 do
				local gold = session.profile.wallet.GOLD
				local begun = server.request(player, "Battle.begin", { stageId = "hero-black_wolf-1" })
				t.expect(begun.err).toBe(nil)
				t.expect(begun.data.mode.hero).toBe("black_wolf")
				local ticket = begun.data
				local inputs = Autoplay(ticket)
				-- Auto with no inputs at all is the same fight.
				local won = BattleSim.run(ticket.teamA, ticket.teamB, ticket.seed, ticket.options).winner == "A"
				server.skew += 200
				local send = { battleId = begun.data.battleId, inputs = inputs }
				local done = server.request(player, "Battle.finish", send)
				t.expect(done.err).toBe(nil)
				t.expect(done.data.won).toBe(won)
				t.expect(done.data.first).toBe(won)
				t.expect(server.request(player, "Battle.finish", send)).toEqual(done) -- no second pay
				t.expect(session.profile.wallet.GOLD).toBe(gold + (if won then 300 else 0))
				if won then
					t.expect(session.profile.heroStories.won.black_wolf).toBe(1)
					t.expect(server.request(player, "Battle.begin", { stageId = "hero-black_wolf-2" }).err)
						.toBe("EPISODE_NEEDS_HERO")
					return
				end
			end
			error("Auto never won the first episode")
		end)

		t.it("answers with why not, and lets no client settle by itself", function()
			local server, player, session = start(true)
			local gold = session.profile.wallet.GOLD
			t.expect(server.request(player, "Battle.begin", { stageId = "hero-nobody-1" }).err).toBe("BAD_ARGS")
			t.expect(server.request(player, "HeroStories.settle", { stageId = "hero-black_wolf-1", won = true }).ok)
				.toBe(false)
			t.expect(session.profile.wallet.GOLD).toBe(gold)
			server, player = start(true, "s2-05")
			t.expect(server.request(player, "Battle.begin", { stageId = "hero-black_wolf-1" }).err)
				.toBe("STORIES_LOCKED")
			server, player = start(false)
			t.expect(server.request(player, "Battle.begin", { stageId = "hero-black_wolf-1" }).err).toBe("FEATURE_OFF")
		end)
	end)
end
