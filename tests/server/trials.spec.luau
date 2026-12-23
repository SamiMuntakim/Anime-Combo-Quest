--!strict
-- Combo Trials on the real server scripts: the server's own ticket and replay
-- decide, and a trial is paid once.

local FakeServer = require("../lib/FakeServer")
local Fixtures = require("../lib/MetaFixtures")
local Ftue = require("../../src/shared/Meta/Domains/Ftue")
local Solutions = require("../lib/TrialSolutions")
local TrialSolver = require("../lib/TrialSolver")
local Trials = require("../../src/shared/Data/Trials")
local task = require("@lune/task")

local OPENS = Ftue.opensAt("TRIALS") :: string -- the stage that opens them

local MODULES = {
	["Services/CommerceService"] = { start = function() end } :: any,
	["Services/PolicyGate"] = { start = function() end } :: any,
}

local function start(flag: boolean): (any, any, any)
	local cloud = FakeServer.cloud()
	local data: any = Fixtures.profile(Fixtures.ctx(), { GOLD = 500 })
	data.ftue.step = "DONE"
	data.story.stars[OPENS] = 1
	cloud.stores.Profiles = {
		["1"] = {
			Data = data,
			MetaData = { ProfileCreateTime = 0, SessionLoadCount = 1, MetaTags = {} },
			RobloxMetaData = {},
			UserIds = {},
			GlobalUpdates = { 0, {} },
		},
	}
	cloud.stores.LiveConfig = { config = { flags = { COMBO_TRIALS = flag } } }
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
	t.describe("TrialService", function()
		t.it("pays a solved trial once, from its own replay", function()
			local server, player, session = start(true)
			local begun = server.request(player, "Battle.begin", { stageId = "trial-t1-01-21" })
			t.expect(begun.err).toBe(nil)
			t.expect(begun.data.mode.trial).toBe("t1-01")
			local inputs = TrialSolver.inputs(Trials.byId["t1-01"], Solutions["t1-01"])
			server.skew += 100
			local send = { battleId = begun.data.battleId, inputs = inputs }
			local done = server.request(player, "Battle.finish", send)
			t.expect(done.err).toBe(nil)
			t.expect(done.data.solved and done.data.first).toBe(true)
			t.expect(session.profile.wallet.GOLD).toBe(700)
			t.expect(server.request(player, "Battle.finish", send)).toEqual(done) -- the same answer, no second pay
			t.expect(session.profile.wallet.GOLD).toBe(700)
			t.expect(session.profile.trials.solved["t1-01"]).toBe(true)
			t.expect(session.profile.ftue.step).toBe("DONE")
		end)

		t.it("doesn't believe a solution for another order, or a client that settles by itself", function()
			local server, player, session = start(true)
			local begun = server.request(player, "Battle.begin", { stageId = "trial-t1-01-12" })
			server.skew += 100
			local trial = Trials.byId["t1-01"]
			local stolen = TrialSolver.inputs(trial, Solutions["t1-01"])
			local done = server.request(player, "Battle.finish", { battleId = begun.data.battleId, inputs = stolen })
			t.expect(done.ok and done.data.solved).toBe(false)
			t.expect(server.request(player, "Trials.settle", { stageId = "trial-t1-01-21", inputs = stolen }).ok)
				.toBe(false)
			t.expect(session.profile.wallet.GOLD).toBe(500)
		end)

		t.it("pays once for two finishes at the same time, though the mode was switched off meanwhile", function()
			local server, player, session = start(true)
			local inputs = TrialSolver.inputs(Trials.byId["t1-01"], Solutions["t1-01"])
			local older = server.request(player, "Battle.begin", { stageId = "trial-t1-01-21" })
			local newer = server.request(player, "Battle.begin", { stageId = "trial-t1-01-21" })
			server.require("Services/LiveConfig").flags().COMBO_TRIALS = false
			server.skew += 100
			t.expect(server.request(player, "Battle.begin", { stageId = "trial-t1-01-21" }).err).toBe("FEATURE_OFF")
			t.expect(server.request(player, "Battle.finish", { battleId = older.data.battleId, inputs = inputs }).err)
				.toBe("BATTLE_NOT_FOUND")
			local send = { battleId = newer.data.battleId, inputs = inputs }
			local answers = {}
			for i = 1, 2 do
				task.spawn(function()
					answers[i] = server.request(player, "Battle.finish", send)
				end)
			end
			server.waitFor("both answers", function()
				return answers[1] and answers[2]
			end)
			t.expect(answers[1].ok or answers[2].ok).toBe(true)
			t.expect(session.profile.wallet.GOLD).toBe(700)
			-- After a new visit the old battle is gone and the trial stays solved.
			server.leave(player)
			player = server.join(1)
			local sessions = server.require("Services/SessionService")
			server.waitFor("the save to load", function()
				return sessions.get(player)
			end)
			t.expect(server.request(player, "Battle.finish", send).err).toBe("BATTLE_NOT_FOUND")
			t.expect(sessions.get(player).profile.wallet.GOLD).toBe(700)
			t.expect(sessions.get(player).profile.trials.solved["t1-01"]).toBe(true)
		end)

		t.it("answers with why not: a later set, a wrong order, the switch", function()
			local server, player = start(true)
			t.expect(server.request(player, "Battle.begin", { stageId = "trial-t2-01-1234" }).err).toBe("TRIAL_LOCKED")
			t.expect(server.request(player, "Battle.begin", { stageId = "trial-t1-01-13" }).err).toBe("BAD_ARGS")
			server, player = start(false)
			t.expect(server.request(player, "Battle.begin", { stageId = "trial-t1-01-21" }).err).toBe("FEATURE_OFF")
		end)
	end)
end
