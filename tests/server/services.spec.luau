--!strict
-- The real server scripts on a fake Roblox (tests/lib/FakeServer): loading,
-- requests, syncing, leaving, taking over a save, battles and shutdown.

local task = require("@lune/task")

local Autoplay = require("../lib/Autoplay")
local FakeServer = require("../lib/FakeServer")
local Fixtures = require("../lib/MetaFixtures")
local Profile = require("../../src/shared/Meta/Profile")
local Protocol = require("../../src/shared/Net/Protocol")

local COMMERCE: any = {
	start = function() end,
	prices = function()
		return { ok = true, data = {} }
	end,
	giftRecipients = function()
		return { ok = true, data = {} }
	end,
	giftPrompt = function()
		return { ok = true, data = {} }
	end,
	prompt = function(_, skuId)
		if skuId == "BROKEN" then
			error("secret path and line")
		end
		task.wait(0.05)
		return { ok = true, data = {} }
	end,
}

local function start(cloud: any, options: any?): any
	local opts = options or {}
	opts.modules = opts.modules
		or {
			["Services/CommerceService"] = COMMERCE,
			["Services/PolicyGate"] = { start = function() end },
		}
	local server = FakeServer.new(cloud, opts)
	server.boot()
	server.sessions = server.require("Services/SessionService")
	return server
end

-- Joins and waits for the save.
local function enter(server: any, userId: number): any
	local player = server.join(userId)
	server.waitFor("the save to load", function()
		return server.sessions.get(player)
	end)
	return player
end

local function savedData(cloud: any, userId: number, store: string?): any
	local entry = (cloud.stores[store or "Profiles"] or {})[tostring(userId)]
	return entry and entry.Data
end

-- A player past the prologue, saved in the cloud with nobody holding the lock.
local function seed(cloud: any, userId: number, edit: ((any) -> ())?)
	local data = Fixtures.profile(Fixtures.ctx(), { GOLD = 500, FREE_GEMS = 5000 })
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

local function setMusic(level: number): any
	return { key = "music", level = level }
end

