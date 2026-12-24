--!strict
-- The Margins on the real server scripts: the server's own ticket and replay decide,
-- a fight is paid once, and a run waits for a player who left.

local BattleSim = require("../../src/shared/BattleSim")
local FakeServer = require("../lib/FakeServer")
local Fixtures = require("../lib/MetaFixtures")
local Ftue = require("../../src/shared/Meta/Domains/Ftue")

local OPENS = Ftue.opensAt("MARGINS") :: string

local MODULES = {
	["Services/CommerceService"] = { start = function() end } :: any,
	["Services/PolicyGate"] = { start = function() end } :: any,
}

local function start(level: number?): (any, any, any)
	local cloud = FakeServer.cloud()
	local data: any = Fixtures.profile(Fixtures.ctx())
	data.ftue.step = "DONE"
	data.story.stars[OPENS] = 1
	for _, unit in data.roster do
		unit.level = level or 30
	end
	cloud.stores.Profiles = {
		["1"] = {
			Data = data,
			MetaData = { ProfileCreateTime = 0, SessionLoadCount = 1, MetaTags = {} },
			RobloxMetaData = {},
			UserIds = {},
			GlobalUpdates = { 0, {} },
		},
	}
	cloud.stores.LiveConfig = { config = { flags = { MARGINS = true } } }
	local server = FakeServer.new(cloud, { modules = table.clone(MODULES), startAt = Fixtures.NOW } :: any)
	server.boot()
	return server, server.join(1), nil
end

local function session(server: any, player: any): any
	local sessions = server.require("Services/SessionService")
	server.waitFor("the save to load", function()
		return sessions.get(player)
	end)
	return sessions.get(player)
end

-- What a device would send for this ticket: the moves Auto picks, or the worst.
local function play(ticket: any): ({ any }, any)
	local state = BattleSim.new(ticket.teamA, ticket.teamB, ticket.seed, ticket.options)
	local inputs = {}
	local _, awaiting = BattleSim.step(state)
	while state.phase ~= "ENDED" do
		local input = nil
		if awaiting then
			input = BattleSim.suggest(state, awaiting.unitId)
			table.insert(inputs, input)
		end
		_, awaiting = BattleSim.step(state, input)
	end
	return inputs, state
end

local function toFight(server: any, player: any): string
	assert(server.request(player, "Margins.start", { heat = 0 }).ok, "refused")
	assert(server.request(player, "Margins.pick", { at = 1 }).ok, "refused")
	assert(server.request(player, "Margins.move", { at = 1 }).ok, "refused")
	return "margin-1-1"
end

return function(t)
	t.describe("MarginService", function()
		t.it("pays a fight once, from its own replay, and keeps the HP it saw", function()
			local server, player = start()
			local live = session(server, player)
			local stageId = toFight(server, player)
			local begun = server.request(player, "Battle.begin", { stageId = stageId })
			t.expect(begun.err).toBe(nil)
			t.expect(begun.data.mode.kind).toBe("MARGIN")
			t.expect(#begun.data.options.boons.A <= 1).toBe(true)
			local inputs, state = play(begun.data)
			t.expect(state.winner).toBe("A")
			server.skew += 100
			local gold = live.profile.wallet.GOLD
			local send = { battleId = begun.data.battleId, inputs = inputs }
			local done = server.request(player, "Battle.finish", send)
			t.expect(done.err).toBe(nil)
			t.expect(done.data.won and done.data.pages).toBe(1)
			t.expect(live.profile.wallet.GOLD).toBe(gold + 250)
			t.expect(server.request(player, "Battle.finish", send)).toEqual(done)
			t.expect(live.profile.wallet.GOLD).toBe(gold + 250)
			t.expect(live.profile.margins.run.step).toBe("PICK")
			for i, id in state.sides.A do
				local unit = state.units[id]
				t.expect(live.profile.margins.run.hp[i] >= unit.hp / unit.maxHp * 1000 - 1).toBe(true)
			end
		end)

		t.it("has the same fight and the same boons after the player left and came back", function()
			local server, player = start()
			session(server, player)
			local stageId = toFight(server, player)
			local first = server.request(player, "Battle.begin", { stageId = stageId }).data
			server.leave(player)
			player = server.join(1)
			local live = session(server, player)
			t.expect(live.profile.margins.run.step).toBe("FIGHT")
			local second = server.request(player, "Battle.begin", { stageId = stageId }).data
			t.expect(second.seed).toBe(first.seed)
			t.expect(second.battleId ~= first.battleId).toBe(true)
			local inputs = play(second)
			server.skew += 100
			t.expect(server.request(player, "Battle.finish", { battleId = second.battleId, inputs = inputs }).ok)
				.toBe(true)
			local offer = table.clone(live.profile.margins.run.offer)
			server.leave(player)
			player = server.join(1)
			t.expect(session(server, player).profile.margins.run.offer).toEqual(offer)
		end)

		t.it("ends the run when the player walks out of a fight", function()
			local server, player = start()
			local live = session(server, player)
			local begun = server.request(player, "Battle.begin", { stageId = toFight(server, player) })
			t.expect(server.request(player, "Battle.begin", { stageId = "margin-9-9" }).err).toBe("MARGIN_STEP")
			server.request(player, "Battle.abandon", { battleId = begun.data.battleId })
			if live.profile.margins.run then
				t.expect(live.profile.margins.run.spare).toBe(true) -- its first boon was a Spare Page
			else
				t.expect(live.profile.margins.last.won).toBe(false)
			end
		end)
	end)
end
