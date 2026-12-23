--!strict
-- The Arena on the real server scripts: two servers, two players, DataStores,
-- crashes, and the mode registry in BattleService.

local Autoplay = require("../lib/Autoplay")
local Calendar = require("../../src/shared/Meta/Calendar")
local Data = require("../../src/shared/Data/Arena")
local FakeServer = require("../lib/FakeServer")
local Fixtures = require("../lib/MetaFixtures")
local Ftue = require("../../src/shared/Meta/Domains/Ftue")

local OPENS = Ftue.opensAt("ARENA") :: string -- the stage that opens them

local MODULES = {
	["Services/CommerceService"] = { start = function() end } :: any,
	["Services/PolicyGate"] = { start = function() end } :: any,
}

local function start(cloud: any, options: any?): any
	local opts = options or {}
	opts.modules = table.clone(MODULES)
	opts.startAt = opts.startAt or Fixtures.NOW
	cloud.stores.LiveConfig = { config = { flags = { ARENA = true } } }
	local server = FakeServer.new(cloud, opts)
	server.boot()
	server.sessions = server.require("Services/SessionService")
	return server
end

-- A player who has beaten chapter 1, with a save nobody holds.
local function seed(cloud: any, userId: number, edit: ((any) -> ())?)
	local data: any = Fixtures.profile(Fixtures.ctx(), { GOLD = 500 })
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

local function entryOf(cloud: any, userId: number): any
	return (cloud.stores.ArenaPlayers or {})[tostring(userId)]
end

local function published(server: any, cloud: any, userId: number)
	server.waitFor("the defence to be saved", function()
		local entry = entryOf(cloud, userId)
		return entry and entry.card
	end)
	server.waitFor("the index", function()
		return cloud.stores.ArenaIndex and next(cloud.stores.ArenaIndex)
	end)
end

-- Plays a ticket on Auto and sends it in.
local function finish(server: any, player: any, ticket: any): any
	server.skew += 100
	return server.request(player, "Battle.finish", { battleId = ticket.battleId, inputs = Autoplay(ticket) })
end

