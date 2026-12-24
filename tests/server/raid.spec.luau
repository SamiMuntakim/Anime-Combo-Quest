--!strict
-- Raids on the real server scripts: parties, the shared boss, lost connections,
-- payment, and people who try things.

local Ftue = require("../../src/shared/Meta/Domains/Ftue")
local task = require("@lune/task")

local Autoplay = require("../lib/Autoplay")
local FakeServer = require("../lib/FakeServer")
local Fixtures = require("../lib/MetaFixtures")
local Ledger = require("../../src/shared/Meta/Ledger")
local Raids = require("../../src/shared/Data/Raids")

local OPENS = Ftue.opensAt("RAIDS") :: string -- the stage that opens them

local MODULES = {
	["Services/CommerceService"] = { start = function() end } :: any,
	["Services/PolicyGate"] = { start = function() end } :: any,
}

local function start(cloud: any, off: boolean?): any
	cloud.stores.LiveConfig = { config = { flags = { RAIDS = not off } } }
	local server = FakeServer.new(cloud, { modules = table.clone(MODULES), startAt = Fixtures.NOW })
	server.boot()
	server.sessions = server.require("Services/SessionService")
	return server
end

-- Someone who has beaten chapter 2, with eight units and a save nobody holds.
local function seed(cloud: any, userId: number, level: number?, edit: ((any) -> ())?)
	local ctx = Fixtures.ctx()
	local data: any = Fixtures.profile(ctx)
	data.ftue.step = "DONE"
	data.story.stars[OPENS] = 1
	for _, id in { "gale_ronin", "flame_fist", "venom_shade", "lotus_sage" } do
		Ledger.addUnit(data, ctx, id, "summon")
	end
	for _, unit in data.roster do
		unit.level = level or 25
	end
	if edit then
		edit(data)
	end
	cloud.stores.Profiles = cloud.stores.Profiles or {}
	cloud.stores.Profiles[tostring(userId)] = {
		Data = data,
		MetaData = { ProfileCreateTime = 0, SessionLoadCount = 1, MetaTags = {} },
		RobloxMetaData = {},
		UserIds = {},
		GlobalUpdates = { 0, {} },
	}
end

local function enter(server: any, userId: number): any
	local player = server.join(userId)
	server.waitFor("the save to load", function()
		return server.sessions.get(player)
	end)
	server.request(player, "Session.hello", {})
	return player
end

local function profile(server: any, player: any): any
	return server.sessions.get(player).profile
end

-- The raids as this player's client knows them.
local function live(player: any): any
	for i = #player.messages, 1, -1 do
		if player.messages[i].raid then
			return player.messages[i].raid
		end
	end
	return { lobbies = {} }
end

local function ask(server: any, player: any, name: string, args: any?): string?
	server.skew += 3 -- the rate limits have their own tests
	return server.request(player, name, args or {}).err
end

local function begin(server: any, player: any, stageId: string): any
	server.skew += 3
	return server.request(player, "Battle.begin", { stageId = stageId })
end

local function finish(server: any, player: any, ticket: any): any
	server.skew += 20
	return server.request(player, "Battle.finish", { battleId = ticket.battleId, inputs = Autoplay(ticket) })
end

-- Lets the server's own loop run for a while.
local function pass(server: any, seconds: number)
	server.skew += seconds
	task.wait(0.05)
end

local function worked(code: string?)
	assert(code == nil, code)
end

-- A party in its fight. The first player opened it.
local function party(server: any, players: { any }, difficulty: string)
	worked(ask(server, players[1], "Raid.create", { difficulty = difficulty }))
	for i = 2, #players do
		local raidId = live(players[i]).lobbies[1].id
		worked(ask(server, players[i], "Raid.join", { raidId = raidId }))
		worked(ask(server, players[i], "Raid.ready"))
	end
	worked(ask(server, players[1], "Raid.start"))
end