return function(t)
	t.describe("SessionService", function()
		t.it("loads, syncs changed sections only, saves on leave and loads again", function()
			local cloud = FakeServer.cloud()
			local server = start(cloud)
			local player = server.join(1)
			t.expect(server.request(player, "Loadout.setSetting", setMusic(0.2)).err).toBe("NOT_READY")

			t.expect(server.request(player, "Session.hello").ok).toBe(true)
			t.expect(#player.messages).toBe(1)
			local first = player.messages[1]
			t.expect(first.full).toBe(true)
			t.expect(first.sections.wallet.GOLD).toBe(0)
			t.expect(first.sections.schemaVersion).toBe(Profile.SCHEMA_VERSION)
			t.expect(first.session.testPurchases).toBe(false)
			t.expect(first.session.policy.paidRandomRestricted).toBe(true)

			t.expect(server.request(player, "Loadout.setSetting", setMusic(0.2)).ok).toBe(true)
			t.expect(#player.messages).toBe(2)
			t.expect(player.messages[2].full).toBe(nil)
			t.expect(player.messages[2].sections.settings.music).toBe(0.2)
			for name in player.messages[2].sections do
				t.expect(name).toBe("settings")
			end

			t.expect(server.request(player, "Loadout.setSetting", setMusic(7)).ok).toBe(false)
			t.expect(#player.messages).toBe(2)

			server.leave(player)
			t.expect(server.sessions.get(player)).toBe(nil)
			t.expect(server.sessions.run(player, "Loadout.setSetting", setMusic(1)).err).toBe("NOT_READY")
			server.waitFor("the save", function()
				local data = savedData(cloud, 1)
				return data and data.settings and data.settings.music == 0.2
			end)
			local again = enter(server, 1)
			t.expect(server.sessions.get(again).profile.settings.music).toBe(0.2)
			t.expect(again.kicked).toBe(nil)
			server.close()
		end)

		t.it("sends nothing before hello", function()
			local cloud = FakeServer.cloud()
			local server = start(cloud)
			local player = enter(server, 1)
			server.sessions.run(player, "Loadout.setSetting", setMusic(0.1))
			server.sessions.setPasses(player, { PASS_VIP = true }, {})
			server.sessions.notify(nil, { kind = "X", text = "x" })
			t.expect(#player.messages).toBe(0)
			server.request(player, "Session.hello")
			t.expect(player.messages[1].full).toBe(true)
			t.expect(player.messages[1].sections.settings.music).toBe(0.1)
			t.expect(player.messages[1].session.passes.PASS_VIP).toBe(true)

			server.sessions.setServerXp(1.5, { fromName = "Ann", endsAt = 5 })
			t.expect(player.messages[2].session.serverXpMult).toBe(1.5)
			server.sessions.notify(player, { kind = "X", text = "x" })
			t.expect(player.messages[3].notice.kind).toBe("X")
			server.close()
		end)

		t.it("hands the save over when the player joins another server", function()
			local cloud = FakeServer.cloud()
			local a, b = start(cloud), start(cloud)
			local first = enter(a, 1)
			a.sessions.run(first, "Loadout.setSetting", setMusic(0.3))
			local second = enter(b, 1)
			t.expect(b.sessions.get(second).profile.settings.music).toBe(0.3)
			t.expect(a.sessions.get(first)).toBe(nil)
			t.expect(string.find(first.kicked, "another server") ~= nil).toBe(true)
			t.expect(second.kicked).toBe(nil)
			a.close()
			b.close()
		end)

		t.it("takes over from a server that crashed", function()
			local cloud = FakeServer.cloud()
			local a = start(cloud)
			enter(a, 1)
			a.crash()
			cloud.topics = {}
			local b = start(cloud)
			local player = enter(b, 1)
			t.expect(player.kicked).toBe(nil)
			b.close()
		end)

		t.it("kicks with a clear message when the save can't be loaded", function()
			local cloud = FakeServer.cloud()
			local server = start(cloud)
			cloud.failing = true
			local player = server.join(1)
			server.waitFor("the kick", function()
				return player.kicked
			end)
			t.expect(string.find(player.kicked, "couldn't load your save") ~= nil).toBe(true)
			cloud.failing = false
			server.close()
		end)

		t.it("never touches a save from a newer version", function()
			local cloud = FakeServer.cloud()
			seed(cloud, 1, function(data)
				data.schemaVersion = 999
				data.future = "keep"
			end)
			local server = start(cloud)
			local player = server.join(1)
			server.waitFor("the kick", function()
				return player.kicked
			end)
			server.close()
			t.expect(savedData(cloud, 1).schemaVersion).toBe(999)
			t.expect(savedData(cloud, 1).future).toBe("keep")
			t.expect(savedData(cloud, 1).settings.music).toBe(0.6)
		end)

		t.it("shares all gameplay defaults and the released roster across server types", function()
			local defaults = nil
			for _, studio in { false, true } do
				local server = start(FakeServer.cloud(), { studio = studio })
				local player = enter(server, 1)
				server.request(player, "Session.hello")
				local session = player.messages[1].session
				for _, enabled in session.flags do
					t.expect(enabled).toBe(true)
				end
				t.expect(session.flags.PETS).toBe(true)
				t.expect(session.previewUnits).toBe(false)
				t.expect(server.sessions.ctx(player).previewUnits).toBe(false)
				t.expect(session.testPurchases).toBe(false)
				if defaults then
					t.expect(session.flags).toEqual(defaults)
				end
				defaults = session.flags
				server.close()
			end
		end)

		t.it("plays in Studio without DataStore access, and keeps Studio saves apart", function()
			local offline = start(FakeServer.cloud(), { studio = true, apiAccess = false })
			local player = enter(offline, 1)
			offline.request(player, "Session.hello")
			t.expect(player.messages[1].session.testPurchases).toBe(false)
			t.expect(player.messages[1].session.previewUnits).toBe(false)
			offline.request(player, "Loadout.setSetting", setMusic(0.4))
			offline.leave(player)
			t.expect(offline.sessions.get(enter(offline, 1)).profile.settings.music).toBe(0.4)
			offline.close()

			local cloud = FakeServer.cloud()
			local online = start(cloud, { studio = true })
			online.leave(enter(online, 1))
			online.waitFor("the save", function()
				return savedData(cloud, 1, "StudioProfiles")
			end)
			t.expect(savedData(cloud, 1)).toBe(nil)
			online.close()
		end)

		t.it("confirms only what a finished save holds", function()
			local cloud = FakeServer.cloud()
			local server = start(cloud)
			local player = enter(server, 1)
			local function quiet(p: any): boolean
				return p.settings.music == 0
			end
			server.sessions.run(player, "Loadout.setSetting", setMusic(0))
			t.expect(savedData(cloud, 1).settings).toBe(nil) -- only the empty first write so far
			t.expect(server.sessions.confirmSaved(player, quiet)).toBe(true)
			t.expect(quiet(savedData(cloud, 1))).toBe(true)
			t.expect(server.sessions.confirmSaved(player, function()
				return false
			end)).toBe(false)

			server.sessions.run(player, "Loadout.setSetting", setMusic(1))
			cloud.failing = true
			local function loud(p: any): boolean
				return p.settings.music == 1
			end
			t.expect(server.sessions.confirmSaved(player, loud)).toBe(false)
			cloud.failing = false

			local answer: any = nil
			task.spawn(function()
				answer = server.sessions.confirmSaved(player, function()
					return false
				end)
			end)
			server.leave(player)
			t.expect(server.waitFor("an answer", function()
				return answer ~= nil
			end)).toBe(true)
			t.expect(answer).toBe(false)
			server.close()
		end)

		t.it("delivers messages once, online or offline, and keeps unknown ones", function()
			local cloud = FakeServer.cloud()
			local server = start(cloud)
			local got: { string } = {}
			server.sessions.onMessage("TEST", function(player, message)
				assert(server.sessions.get(player), "the session is ready")
				table.insert(got, message.text)
				return true
			end)
			t.expect(server.sessions.sendMessage(1, { kind = "TEST", text = "offline" })).toBe(true)
			t.expect(server.sessions.sendMessage(1, { kind = "LATER", text = "?" })).toBe(true)
			local player = enter(server, 1)
			t.expect(got).toEqual({ "offline" })
			t.expect(server.sessions.sendMessage(1, { kind = "TEST", text = "online" })).toBe(true)
			server.waitFor("the message", function()
				return #got == 2
			end)
			server.leave(player)
			enter(server, 1)
			t.expect(#got).toBe(2)
			local later = 0
			server.close()

			local next = start(cloud)
			next.sessions.onMessage("LATER", function()
				later += 1
				return true
			end)
			enter(next, 1)
			t.expect(later).toBe(1)
			next.close()
		end)

		t.it("tells ready handlers about every player, early or late", function()
			local server = start(FakeServer.cloud())
			local seen = {}
			enter(server, 1)
			server.sessions.onReady(function(player)
				table.insert(seen, player.UserId)
			end)
			enter(server, 2)
			t.expect(seen).toEqual({ 1, 2 })
			server.close()
		end)

		t.it("starts the new day at midnight UTC, without anyone doing anything", function()
			local server = start(FakeServer.cloud(), { startAt = Fixtures.NOW - 20 })
			local player = enter(server, 1)
			server.request(player, "Session.hello")
			local before = player.messages[1].sections.counters.day.key
			local message = server.waitFor("midnight", function()
				return player.messages[2]
			end)
			t.expect(message.full).toBe(nil)
			t.expect(message.sections.counters.day.key == before).toBe(false)
			server.close()
		end)

		t.it("saves everyone on shutdown", function()
			local cloud = FakeServer.cloud()
			local server = start(cloud)
			local player = enter(server, 1)
			server.sessions.run(player, "Loadout.setSetting", setMusic(0.9))
			server.close()
			t.expect(savedData(cloud, 1).settings.music).toBe(0.9)
			t.expect(cloud.stores.Profiles["1"].MetaData.ActiveSession).toBe(nil)
			t.expect(player.kicked).toBe(nil)
		end)
	end)

	t.describe("LiveConfig", function()
		t.it("applies overrides, tells clients, and keeps the last good value", function()
			local cloud = FakeServer.cloud()
			cloud.stores.LiveConfig = { config = { flags = { GIFTS = true }, disabledProducts = { "PRODUCT_XP_5" } } }
			local server = start(cloud)
			local config = server.require("Services/LiveConfig")
			local player = enter(server, 1)
			server.request(player, "Session.hello")
			t.expect(player.messages[1].session.flags.GIFTS).toBe(true)
			t.expect(player.messages[1].session.disabledProducts).toEqual({ PRODUCT_XP_5 = true })

			cloud.stores.LiveConfig.config = { flags = { GIFTS = false } }
			server.waitFor("the new flags", function()
				local last = player.messages[#player.messages]
				return last.session and last.session.flags.GIFTS == false
			end)
			t.expect(player.messages[#player.messages].session.disabledProducts).toEqual({})

			cloud.stores.LiveConfig.config = { flags = "oops" }
			server.waitFor("the warning", function()
				return string.find(table.concat(server.warnings), "malformed")
			end)
			t.expect(config.flags().GIFTS).toBe(false)
			server.close()
		end)
	end)

	t.describe("RequestService", function()
		t.it("answers nonsense with codes, never errors", function()
			local server = start(FakeServer.cloud())
			local player = enter(server, 1)
			local names = { "Nope", "Stages.settle", "Stages.begin", "Store.grantPurchase", "" }
			for name in Protocol.SERVER_REQUESTS do
				table.insert(names, name)
			end
			local nonsense: { any } =
				{ 5, "x", { 1, 2 }, { stageId = {} }, { battleId = "x", inputs = { { slot = 1 } } } }
			for _, name in names do
				for _, args in nonsense do
					server.skew += 30 -- stay under the rate limits
					local result = server.request(player, name, args)
					t.expect(result.ok).toBe(false)
					t.expect(result.err == "BAD_ARGS" or result.err == "UNKNOWN_ACTION").toBe(true)
				end
			end
			for _, name in { 5, {}, string.rep("x", 100) } :: { any } do
				t.expect(server.request(player, name, {}).err).toBe("BAD_ARGS")
			end
			t.expect(#server.warnings).toBe(0)
			server.close()
		end)

		t.it("limits how often, runs one of a kind at a time and hides errors", function()
			local server = start(FakeServer.cloud())
			local player = enter(server, 1)
			local results = {}
			for i = 1, 2 do
				task.spawn(function()
					results[i] = server.request(player, "Shop.prompt", { skuId = "A", placement = "shop" })
				end)
			end
			t.expect(results[2].err).toBe("BUSY")
			-- A prompt that is still open must not block the game.
			t.expect(server.request(player, "Loadout.setSetting", setMusic(0.5)).ok).toBe(true)
			server.waitFor("the prompt", function()
				return results[1]
			end)
			t.expect(results[1].ok).toBe(true)

			local broken = { skuId = "BROKEN", placement = "shop" }
			t.expect(server.request(player, "Shop.prompt", broken)).toEqual({ ok = false, err = "INTERNAL" })
			server.skew += 10
			t.expect(server.request(player, "Shop.prompt", broken).err).toBe("INTERNAL") -- the lock was released

			local limited = false
			for _ = 1, 50 do
				limited = limited or server.request(player, "Codes.redeem", { code = "x" }).err == "RATE_LIMITED"
			end
			t.expect(limited).toBe(true)
			server.close()
		end)

		t.it("tells the server about Mythic pulls only, with a cooldown", function()
			local server = start(FakeServer.cloud())
			local player, other = enter(server, 1), enter(server, 2)
			server.request(other, "Session.hello")
			local notices = server.require("Services/PullNotices")
			local before = #other.messages
			notices.announce(player, { { unitId = "yellow_flash", rarity = "LEGENDARY" } })
			t.expect(#other.messages).toBe(before)
			notices.announce(player, { { unitId = "yellow_flash", rarity = "MYTHIC" } })
			notices.announce(player, { { unitId = "yellow_flash", rarity = "MYTHIC" } })
			t.expect(#other.messages).toBe(before + 1)
			t.expect(other.messages[before + 1].notice.kind).toBe("MYTHIC_PULL")
			server.close()
		end)
	end)

	t.describe("BattleService", function()
		t.it("pays a battle once, from its own replay", function()
			local cloud = FakeServer.cloud()
			seed(cloud, 1)
			local server = start(cloud)
			local player = enter(server, 1)
			server.request(player, "Session.hello")
			local profile = server.sessions.get(player).profile

			local begun = server.request(player, "Battle.begin", { stageId = "s1-01" })
			t.expect(begun.err).toBe(nil)
			local ticket = begun.data
			local finish = { battleId = ticket.battleId, inputs = Autoplay(ticket) }

			t.expect(server.request(player, "Battle.finish", { battleId = "other", inputs = {} }).err)
				.toBe("BATTLE_NOT_FOUND")
			t.expect(server.request(player, "Battle.finish", { battleId = ticket.battleId, inputs = {} }).ok)
				.toBe(false)
			server.skew -= 1000
			t.expect(server.request(player, "Battle.finish", finish).err).toBe("TOO_FAST")
			server.skew += 2000
			t.expect(profile.wallet.GOLD).toBe(500)

			local done = server.request(player, "Battle.finish", finish)
			t.expect(done.ok).toBe(true)
			t.expect(done.data.won).toBe(true)
			t.expect(done.data.rounds > 0).toBe(true)
			t.expect(profile.story.stars["s1-01"] > 0).toBe(true)
			local gold = profile.wallet.GOLD
			t.expect(gold > 500).toBe(true)

			server.skew += 10
			t.expect(server.request(player, "Battle.finish", finish)).toEqual(done)
			t.expect(server.request(player, "Battle.begin", { stageId = "s1-01" }).ok).toBe(true)
			t.expect(server.request(player, "Battle.finish", finish)).toEqual(done)
			t.expect(profile.wallet.GOLD).toBe(gold)
			server.close()
		end)

		t.it("hands out the starter team once for winning the prologue", function()
			local server = start(FakeServer.cloud())
			local player = enter(server, 1)
			local profile = server.sessions.get(player).profile
			local function play(): any
				-- The seed decides the fight, so try until Auto wins one.
				for _ = 1, 10 do
					server.skew += 100
					local ticket = server.request(player, "Battle.begin", { stageId = "prologue" }).data
					server.skew += 100
					local finish = { battleId = ticket.battleId, inputs = Autoplay(ticket) }
					local result = server.request(player, "Battle.finish", finish)
					t.expect(result.err).toBe(nil)
					if result.data.won then
						return result.data
					end
				end
				error("never won the prologue")
			end
			t.expect(#play().granted.units).toBe(4)
			t.expect(profile.roster[Profile.STARTERS[1]] ~= nil).toBe(true)
			local gems = profile.wallet.FREE_GEMS
			t.expect(play().granted).toBe(nil)
			t.expect(profile.wallet.FREE_GEMS).toBe(gems)
			server.close()
		end)

		t.it("keeps the ticket when settling fails, and drops it when abandoned", function()
			local cloud = FakeServer.cloud()
			seed(cloud, 1)
			local server = start(cloud)
			local player = enter(server, 1)
			local ticket = server.request(player, "Battle.begin", { stageId = "s1-01" }).data
			local finish = { battleId = ticket.battleId, inputs = Autoplay(ticket) }
			server.skew += 100
			local run = server.sessions.run
			server.sessions.run = function()
				return { ok = false, err = "INTERNAL" }
			end
			t.expect(server.request(player, "Battle.finish", finish).ok).toBe(false)
			server.sessions.run = run
			t.expect(server.request(player, "Battle.finish", finish).ok).toBe(true)

			ticket = server.request(player, "Battle.begin", { stageId = "s1-01" }).data
			server.request(player, "Battle.abandon", { battleId = ticket.battleId })
			t.expect(server.request(player, "Battle.finish", { battleId = ticket.battleId, inputs = {} }).err)
				.toBe("BATTLE_NOT_FOUND")
			server.close()
		end)

		t.it("walking out of a wave ends the run, a lost connection doesn't", function()
			local cloud = FakeServer.cloud()
			seed(cloud, 1)
			local server = start(cloud)
			local player = enter(server, 1)
			local profile = server.sessions.get(player).profile
			profile.story.stars["s1-10"] = 3
			profile.waves.run = 13
			t.expect(server.request(player, "Battle.begin", { stageId = "wave-14" }).ok).toBe(true)
			server.leave(player)
			player = enter(server, 1)
			profile = server.sessions.get(player).profile
			t.expect(profile.waves.run).toBe(13)
			local ticket = server.request(player, "Battle.begin", { stageId = "wave-14" }).data
			server.skew += 10
			server.request(player, "Battle.abandon", { battleId = ticket.battleId })
			t.expect(profile.waves.run).toBe(0)
			server.close()
		end)
	end)

	t.describe("AnalyticsService", function()
		t.it("sends the funnel, the economy and 10-minute sessions", function()
			local cloud = FakeServer.cloud()
			seed(cloud, 1)
			local server = start(cloud, { speed = 600 })
			local new, veteran = enter(server, 2), enter(server, 1)
			server.request(new, "Session.hello")
			server.request(veteran, "Session.hello")
			t.expect(server.request(veteran, "Summon.pull", { bannerId = "standard", count = 10 }).err).toBe(nil)
			local function find(kind: string, name: any, index: number): any
				for _, call in server.analytics do
					if call.kind == kind and call[index] == name then
						return call
					end
				end
				return nil
			end
			server.waitFor("the calls", function()
				return find("funnel", "player_ready", 2)
					and find("economy", "FREE_GEMS", 2)
					and find("custom", "summon_pull", 1)
					and find("custom", "session_10m_reached", 1)
			end)
			t.expect(find("funnel", "player_ready", 2).player).toBe(new)
			t.expect(find("funnel", "first_summon_completed", 2)[1]).toBe(6)
			local spent = find("economy", "FREE_GEMS", 2)
			t.expect(tostring(spent[1])).toBe("Enum.AnalyticsEconomyFlowType.Sink")
			t.expect(spent[3]).toBe(1000)
			t.expect(spent[4]).toBe(4000)
			t.expect(find("custom", "summon_pull", 1)[3].CustomField01).toBe("banner: standard")
			server.close()
		end)
	end)

	t.describe("Boot", function()
		t.it("starts every real service and rejects an unregistered product in Studio", function()
			local cloud = FakeServer.cloud()
			local server = start(cloud, { studio = true, modules = {} })
			local player = enter(server, 1)
			server.request(player, "Session.hello")
			server.waitFor("the policy", function()
				return player.messages[#player.messages].session.policy.ready
			end)
			local bought = server.request(player, "Shop.prompt", { skuId = "PRODUCT_XP_5", placement = "shop" })
			t.expect(bought.err).toBe("NOT_AVAILABLE")
			t.expect(#server.warnings).toBe(0)
			server.close()
		end)
	end)
end
