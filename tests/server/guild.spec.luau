--!strict
-- Guilds on the real server scripts: two servers, DataStores that fail, and the record
-- all of them write to.

local Autoplay = require("../lib/Autoplay")
local Calendar = require("../../src/shared/Meta/Calendar")
local Data = require("../../src/shared/Data/Guilds")
local FakeServer = require("../lib/FakeServer")
local Fixtures = require("../lib/MetaFixtures")
local Ftue = require("../../src/shared/Meta/Domains/Ftue")

local OPENS = Ftue.opensAt("GUILDS") :: string
local WEEK = tostring(Calendar.week(Fixtures.NOW))
local MODULES = {
	["Services/CommerceService"] = { start = function() end } :: any,
	["Services/PolicyGate"] = { start = function() end } :: any,
}

local function start(cloud: any): any
	local server = FakeServer.new(cloud, { modules = table.clone(MODULES), startAt = Fixtures.NOW })
	server.boot()
	server.sessions = server.require("Services/SessionService")
	return server
end

local function seed(cloud: any, userId: number, edit: ((any) -> ())?)
	local data: any = Fixtures.profile(Fixtures.ctx(), { GOLD = 20000 })
	data.ftue.step = "DONE"
	data.story.stars[OPENS] = 1
	for _, unit in data.roster do
		unit.level = 12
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
	return player
end

local function guildOf(server: any, player: any): any
	return server.sessions.get(player).profile.guild
end

local function recordOf(cloud: any, id: string): any
	return (cloud.stores.Guilds or {})[id]
end

local function make(server: any, player: any, door: string?): string
	local made =
		server.request(player, "Guild.create", { name = "Paper Cranes", emblem = "star", door = door or "OPEN" })
	assert(made.ok, made.err)
	return guildOf(server, player).id
end