return function(t)
	t.describe("RaidService", function()
		t.it("lets friends take down one boss together, and pays everyone once", function()
			local cloud = FakeServer.cloud()
			seed(cloud, 1, 30)
			seed(cloud, 2, 30)
			seed(cloud, 3, 1) -- a new friend
			local server = start(cloud)
			local a, b, c = enter(server, 1), enter(server, 2), enter(server, 3)
			party(server, { a, b, c }, "NORMAL")
			local room = live(c).room
			t.expect(room.phase).toBe("FIGHT")
			t.expect(room.max).toBe(Raids.pool(Raids.bosses[room.boss], Raids.difficulties.NORMAL, 3))
			t.expect(#room.members).toBe(3)

			local first = begin(server, c, "raid-1")
			t.expect(first.err).toBe(nil)
			local dealt = finish(server, c, first.data).data.damage
			t.expect(dealt > 0).toBe(true)
			t.expect(live(a).room.hp).toBe(room.max - dealt)
			t.expect(live(a).room.members[3].damage).toBe(dealt)
			t.expect(begin(server, c, "raid-1").err).toBe("EMPTY_TEAM") -- those units have fought

			for round = 1, 2 do
				for _, player in { a, b } do
					local begun = begin(server, player, if round == 1 then "raid-1" else "raid-0")
					if begun.ok then
						t.expect(finish(server, player, begun.data).err).toBe(nil)
					end
				end
			end
			t.expect(live(a).room.phase).toBe("OVER")
			t.expect(live(a).room.won).toBe(true)
			t.expect(begin(server, c, "raid-0").err).toBe("RAID_OVER")
			server.waitFor("everyone's reward", function()
				return live(a).room.reward and live(b).room.reward and live(c).room.reward
			end)
			t.expect(live(c).room.reward.tier).toBe("HELPER")
			local gold = {}
			for i, player in { a, b, c } do
				local p = profile(server, player)
				gold[i] = p.wallet.GOLD
				t.expect(p.raid.done).toBe(1)
				t.expect(p.counters.life.values.RAIDS_TOGETHER).toBe(1)
			end
			t.expect(gold[3] > 0).toBe(true)
			pass(server, 30)
			for i, player in { a, b, c } do
				t.expect(profile(server, player).wallet.GOLD).toBe(gold[i])
			end
			t.expect(ask(server, a, "Raid.leave")).toBe(nil)
			t.expect(live(a).room).toBe(nil)
			t.expect(#server.warnings).toBe(0)
		end)

		t.it("keeps a battle through a lost connection, and costs nobody their turn", function()
			local cloud = FakeServer.cloud()
			seed(cloud, 1)
			seed(cloud, 2)
			local server = start(cloud)
			local a, b = enter(server, 1), enter(server, 2)
			party(server, { a, b }, "EXTREME")
			local begun = begin(server, b, "raid-1")
			server.leave(b)
			server.waitFor("the others to see it", function()
				return not live(a).room.members[2].here
			end)
			b = enter(server, 2)
			server.waitFor("the raid to come back", function()
				return live(b).room and live(b).room.members[2].here
			end)
			t.expect(live(b).room.battle).toBe("raid-1")
			local again = begin(server, b, "raid-0")
			t.expect(again.data).toEqual(begun.data) -- the same battle, not a new try
			t.expect(finish(server, b, again.data).data.counted).toBe(true)
			t.expect(live(a).room.members[2].battles).toBe(1)
		end)

		t.it("pays someone who left before the end, wherever they play next", function()
			local cloud = FakeServer.cloud()
			seed(cloud, 1)
			seed(cloud, 2)
			local server, other = start(cloud), start(cloud)
			local a, b = enter(server, 1), enter(server, 2)
			party(server, { a, b }, "EXTREME")
			finish(server, b, begin(server, b, "raid-1").data)
			server.leave(b)
			t.expect(ask(server, a, "Raid.done")).toBe(nil)
			t.expect(live(a).room.phase).toBe("OVER")
			t.expect(live(a).room.won).toBe(false)
			pass(server, 20)
			b = enter(other, 2)
			other.waitFor("the message", function()
				return profile(other, b).raid.done == 1
			end)
			local gold = profile(other, b).wallet.GOLD
			t.expect(gold > 0).toBe(true)
			t.expect(profile(server, a).raid.done).toBe(0) -- never fought, so nothing was used
			pass(other, 60)
			t.expect(profile(other, b).wallet.GOLD).toBe(gold)
		end)

		t.it("costs nothing when the server closes in the middle", function()
			local cloud = FakeServer.cloud()
			seed(cloud, 1)
			local server = start(cloud)
			local a = enter(server, 1)
			party(server, { a }, "EXTREME")
			finish(server, a, begin(server, a, "raid-1").data)
			server.leave(a)
			local other = start(cloud)
			a = enter(other, 1)
			t.expect(profile(other, a).raid.done).toBe(0)
			t.expect(ask(other, a, "Raid.create", { difficulty = "NORMAL" })).toBe(nil)
		end)

		t.it("ends on time, but lets a battle that is going on finish", function()
			local cloud = FakeServer.cloud()
			seed(cloud, 1)
			local server = start(cloud)
			local a = enter(server, 1)
			party(server, { a }, "EXTREME")
			local begun = begin(server, a, "raid-1")
			server.skew += Raids.SECONDS
			pass(server, 2)
			t.expect(live(a).room.phase).toBe("FIGHT")
			local done = finish(server, a, begun.data)
			t.expect(done.data.counted).toBe(true)
			t.expect(live(a).room.phase).toBe("OVER")
			server.waitFor("the reward", function()
				return live(a).room.reward
			end)
			server.skew += Raids.KEEP + 1
			server.waitFor("the server to forget it", function()
				return live(a).room == nil
			end)
		end)

		t.it("runs the lobby by the rules", function()
			local cloud = FakeServer.cloud()
			for userId = 1, 6 do
				seed(cloud, userId, nil, function(data)
					data.story.stars[OPENS] = if userId == 6 then nil else 1
				end)
			end
			local server = start(cloud)
			local people = {}
			for userId = 1, 6 do
				people[userId] = enter(server, userId)
			end
			local host, second = people[1], people[2]
			t.expect(ask(server, people[6], "Raid.create", { difficulty = "NORMAL" })).toBe("RAID_LOCKED")
			t.expect(ask(server, host, "Raid.create", { difficulty = "IMPOSSIBLE" })).toBe("BAD_ARGS")
			t.expect(ask(server, host, "Raid.create", { difficulty = "NORMAL" })).toBe(nil)
			t.expect(ask(server, host, "Raid.create", { difficulty = "NORMAL" })).toBe("IN_A_RAID")
			local raid = { raidId = live(second).lobbies[1].id }
			t.expect(live(people[6]).lobbies[1]).toBe(nil) -- not open to them, so they don't hear of it
			for i = 2, 4 do
				t.expect(ask(server, people[i], "Raid.join", raid)).toBe(nil)
			end
			t.expect(ask(server, people[5], "Raid.join", raid)).toBe("RAID_FULL")
			t.expect(ask(server, people[5], "Raid.join", { raidId = "nope" })).toBe("RAID_GONE")
			t.expect(ask(server, second, "Raid.start")).toBe("NOT_HOST")
			t.expect(ask(server, second, "Raid.kick", { userId = 3 })).toBe("NOT_HOST")
			t.expect(ask(server, host, "Raid.start")).toBe("NOT_ALL_READY")
			t.expect(begin(server, host, "raid-1").err).toBe("RAID_OVER")
			t.expect(ask(server, host, "Raid.kick", { userId = 3 })).toBe(nil)
			t.expect(live(people[3]).room).toBe(nil)
			t.expect(ask(server, people[3], "Raid.join", raid)).toBe("RAID_GONE") -- not back in
			t.expect(ask(server, second, "Raid.cheer", { emote = "rude words" })).toBe("BAD_ARGS")
			t.expect(ask(server, second, "Raid.cheer", { emote = "FIRE" })).toBe(nil)
			local news = live(host).room.news
			t.expect(news[#news].kind).toBe("CHEER")
			server.leave(host) -- the next one takes over
			server.waitFor("a new host", function()
				return live(second).room.host == 2
			end)
			t.expect(ask(server, people[4], "Raid.ready")).toBe(nil)
			t.expect(ask(server, second, "Raid.start")).toBe(nil)
			t.expect(#live(people[5]).lobbies).toBe(0)
		end)

		t.it("doesn't pay for battles that weren't fought", function()
			local cloud = FakeServer.cloud()
			seed(cloud, 1)
			local server = start(cloud)
			local a = enter(server, 1)
			t.expect(begin(server, a, "raid-1").err).toBe("RAID_GONE")
			party(server, { a }, "EXTREME")
			local begun = begin(server, a, "raid-1")
			local claim = { battleId = begun.data.battleId, inputs = Autoplay(begun.data) }
			server.skew -= 1000
			t.expect(server.request(a, "Battle.finish", claim).err).toBe("TOO_FAST")
			server.skew += 1000
			table.remove(claim.inputs)
			server.skew += 10
			t.expect(server.request(a, "Battle.finish", claim).err).toBe("MISSING_INPUT")
			t.expect(live(a).room.hp).toBe(live(a).room.max)
			-- Walking out uses the units up and deals nothing.
			t.expect(ask(server, a, "Battle.abandon", { battleId = begun.data.battleId })).toBe(nil)
			t.expect(finish(server, a, begun.data).err).toBe("BATTLE_NOT_FOUND")
			t.expect(begin(server, a, "raid-1").err).toBe("EMPTY_TEAM")
			t.expect(ask(server, a, "Raid.done")).toBe(nil)
			pass(server, 10)
			t.expect(profile(server, a).raid.done).toBe(0)
			t.expect(server.request(a, "Raid.settle", { raidId = "x" }).err).toBe("UNKNOWN_ACTION")
		end)

		t.it("lets only players far enough open Ultra, and anyone in a party join it", function()
			local cloud = FakeServer.cloud()
			seed(cloud, 1)
			seed(cloud, 2, nil, function(data)
				data.story.stars[Ftue.opensAt("RAID_ULTRA") :: string] = 1
			end)
			local server = start(cloud)
			local a, b = enter(server, 1), enter(server, 2)
			t.expect(ask(server, a, "Raid.create", { difficulty = "ULTRA" })).toBe("RAID_ULTRA_LOCKED")
			t.expect(ask(server, b, "Raid.create", { difficulty = "ULTRA" })).toBe(nil)
			t.expect(ask(server, a, "Raid.join", { raidId = live(a).lobbies[1].id })).toBe(nil)
		end)

		t.it("is closed when the flag is off", function()
			local cloud = FakeServer.cloud()
			seed(cloud, 1)
			local server = start(cloud, true)
			local a = enter(server, 1)
			t.expect(ask(server, a, "Raid.create", { difficulty = "NORMAL" })).toBe("FEATURE_OFF")
			pass(server, 3)
			for _, message in a.messages do
				t.expect(message.raid).toBe(nil)
			end
		end)
	end)
end
