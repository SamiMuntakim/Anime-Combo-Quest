--!strict
-- The plaza's server side: who is there, where they walk, what others hear of
-- it, and the global leaderboards.

local Boards = require("../../src/server/Lib/Boards")
local FakeServer = require("../lib/FakeServer")
local Fixtures = require("../lib/MetaFixtures")
local HubState = require("../../src/server/Lib/HubState")
local Plaza = require("../../src/shared/Data/Plaza")
local PlazaCodec = require("../../src/shared/Net/PlazaCodec")

local OFFLINE = { start = function() end } :: any

local function people(count: number): any
	local state = HubState.new(Plaza :: any)
	for userId = 1, count do
		HubState.join(state, userId, { name = `P{userId}` }, 0.5, 0)
		HubState.enter(state, userId, 0)
	end
	return state
end

-- Ticks until every goal has been told often enough.
local function settle(state: any)
	for _ = 1, 5 do
		HubState.step(state)
	end
end

local function start(cloud: any, options: any?): any
	local opts = options or {}
	opts.modules = { ["Services/CommerceService"] = OFFLINE, ["Services/PolicyGate"] = OFFLINE }
	local server = FakeServer.new(cloud, opts)
	server.boot()
	return server
end

local function seed(cloud: any, userId: number, edit: ((any) -> ())?)
	local data = Fixtures.profile(Fixtures.ctx())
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

local function heard(player: any, kind: string): any
	for i = #player.plaza, 1, -1 do
		local message = player.plaza[i]
		if type(message) == "table" and message.kind == kind then
			return message
		end
	end
	return nil
end

-- Joins and opens the plaza.
local function enter(server: any, userId: number): any
	local player = server.join(userId)
	server.waitFor("the plaza", function()
		server.fire(player, "Plaza", "HERE")
		return heard(player, "ENTER")
	end)
	return player
end