return function(t)
	t.describe("ArenaService", function()
		t.it("lets a player attack someone who is offline, and tells them later", function()
			local cloud = FakeServer.cloud()
			seed(cloud, 1)
			seed(cloud, 2, function(data)
				data.arena.defence = { "crimson_crow", "yellow_flash", "orange_fox_ninja" }
			end)
			local a, b = start(cloud), start(cloud)
			local defender = enter(b, 2)
			published(b, cloud, 2)
			b.leave(defender)

			local attacker = enter(a, 1)
			local profile = a.sessions.get(attacker).profile
			published(a, cloud, 1)
			t.expect(a.request(attacker, "Arena.find", {}).err).toBe(nil)
			local slot = 0
			for i, rival in profile.arena.opponents do
				t.expect(rival.userId == 1).toBe(false)
				if rival.userId == 2 then
					slot = i
					t.expect(#rival.team).toBe(3)
					t.expect(rival.name).toBe("Player 2")
				end
			end
			assert(slot > 0, "the other player wasn't offered")

			local begun = a.request(attacker, "Battle.begin", { stageId = `arena-{slot}` })
			t.expect(begun.err).toBe(nil)
			t.expect(#begun.data.teamB).toBe(3)
			t.expect(begun.data.mode.name).toBe("Player 2")
			a.skew -= 1000
			local early = { battleId = begun.data.battleId, inputs = Autoplay(begun.data) }
			t.expect(a.request(attacker, "Battle.finish", early).err).toBe("TOO_FAST")
			a.skew += 1000
			local done = finish(a, attacker, begun.data)
			t.expect(done.err).toBe(nil)
			t.expect(done.data.change ~= 0).toBe(true)
			t.expect(profile.arena.rating).toBe(1000 + done.data.change)
			local gold = profile.wallet.GOLD
			t.expect(finish(a, attacker, begun.data)).toEqual(done) -- asked again: same answer, no second pay
			t.expect(profile.wallet.GOLD).toBe(gold)

			a.waitFor("the defender's entry", function()
				return entryOf(cloud, 2).count == 1
			end)
			local back = enter(b, 2)
			local theirs = b.sessions.get(back).profile.arena
			b.waitFor("the news", function()
				return #theirs.history == 1 or b.sessions.get(back).profile.arena.unseen == 1
			end)
			theirs = b.sessions.get(back).profile.arena
			local record = theirs.history[1]
			t.expect(record.attack).toBe(false)
			t.expect(record.won).toBe(not done.data.won)
			t.expect(record.rival.userId).toBe(1)
			t.expect(theirs.rating).toBe(1000 + (if record.won then Data.DEFENCE_WIN else -Data.DEFENCE_LOSS))

			-- Revenge meets the attacker's defence, not the team that attacked.
			if not record.won then
				local revenge = b.request(back, "Battle.begin", { stageId = `arena-revenge-{record.id}` })
				t.expect(revenge.err).toBe(nil)
				t.expect(revenge.data.mode.kind).toBe("REVENGE")
				t.expect(#revenge.data.teamB).toBe(4)
			end
			t.expect(table.concat(a.warnings, "\n") .. table.concat(b.warnings, "\n")).toBe("")
			a.close()
			b.close()
		end)

		t.it("gives the same battle back after a crash, and counts leaving as a defeat", function()
			local cloud = FakeServer.cloud()
			seed(cloud, 1)
			local a = start(cloud)
			local player = enter(a, 1)
			t.expect(a.request(player, "Arena.find", {}).ok).toBe(true)
			local ticket = a.request(player, "Battle.begin", { stageId = "arena-2" }).data
			t.expect(a.sessions.confirmSaved(player, function(p)
				return p.arena.battle ~= nil
			end)).toBe(true)
			a.crash()
			cloud.topics = {}

			local b = start(cloud)
			player = enter(b, 1)
			local profile = b.sessions.get(player).profile
			t.expect(profile.arena.tickets).toBe(Data.TICKETS - 1)
			t.expect(b.request(player, "Battle.finish", { battleId = ticket.battleId, inputs = {} }).err)
				.toBe("BATTLE_NOT_FOUND")
			local again = b.request(player, "Battle.begin", { stageId = "arena-2" }).data
			t.expect(again.battleId).toBe(ticket.battleId)
			t.expect(again.teamB).toEqual(ticket.teamB)
			t.expect(again.seed).toBe(ticket.seed)
			t.expect(b.sessions.get(player).profile.arena.tickets).toBe(Data.TICKETS - 1)

			b.request(player, "Battle.abandon", { battleId = again.battleId })
			local arena = b.sessions.get(player).profile.arena
			t.expect(arena.battle).toBe(nil)
			t.expect(arena.losses).toBe(1)
			t.expect(arena.rating).toBe(1000 - again.mode.loss)
			b.request(player, "Battle.abandon", { battleId = again.battleId })
			t.expect(b.sessions.get(player).profile.arena.losses).toBe(1)
			b.close()
		end)

		t.it("works for user ids with ten digits, also side by side in different lists", function()
			local cloud = FakeServer.cloud()
			local server = start(cloud)
			for i = 0, 4 do
				seed(cloud, 7654321098 + i)
			end
			for i = 1, 4 do
				enter(server, 7654321098 + i)
				server.waitFor("the defence", function()
					return entryOf(cloud, 7654321098 + i)
				end)
			end
			server.waitFor("the index", function()
				local cards = 0
				for _, list in cloud.stores.ArenaIndex or {} do
					cards += #list
				end
				return cards == 4
			end)
			local player = enter(server, 7654321098)
			t.expect(server.request(player, "Arena.find", {}).err).toBe(nil)
			local people = 0
			for _, rival in server.sessions.get(player).profile.arena.opponents do
				people += if rival.userId > 0 then 1 else 0
			end
			t.expect(people > 1).toBe(true)
			t.expect(server.request(player, "Battle.begin", { stageId = "arena-2" }).ok).toBe(true)
			server.close()
		end)

		t.it("ends a battle that is started over and over, and refuses rivals for a weaker team", function()
			local cloud = FakeServer.cloud()
			seed(cloud, 1)
			local server = start(cloud)
			local player = enter(server, 1)
			local function begin(): any
				server.skew += 5
				return server.request(player, "Battle.begin", { stageId = "arena-2" })
			end
			local function arena(): any
				return server.sessions.get(player).profile.arena
			end
			server.sessions.get(player).profile.teams.presets[1].slots = { "crimson_crow", "", "", "" }
			server.request(player, "Arena.find", {})
			server.sessions.get(player).profile.teams.presets[1].slots = table.clone(Fixtures.TEAM)
			local matched = arena().matched
			t.expect(begin().err).toBe("RIVALS_OLD")
			t.expect(arena().matched > matched).toBe(true) -- new ones are already there
			t.expect(begin().ok).toBe(true)
			t.expect(begin().ok).toBe(true)
			t.expect(begin().err).toBe("BATTLE_SPENT")
			t.expect(arena().losses).toBe(1)
			server.close()
		end)

		t.it("hands the ticket back if the server crashed before saving", function()
			local cloud = FakeServer.cloud()
			seed(cloud, 1)
			local a = start(cloud)
			local player = enter(a, 1)
			t.expect(a.request(player, "Arena.find", {}).ok).toBe(true)
			t.expect(a.request(player, "Battle.begin", { stageId = "arena-1" }).ok).toBe(true)
			a.crash()
			cloud.topics = {}
			local b = start(cloud)
			local arena = b.sessions.get(enter(b, 1)).profile.arena
			t.expect(arena.battle).toBe(nil)
			t.expect(arena.tickets).toBe(Data.TICKETS)
			b.close()
		end)

		t.it("works without DataStores, against training rivals", function()
			local cloud = FakeServer.cloud()
			local server = start(cloud, { studio = true, apiAccess = false })
			local player = enter(server, 1)
			server.request(player, "Session.hello")
			local profile = server.sessions.get(player).profile
			profile.ftue.step = "DONE"
			profile.story.stars[OPENS] = 1
			for i, id in Fixtures.TEAM do
				profile.roster[id] = { level = 5, awakening = 0, grade = 0, obtainedAt = 0 }
				profile.teams.presets[1].slots[i] = id
			end
			t.expect(server.request(player, "Arena.find", {}).err).toBe(nil)
			local ticket = server.request(player, "Battle.begin", { stageId = "arena-1" }).data
			t.expect(finish(server, player, ticket).err).toBe(nil)
			server.close()
		end)

		t.it("lets two players spar for nothing", function()
			local cloud = FakeServer.cloud()
			seed(cloud, 1)
			seed(cloud, 2)
			local server = start(cloud)
			local player, other = enter(server, 1), enter(server, 2)
			t.expect(server.request(player, "Arena.spar", { userId = 9 }).err).toBe("PLAYER_NOT_HERE")
			local invited = server.request(player, "Arena.spar", { userId = 2 })
			t.expect(invited.data.stageId).toBe("arena-spar-2")
			local function snapshot(): any
				local p = server.sessions.get(player).profile
				return {
					p.wallet.GOLD,
					p.arena.rating,
					p.arena.tickets,
					#p.arena.history,
					p.counters.day.values.BATTLES_WON or 0,
				}
			end
			local before = snapshot()
			local ticket = server.request(player, "Battle.begin", invited.data).data
			t.expect(ticket.mode.kind).toBe("SPAR")
			local done = finish(server, player, ticket)
			t.expect(done.err).toBe(nil)
			t.expect(done.data.granted).toBe(nil)
			ticket = server.request(player, "Battle.begin", invited.data).data
			server.request(player, "Battle.abandon", { battleId = ticket.battleId })
			t.expect(snapshot()).toEqual(before)
			server.leave(other)
			t.expect(server.request(player, "Battle.begin", invited.data).err).toBe("PLAYER_NOT_HERE")
			-- Studio's test players have negative ids.
			seed(cloud, -1)
			enter(server, -1)
			invited = server.request(player, "Arena.spar", { userId = -1 })
			t.expect(server.request(player, "Battle.begin", invited.data).data.mode.kind).toBe("SPAR")
			server.close()
		end)

		t.it("is closed when the flag is off", function()
			local cloud = FakeServer.cloud()
			seed(cloud, 1)
			local server = start(cloud)
			cloud.stores.LiveConfig = { config = { flags = { ARENA = false } } }
			local config = server.require("Services/LiveConfig")
			server.waitFor("the flag", function()
				return config.flags().ARENA == false
			end)
			local player = enter(server, 1)
			t.expect(server.request(player, "Arena.find", {}).err).toBe("FEATURE_OFF")
			t.expect(server.request(player, "Arena.spar", { userId = 1 }).err).toBe("FEATURE_OFF")
			t.expect(server.request(player, "Battle.begin", { stageId = "arena-1" }).err).toBe("FEATURE_OFF")
			server.close()
		end)
	end)

	t.describe("ArenaBoard", function()
		local server = FakeServer.new(FakeServer.cloud(), { modules = MODULES })
		local Board = server.require("Lib/ArenaBoard")
		local NOW = Fixtures.NOW

		local function defence(id: string, won: boolean): any
			return {
				id = id,
				at = NOW,
				attack = false,
				won = won,
				change = 0,
				rival = { userId = 1, name = "A", rating = 1000, power = 1, team = {} },
				team = {},
				seed = 1,
				inputs = "",
				revenged = false,
			}
		end

		t.it("adds each attack once and limits what a day can cost", function()
			local entry: any = nil
			for i = 1, 12 do
				entry = Board.addDefence(entry, defence(`x{i}`, false), NOW)
			end
			t.expect(Board.addDefence(entry, defence("x12", true), NOW)).toBe(nil)
			t.expect(entry.count).toBe(12)
			t.expect(#entry.log).toBe(Data.HISTORY)
			t.expect(entry.change).toBe(-Data.DEFENCE_DAY_LOSS)
			t.expect(entry.log[1].record.change).toBe(0)
			entry = Board.addDefence(entry, defence("y", true), NOW)
			t.expect(entry.change).toBe(Data.DEFENCE_WIN - Data.DEFENCE_DAY_LOSS)
			entry = Board.addDefence(entry, defence("z", false), NOW + Calendar.DAY)
			t.expect(entry.log[1].record.change).toBe(-Data.DEFENCE_LOSS)
			entry = Board.addDefence(entry, defence("s", true), NOW + 30 * Calendar.DAY)
			t.expect(entry.change).toBe(Data.DEFENCE_WIN) -- a new season
		end)

		t.it("keeps lists short, fresh and without doubles", function()
			local function card(userId: number, at: number, rating: number?): any
				return { userId = userId, name = "", rating = rating or 1000, power = 1, team = {}, at = at }
			end
			local list: any = nil
			for i = 1, 70 do
				list = Board.put(list, card(i, NOW + i))
			end
			t.expect(#list).toBe(50)
			t.expect(list[1].userId).toBe(70)
			list = Board.put(list, card(60, NOW + 99))
			t.expect(#list).toBe(50)
			t.expect(#Board.put(list, card(1, NOW + 20 * Calendar.DAY))).toBe(1)
			t.expect(#Board.drop(list, 60)).toBe(49)
			local merged = Board.merge({ { card(1, 5, 1000), card(2, 1) }, { card(1, 9, 1100) } })
			t.expect(#merged).toBe(2)
			t.expect(merged[1].rating).toBe(1100)
			t.expect(table.find(Board.keysAround(3, 1000, 9 % Board.PARTS), Board.key(3, 1000, 9)) ~= nil).toBe(true)
		end)
	end)

	t.describe("BattleService modes", function()
		t.it("get their own battles, with the usual guarantees", function()
			local cloud = FakeServer.cloud()
			seed(cloud, 1)
			local server = start(cloud)
			local player = enter(server, 1)
			local battles = server.require("Services/BattleService")
			local settled, left, refuse = 0, 0, true
			battles.addMode("tryout", {
				begin = function(who, stageId, battleId, dice)
					local result = server.sessions.run(who, "Stages.begin", { stageId = "s1-01", seed = dice })
					result.data.stageId, result.data.battleId = stageId, battleId
					return result
				end,
				settle = function(_, ticket, outcome, inputs)
					if refuse then
						refuse = false
						return { ok = false, err = "TRY_AGAIN" }
					end
					settled += 1
					return { ok = true, data = { raid = ticket.stageId, turns = outcome.turns, moves = #inputs } }
				end,
				leave = function()
					left += 1
				end,
			})
			local ticket = server.request(player, "Battle.begin", { stageId = "tryout-7" }).data
			t.expect(finish(server, player, ticket).err).toBe("TRY_AGAIN")
			local done = finish(server, player, ticket)
			t.expect(done.data.raid).toBe("tryout-7")
			t.expect(done.data.won ~= nil).toBe(true)
			t.expect(finish(server, player, ticket)).toEqual(done)
			t.expect(settled).toBe(1)
			server.request(player, "Battle.abandon", { battleId = ticket.battleId })
			t.expect(left).toBe(0) -- it was over

			ticket = server.request(player, "Battle.begin", { stageId = "tryout-7" }).data
			server.request(player, "Battle.abandon", { battleId = ticket.battleId })
			t.expect(left).toBe(1)
			t.expect(server.sessions.get(player).profile.story.stars["s1-01"]).toBe(nil)
			t.expect(server.request(player, "Battle.begin", { stageId = "s1-01" }).data.stageId).toBe("s1-01")
			server.close()
		end)
	end)
end