return function(t)
	t.describe("GuildService", function()
		t.it("makes a guild that others find and join, on any server", function()
			local cloud = FakeServer.cloud()
			for userId = 1, 3 do
				seed(cloud, userId)
			end
			local a, b = start(cloud), start(cloud)
			local one, two, three = enter(a, 1), enter(b, 2), enter(b, 3)
			for name, code in { ["No!"] = "NAME_BAD", ["Badword"] = "NAME_REFUSED" } do
				local no = a.request(one, "Guild.create", { name = name, emblem = "star", door = "OPEN" })
				t.expect(no.err).toBe(code)
			end
			local id = make(a, one)
			t.expect(a.sessions.get(one).profile.wallet.GOLD).toBe(20000 - Data.COST)
			t.expect(b.request(two, "Guild.create", { name = "PAPER cranes", emblem = "star", door = "OPEN" }).err)
				.toBe("NAME_TAKEN")
			b.waitFor("the list", function()
				return next(cloud.maps["Guilds:open"] or {})
			end)
			t.expect(b.request(two, "Guild.browse", { query = "" }).data.cards[1].id).toBe(id)
			t.expect(b.request(two, "Guild.browse", { query = "paper cranes" }).data.cards[1].name).toBe("Paper Cranes")
			t.expect(#b.request(two, "Guild.browse", { query = "nobody here" }).data.cards).toBe(0)
			t.expect(b.request(two, "Guild.join", { guildId = id }).data).toEqual({ joined = true })
			t.expect(b.request(two, "Guild.join", { guildId = id }).err).toBe("IN_A_GUILD")
			t.expect(b.request(three, "Guild.join", { guildId = "nope" }).err).toBe("GUILD_GONE")
			t.expect(guildOf(b, three).asked).toBe("")
			local members = recordOf(cloud, id).members
			t.expect(members["1"] ~= nil and members["2"] ~= nil).toBe(true)
			t.expect(recordOf(cloud, id).leader).toBe("1")
			t.expect(table.concat(a.warnings, "\n") .. table.concat(b.warnings, "\n")).toBe("")
		end)

		t.it("lets the leader answer someone on another server, and send them away", function()
			local cloud = FakeServer.cloud()
			seed(cloud, 1)
			seed(cloud, 2)
			local a, b = start(cloud), start(cloud)
			local one, two = enter(a, 1), enter(b, 2)
			local id = make(a, one, "ASK")
			t.expect(b.request(two, "Guild.join", { guildId = id }).data).toEqual({ joined = false })
			t.expect(guildOf(b, two).asked).toBe(id)
			t.expect(b.request(two, "Guild.answer", { userId = 2, answer = "YES" }).err).toBe("NO_GUILD")
			t.expect(a.request(one, "Guild.answer", { userId = 2, answer = "YES" }).ok).toBe(true)
			b.waitFor("the other server to notice", function()
				return guildOf(b, two).id == id
			end)
			t.expect(a.request(one, "Guild.officer", { userId = 2 }).ok).toBe(true)
			t.expect(b.request(two, "Guild.remove", { userId = 1 }).err).toBe("NOT_ALLOWED")
			-- Sent away while they are playing elsewhere: paid, and free to join another.
			local p = b.sessions.get(two).profile
			p.guild.weeks[WEEK] = { points = Data.CHEST[1].need, damage = 0, attacks = 0 }
			b.waitFor("the points to be saved", function()
				local rows = recordOf(cloud, id).weeks[WEEK]
				return rows and rows["2"] and rows["2"].points == Data.CHEST[1].need
			end)
			local gold = p.wallet.GOLD
			t.expect(a.request(one, "Guild.remove", { userId = 2 }).ok).toBe(true)
			b.waitFor("them to be out", function()
				return guildOf(b, two).id == ""
			end)
			t.expect(b.sessions.get(two).profile.wallet.GOLD - gold).toBe(1000)
			t.expect(guildOf(b, two).leftAt).toBe(0)
		end)

		t.it("adds up what members on two servers do, and never twice", function()
			local cloud = FakeServer.cloud()
			seed(cloud, 1)
			seed(cloud, 2)
			local a, b = start(cloud), start(cloud)
			local one, two = enter(a, 1), enter(b, 2)
			local id = make(a, one)
			assert(b.request(two, "Guild.join", { guildId = id }).ok)
			local damage = 0
			for _, side in { { a, one }, { b, two } } do
				local server: any, player = side[1], side[2]
				local begun = server.request(player, "Battle.begin", { stageId = "guild-boss" })
				t.expect(begun.err).toBe(nil)
				server.skew += 100
				local args = { battleId = begun.data.battleId, inputs = Autoplay(begun.data) }
				local done = server.request(player, "Battle.finish", args)
				t.expect(done.err).toBe(nil)
				t.expect(server.request(player, "Battle.finish", args).data.damage).toBe(done.data.damage)
				damage += done.data.damage
				t.expect(server.request(player, "Battle.begin", { stageId = "guild-boss" }).err).toBe("GUILD_ATTACKED")
			end
			a.leave(one) -- writes at once
			a.waitFor("the save", function()
				return recordOf(cloud, id).weeks[WEEK]
			end)
			b.leave(two)
			b.waitFor("both", function()
				local rows = recordOf(cloud, id).weeks[WEEK]
				return rows["1"] and rows["2"] and rows["1"].damage + rows["2"].damage == damage
			end)
			t.expect(recordOf(cloud, id).weeks[WEEK]["1"].attacks).toBe(1)
		end)

		t.it("hands a guild on when the leader leaves, and closes it after the last one", function()
			local cloud = FakeServer.cloud()
			seed(cloud, 1)
			seed(cloud, 2)
			local a = start(cloud)
			local one, two = enter(a, 1), enter(a, 2)
			local id = make(a, one)
			assert(a.request(two, "Guild.join", { guildId = id }).ok)
			t.expect(a.request(one, "Guild.leave", {}).ok).toBe(true)
			t.expect(recordOf(cloud, id).leader).toBe("2")
			t.expect(a.request(one, "Guild.join", { guildId = id }).err).toBe("GUILD_COOLDOWN")
			t.expect(a.request(two, "Guild.leave", {}).ok).toBe(true)
			t.expect(recordOf(cloud, id)).toBe(nil)
			t.expect(next(cloud.stores.GuildNames)).toBe(nil) -- the name is free again
		end)

		t.it("finishes a join that a crash cut off, and survives a DataStore that is down", function()
			local cloud = FakeServer.cloud()
			seed(cloud, 1)
			local a = start(cloud)
			local one = enter(a, 1)
			local id = make(a, one)
			-- In the record, but the server went down before the save said so.
			recordOf(cloud, id).members["2"] = {
				who = { name = "Player 2", unit = "yellow_flash" },
				officer = false,
				since = 0,
				seenAt = Fixtures.NOW,
			}
			seed(cloud, 2, function(data)
				data.guild.asked = id
			end)
			local two = enter(a, 2)
			a.waitFor("them to be in", function()
				return guildOf(a, two).id == id
			end)
			seed(cloud, 3)
			local three = enter(a, 3)
			cloud.failing = true
			t.expect(a.request(three, "Guild.join", { guildId = id }).err).toBe("GUILD_OFFLINE")
			t.expect(a.request(two, "Guild.leave", {}).err).toBe("GUILD_OFFLINE")
			t.expect(guildOf(a, two).id).toBe(id) -- nothing is half done
			cloud.failing = false
			t.expect(a.request(three, "Guild.join", { guildId = id }).data.joined).toBe(true)
		end)
	end)

	t.describe("GuildBook", function()
		local Book = FakeServer.new(FakeServer.cloud()).require("Lib/GuildBook")
		local NOW = Fixtures.NOW
		local function who(n: number): any
			return { name = `Player {n}`, unit = "yellow_flash" }
		end
		local function guild(size: number): any
			local record = Book.new("g1", "Paper Cranes", "star", "OPEN", 1, who(1), NOW)
			for n = 2, size do
				assert(Book.join(record, n, who(n), NOW) == nil)
			end
			return record
		end

		t.it("takes twenty, and three officers", function()
			local record = guild(Data.SIZE)
			t.expect(Book.join(record, 99, who(99), NOW)).toBe("GUILD_FULL")
			for n = 2, 1 + Data.OFFICERS do
				t.expect(Book.officer(record, 1, n)).toBe(nil)
			end
			t.expect(Book.officer(record, 1, 10)).toBe("OFFICERS_FULL")
			t.expect(Book.officer(record, 2, 10)).toBe("NOT_ALLOWED")
			t.expect(Book.remove(record, 2, 3)).toBe("NOT_ALLOWED") -- another officer
			t.expect(Book.remove(record, 2, 10)).toBe(nil)
			t.expect(Book.lead(record, 1, 2)).toBe(nil)
			t.expect(record.leader).toBe("2")
			t.expect(record.members["1"].officer).toBe(true)
		end)

		t.it("keeps the bigger number, so nothing counts twice", function()
			local record = guild(2)
			local work = { [WEEK] = { points = 50, damage = 900, attacks = 1 } }
			Book.work(record, 2, who(2), work, NOW)
			Book.work(record, 2, who(2), work, NOW)
			Book.work(record, 2, who(2), { [WEEK] = { points = 20, damage = 0, attacks = 0 } }, NOW) -- late
			t.expect(Book.progress(record)).toEqual({
				weeks = { { week = Calendar.week(NOW), points = 50, damage = 900 } },
				total = 50,
			})
			Book.leave(record, 2) -- what they did stays
			t.expect(Book.progress(record).weeks[1].damage).toBe(900)
			t.expect(Book.weeksOf(record, 2)[WEEK].points).toBe(50)
			Book.roll(record, NOW + 14 * 86400)
			t.expect(next(record.weeks)).toBe(nil)
			t.expect(record.total).toBe(50)
		end)

		t.it("finds a new leader when the old one stays away", function()
			local record = guild(4)
			Book.officer(record, 1, 4)
			local later = NOW + Data.LEADER_AWAY + 5
			Book.roll(record, later)
			t.expect(record.leader).toBe("1") -- nobody else has been here either
			Book.work(
				record,
				3,
				who(3),
				{ [tostring(Calendar.week(later))] = { points = 90, damage = 0, attacks = 0 } },
				later
			)
			Book.work(record, 4, who(4), {}, later)
			Book.roll(record, later)
			t.expect(record.leader).toBe("4") -- officers first
		end)

		t.it("shows requests to those who may answer, and opens emblems with levels", function()
			local record = guild(2)
			t.expect(Book.edit(record, 2, "blade", "ASK")).toBe("NOT_ALLOWED")
			t.expect(Book.edit(record, 1, "crown", "ASK")).toBe("EMBLEM_LOCKED")
			t.expect(Book.edit(record, 1, "blade", "ASK")).toBe(nil)
			t.expect(Book.join(record, 7, who(7), NOW)).toBe(nil)
			t.expect(#Book.view(record, 1, "Paper Cranes", NOW).requests).toBe(1)
			t.expect(#Book.view(record, 2, "Paper Cranes", NOW).requests).toBe(0)
			t.expect(Book.answer(record, 1, 7, false, NOW)).toBe(nil)
			t.expect(Book.answer(record, 1, 7, true, NOW)).toBe("REQUEST_GONE")
			record.total = Data.LEVELS[5]
			t.expect(Book.edit(record, 1, "crown", "OPEN")).toBe(nil)
		end)
	end)
end
