--!strict
-- The Codex on the real server scripts: only a battle the server replayed fills it.

local Autoplay = require("../lib/Autoplay")
local FakeServer = require("../lib/FakeServer")
local Fixtures = require("../lib/MetaFixtures")
local Stages = require("../../src/shared/Data/Stages")

local MODULES = {
	["Services/CommerceService"] = { start = function() end } :: any,
	["Services/PolicyGate"] = { start = function() end } :: any,
}
local STAGE = "s1-01"

local function start(edit: (data: any) -> ()): (any, any, any)
	local cloud = FakeServer.cloud()
	local data: any = Fixtures.profile(Fixtures.ctx(), { GOLD = 500 })
	data.ftue.step = "DONE"
	data.codex = nil -- saved before there was a Codex
	edit(data)
	cloud.stores.Profiles = {
		["1"] = {
			Data = data,
			MetaData = { ProfileCreateTime = 0, SessionLoadCount = 1, MetaTags = {} },
			RobloxMetaData = {},
			UserIds = {},
			GlobalUpdates = { 0, {} },
		},
	}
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
	t.describe("The Codex on the server", function()
		t.it("counts a repeated story win from the server's replay", function()
			local server, player, session = start(function(data)
				data.story.stars[STAGE] = 1
			end)
			t.expect(session.profile.codex.beaten).toEqual({})
			local begun = server.request(player, "Battle.begin", { stageId = STAGE })
			t.expect(begun.err).toBe(nil)
			server.skew += 200
			local send = { battleId = begun.data.battleId, inputs = Autoplay(begun.data) }
			local done = server.request(player, "Battle.finish", send)
			t.expect(done.err).toBe(nil)
			server.request(player, "Battle.finish", send) -- sent twice, counted once
			for _, enemy in (Stages.get(STAGE) :: any).enemies do
				t.expect(session.profile.codex.beaten[enemy.unitId]).toBe(if done.data.won then 1 else 0)
			end
		end)

		t.it("pays goals to players from before it, and takes no word for a fight", function()
			local server, player, session = start(function(data)
				for world = 1, 3 do
					for _, id in Stages.chapters[world].stages do
						data.story.stars[id] = 1
					end
				end
			end)
			t.expect(server.request(player, "Codex.record", { enemies = { "blank_editor" }, won = true }).ok)
				.toBe(false)
			t.expect(session.profile.codex.beaten).toEqual({})
			local gold = session.profile.wallet.GOLD
			t.expect(server.request(player, "Codex.claim", { goal = "pages_1" }).ok).toBe(true)
			t.expect(session.profile.wallet.GOLD).toBe(gold + 250)
			t.expect(server.request(player, "Codex.claim", { goal = "pages_1" }).ok).toBe(false)
			t.expect(server.request(player, "Codex.looked", {}).ok).toBe(true)
		end)
	end)
end