return function(t)
	t.describe("HubState", function()
		t.it("walks people at normal speed, whatever they ask for", function()
			local state = people(1)
			local member = state.members[1]
			t.expect(HubState.go(state, 1, Plaza.WIDTH, 34, 0)).toBe(true)
			local x = HubState.place(state, member, 1)
			t.expect(math.round(x - Plaza.SPAWN.x)).toBe(Plaza.SPEED)
			-- A new goal starts from where they really are.
			HubState.go(state, 1, 0, 34, 1)
			t.expect(math.round((HubState.place(state, member, 2)))).toBe(Plaza.SPAWN.x)
			t.expect((HubState.place(state, member, 1000))).toBe(0)
		end)

		t.it("refuses goals that make no sense", function()
			local state = people(1)
			for _, goal in
				{
					{ -1, 0 },
					{ Plaza.WIDTH + 1, 0 },
					{ 5, Plaza.LANES + 1 },
					{ 0 / 0, 0 },
					{ math.huge, 0 },
					{ 5.5, 0 },
					{ "5", 0 },
					{ {}, 0 },
					{ 5 },
				} :: { { any } }
			do
				t.expect(HubState.go(state, 1, goal[1], goal[2], 0)).toBe(false)
			end
			t.expect(HubState.go(state, 9, 5, 5, 0)).toBe(false)
			t.expect(state.members[1].toX).toBe(Plaza.SPAWN.x)
		end)

		t.it("limits how often someone changes their mind, shouts and hits", function()
			local state = people(1)
			local goals = 0
			for i = 1, 100 do
				goals += if HubState.go(state, 1, i, 0, 0) then 1 else 0
			end
			t.expect(goals).toBe(12)
			t.expect(HubState.emote(state, 1, "SMILE", 0)).toBe(true)
			t.expect(HubState.emote(state, 1, "NOPE", 0)).toBe(false)
			t.expect(HubState.emote(state, 1, "GG", 0)).toBe(true)
			t.expect(HubState.emote(state, 1, "GG", 0)).toBe(false)
			t.expect(#HubState.step(state)).toBe(2)
			t.expect(#HubState.step(state)).toBe(0)
		end)

		t.it("only counts hits next to the dummy", function()
			local state = people(1)
			t.expect(HubState.hit(state, 1, 50, 0)).toBe(false)
			HubState.go(state, 1, Plaza.DUMMY.x - 80, Plaza.DUMMY.lane, 0)
			t.expect(HubState.hit(state, 1, 50, 0.1)).toBe(false) -- still on the way
			t.expect(HubState.hit(state, 1, 50, 20)).toBe(true)
			t.expect(HubState.step(state)[1].hit).toBe(50)
		end)

		t.it("tells each viewer about changes nearby, and everyone else now and then", function()
			local state = people(3)
			HubState.go(state, 3, 3500, 0, 0)
			settle(state)
			HubState.go(state, 2, 1500, 10, 60)
			HubState.step(state)
			local moves = HubState.movesFor(state, 1, 60)
			t.expect(#moves).toBe(1)
			t.expect(moves[1].slot).toBe(state.members[2].slot)
			t.expect(moves[1].toX).toBe(1500)
			-- 3 is too far away to see 2 walk, but hears of everyone in the end.
			local seen = {}
			for _ = 1, 12 do
				for _, move in HubState.movesFor(state, 3, 60) do
					seen[move.slot] = (seen[move.slot] or 0) + 1
				end
				HubState.step(state)
			end
			t.expect(seen).toEqual({ [1] = 1, [2] = 1 })
		end)

		t.it("stops someone who opens another screen, and sends them nothing", function()
			local state = people(2)
			HubState.go(state, 1, 0, 0, 0)
			t.expect(HubState.away(state, 1, "SLEEPING", 1)).toBe(false)
			t.expect(HubState.away(state, 1, "BATTLE", 1)).toBe(true)
			local x = HubState.place(state, state.members[1], 1)
			t.expect((HubState.place(state, state.members[1], 9))).toBe(math.round(x))
			t.expect(HubState.go(state, 1, 10, 0, 2)).toBe(false)
			t.expect(HubState.emote(state, 1, "GG", 2)).toBe(false)
			HubState.go(state, 2, 1500, 10, 2)
			HubState.step(state)
			t.expect(#HubState.movesFor(state, 1, 2)).toBe(0)
			t.expect(HubState.describe(state, state.members[1], 2).away).toBe("BATTLE")
			t.expect(HubState.enter(state, 1, 3)).toBe(true)
			t.expect(state.members[1].away).toBe(nil)
		end)

		t.it("holds a crowd in one small message, and reuses places", function()
			local state = people(100)
			for userId = 1, 100 do
				HubState.go(state, userId, 1700 + userId, 5, 0)
			end
			HubState.step(state)
			local moves = HubState.movesFor(state, 1, 0)
			t.expect(#moves).toBe(48)
			t.expect(buffer.len(PlazaCodec.pack(moves)) <= 900).toBe(true)
			local slot = state.members[40].slot
			HubState.leave(state, 40)
			t.expect((HubState.join(state, 500, {}, 0, 0) :: any).slot).toBe(slot)
			for userId = 1000, 1200 do
				HubState.join(state, userId, {}, 0, 0)
			end
			t.expect(HubState.join(state, 2000, {}, 0, 0)).toBe(nil) -- 255 at most
		end)

		t.it("packs and reads moves without losing anything", function()
			local moves = {
				{ slot = 255, x = 3600, lane = 60, toX = 0, toLane = 0 },
				{ slot = 1, x = 12.4, lane = 3.6, toX = 1800, toLane = 34 },
			}
			local read = {}
			PlazaCodec.read(PlazaCodec.pack(moves), function(...)
				table.insert(read, { ... })
			end)
			t.expect(read).toEqual({ { 255, 3600, 60, 0, 0 }, { 1, 12, 4, 1800, 34 } })
		end)
	end)

	t.describe("HubService", function()
		t.it("shows players to each other the way their saves say", function()
			local cloud = FakeServer.cloud()
			seed(cloud, 1, function(data)
				data.roster.yellow_flash.skin = "skin_yellow_flash_midnight"
				data.equipped.TITLE = "a title that is gone"
				data.waves.best = 14
				data.story.stars = { ["s1-01"] = 3, ["s1-02"] = 2 }
				data.commerce.perks.PASS_VIP = { purchaseId = "x", at = 1 }
			end)
			seed(cloud, 2)
			local server = start(cloud)
			local a = enter(server, 1)
			local b = enter(server, 2)
			local entered = heard(b, "ENTER")
			t.expect(#entered.people).toBe(2)
			local look = entered.people[1].look
			t.expect(look.unit).toBe("yellow_flash")
			t.expect(look.skin).toBe("skin_yellow_flash_midnight")
			t.expect(look.title).toBe(nil)
			t.expect(look.vip).toBe(true)
			t.expect(look.stars).toBe(5)
			t.expect(look.best).toBe(14)
			t.expect(heard(a, "JOIN").person.look.name).toBe("Player 2")

			server.request(b, "Teams.setShowcase", { unitId = "crimson_crow" })
			server.waitFor("the new look", function()
				local changed = heard(a, "LOOK")
				return changed and changed.look.unit == "crimson_crow"
			end)

			local slot = entered.people[2].slot
			server.fire(b, "PlazaMoves", 100, 5)
			server.waitFor("the walk", function()
				local found = false
				for _, message in a.plaza do
					if type(message) == "buffer" then
						PlazaCodec.read(message, function(who, _, _, toX, toLane)
							found = found or (who == slot and toX == 100 and toLane == 5)
						end)
					end
				end
				return found
			end)
			server.fire(b, "Plaza", "EMOTE", "GG")
			server.waitFor("the emote", function()
				local effects = heard(a, "EFFECTS")
				return effects and effects.effects[1].emote == "GG"
			end)
			server.fire(b, "Plaza", "AWAY", "BATTLE")
			t.expect(heard(a, "AWAY").away).toBe("BATTLE")
			server.leave(b)
			t.expect(heard(a, "LEAVE").slot).toBe(slot)
			t.expect(server.warnings).toEqual({})
			server.close()
		end)

		t.it("survives nonsense, and leaves out players who haven't started", function()
			local cloud = FakeServer.cloud()
			seed(cloud, 1)
			local server = start(cloud)
			local fresh = server.join(7) -- still in the prologue: no unit yet
			local a = enter(server, 1)
			for _, what in { 5, {}, "", "NOPE", "AWAY", "EMOTE", "HIT" } :: { any } do
				server.fire(a, "Plaza", what, {})
				server.fire(fresh, "Plaza", what)
			end
			server.fire(fresh, "Plaza", "HERE")
			server.fire(fresh, "PlazaMoves", 5, 5)
			server.fire(a, "PlazaMoves", "x", {})
			t.expect(#heard(a, "ENTER").people).toBe(1)
			t.expect(#fresh.plaza).toBe(0)
			t.expect(server.warnings).toEqual({})
			server.close()
		end)

		t.it("does nothing while the plaza is switched off", function()
			local cloud = FakeServer.cloud()
			seed(cloud, 1)
			cloud.stores.LiveConfig = { config = { flags = { HUB = false } } }
			local server = start(cloud)
			local player = server.join(1)
			server.waitFor("the save", function()
				return server.require("Services/SessionService").get(player)
			end)
			server.fire(player, "Plaza", "HERE")
			t.expect(#player.plaza).toBe(0)
			server.close()
		end)
	end)

	t.describe("Leaderboards", function()
		t.it("queue a change once and keep the best", function()
			local boards = Boards.new()
			t.expect(Boards.submit(boards, "waves", 1, 0)).toBe(false)
			t.expect(Boards.submit(boards, "waves", 1, 5)).toBe(true)
			t.expect(Boards.submit(boards, "waves", 1, 5)).toBe(false)
			t.expect(Boards.submit(boards, "waves", 1, 9)).toBe(true)
			local entry = Boards.take(boards) :: any
			t.expect(entry.score).toBe(9)
			t.expect(Boards.take(boards)).toBe(nil)
			t.expect(Boards.submit(boards, "waves", 1, 7)).toBe(false)
			Boards.failed(boards, entry)
			t.expect((Boards.take(boards) :: any).score).toBe(9)
			t.expect(Boards.merge(entry, 12)).toBe(nil)
			t.expect(Boards.merge(entry, 9)).toBe(nil)
			t.expect(Boards.merge(entry, 3)).toBe(9)
			t.expect(Boards.merge(entry, nil)).toBe(9)
			-- A rating may fall.
			t.expect(Boards.merge({ board = "arena", userId = 1, score = 900 }, 1000)).toBe(900)
			-- A new season: the same rating has to be written again, an old one never.
			Boards.submit(boards, "arena", 1, 1200)
			Boards.take(boards)
			Boards.submit(boards, "arena", 2, 1100)
			Boards.restart(boards, "arena")
			t.expect(Boards.take(boards)).toBe(nil)
			t.expect(Boards.submit(boards, "arena", 1, 1200)).toBe(true)
		end)

		t.it("reach every server, best first, and are never the shop's", function()
			local cloud = FakeServer.cloud()
			for userId, best in { 12, 40, 0 } do
				seed(cloud, userId, function(data)
					data.waves.best = best
				end)
			end
			local first = start(cloud)
			for userId = 1, 3 do
				enter(first, userId)
			end
			first.close() -- flushes what is still waiting
			local second = start(cloud)
			local player = second.join(4)
			local result = second.request(player, "Leaders.top", { board = "waves" })
			t.expect(result.ok).toBe(true)
			t.expect(result.data.rows).toEqual({
				{ userId = 2, name = "Player 2", score = 40 },
				{ userId = 1, name = "Player 1", score = 12 },
			})
			t.expect(second.request(player, "Leaders.top", { board = "robux" }).err).toBe("BAD_ARGS")
			second.close()
		end)

		t.it("show an empty list during an outage", function()
			local cloud = FakeServer.cloud()
			local server = start(cloud)
			local player = server.join(1)
			cloud.failing = true
			local result = server.request(player, "Leaders.top", { board = "stars" })
			t.expect(result.ok).toBe(true)
			t.expect(#result.data.rows).toBe(0)
			server.crash()
		end)
	end)
end
