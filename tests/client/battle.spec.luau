--!strict
-- Battles as the player has them: the real client against the server's real
-- rules (tests/lib/BattleHost).

local BattleHost = require("../lib/BattleHost")
local BattleSim = require("../../src/shared/BattleSim")
local EventData = require("../../src/shared/Data/Events")
local Fixtures = require("../lib/MetaFixtures")
local Ladder = require("../lib/Ladder")
local Meta = require("../../src/shared/Meta")
local Page = require("../../tools/ui/preview/Page")
local Replay = require("../../src/shared/Meta/Replay")
local Snapshot = require("../../src/shared/Content/Snapshot")
local StageData = require("../../src/shared/Data/Stages")

local STORY = StageData.chapters[1].stages

return function(t)
	-- Every request with this name, in order.
	local function sent(page: Page.Page, name: string): { any }
		local out = {}
		for _, request in page.server.requests do
			if request.name == name then
				table.insert(out, request)
			end
		end
		return out
	end

	-- Plays on Auto, as fast as the buttons allow, until the results are up.
	-- Auto is on from the start; `turnOn` is for a test that turned it off.
	local function finish(page: Page.Page, turnOn: boolean?)
		if turnOn then
			page:click("Auto")
		end
		page:click("Speed")
		for _ = 1, 600 do
			page:step(0.5)
			if page:has("Results") then
				page:step(2)
				return
			end
		end
		error("the battle never ended")
	end

	local function start(options: any, stageId: string, params: any?): (Page.Page, BattleHost.Host)
		local page, host = BattleHost.page(options)
		local all = params or {}
		all.stageId = stageId
		assert(page:open("Battle", all), "the battle didn't open")
		return page, host
	end

	t.describe("Battle recorder", function()
		-- Every kind of stage, a strong and a weak team, on Auto and with random
		-- taps (some of them nonsense). The server must see the very same battle.
		t.it("hundreds of battles come out the same on the server", function()
			local page = Page.new({ state = "midgame", now = EventData.list[1].startsAt })
			local Recorder = page:module("Screens/Battle/Recorder")
			local ids = table.clone(STORY)
			for _, wave in { 1, 11, 15, 21, 30, 31, 41 } do -- every modifier, and two bosses
				table.insert(ids, `wave-{wave}`)
			end
			for n = 1, 5 do
				table.insert(ids, `event-{n}`)
			end
			table.insert(ids, "dummy")
			table.insert(ids, "prologue")
			local dice = 77
			local function roll(n: number): number
				dice = (dice * 48271) % 2147483647
				return dice % n + 1
			end
			local played, won, events = 0, 0, 0
			for _, level in { 1, 24 } do
				local ctx = Fixtures.ctx({ now = page.server.state.now })
				local p = Fixtures.profile(ctx)
				for _, unit in p.roster do
					unit.level = level
				end
				for _, stageId in STORY do
					p.story.stars[stageId] = 1
				end
				p.waves.best, p.waves.checkpoint = 40, 40
				for n = 1, 5 do
					p.counters.event.claimed["event-" .. n] = true
				end
				for _, stageId in ids do
					-- Waves in the middle of a run open by winning the one before.
					local wave = tonumber(string.match(stageId, "^wave%-(%d+)$"))
					if wave then
						p.waves.run = wave - 1
					end
					for round = 1, 8 do
						p.waves.tries = 0
						local result: any = Meta.run(p, ctx, "Stages.begin", { stageId = stageId, seed = round * 7919 })
						if not result.ok then
							-- Only event stages may be closed.
							t.expect(string.match(stageId, "^event") ~= nil).toBe(true)
							continue
						end
						events += if string.match(stageId, "^event") then 1 else 0
						local ticket = result.data
						ticket.battleId = "b"
						local battle = Recorder.new(ticket)
						battle:step(nil)
						while not battle:over() do
							local awaiting = battle.awaiting
							local input: any = nil
							if awaiting and round > 2 then
								local action = awaiting.actions[roll(#awaiting.actions)]
								local all = { "A1", "A2", "A3", "A4", "B1", "B2", "B3", "B4", "nobody" }
								-- A target on every move, also where it doesn't belong.
								input = {
									slot = if roll(12) == 1 then "CHASE" else action.slot,
									targetId = if #action.targets > 0 and roll(8) > 1
										then action.targets[roll(#action.targets)]
										else all[roll(#all)],
								}
							end
							battle:step(input)
						end
						local replay: any = Replay.run(ticket, battle.inputs)
						if not replay.ok then
							error(`{stageId}, round {round}: {replay.err}`)
						end
						t.expect(replay.won).toBe(battle.state.winner == "A")
						t.expect(replay.rounds).toBe(battle.state.round)
						t.expect(replay.turns).toBe(battle.state.turnCount)
						t.expect(battle:minSeconds()).toBeCloseTo(replay.minSeconds)
						played += 1
						won += if replay.won then 1 else 0
					end
				end
			end
			t.expect(played >= 300).toBe(true)
			t.expect(won > 50 and won < played - 50).toBe(true)
			t.expect(events > 0).toBe(true)
		end)
	end)

	t.describe("Battle screen", function()
		t.it("begins, plays, pays and moves on to the next stage", function()
			local page, host = start({
				state = "midgame",
				edit = function(state: any)
					state.profile.counters.life.values.MAX_COMBO_REACHED = 900 -- no new record
				end,
			}, "s1-05")
			local gold = page.server.state.profile.wallet.GOLD
			finish(page)
			t.expect(#host.replays).toBe(1)
			t.expect(host.replays[1].won).toBe(true)
			t.expect(page:has("VICTORY!")).toBe(true)
			t.expect(page.server.state.profile.wallet.GOLD > gold).toBe(true)
			t.expect(page:has(`BEST COMBO {host.replays[1].maxCombo}`)).toBe(true)
			t.expect(table.concat(page:problems(), "\n")).toBe("")
			page:click("Next")
			page:step(1)
			t.expect(host.tickets[2].stageId).toBe("s1-06")
		end)

		t.it("names the stage before anybody moves", function()
			for _, stageId in { "s1-02", "s1-05" } do
				local page = start({
					state = "midgame",
					edit = function(state: any)
						state.profile.settings.autoBattle = true
						state.profile.settings.storyScenes = false
					end,
				}, stageId)
				local rig = page:module("Screens/Battle/Rig").mount(page:find("Battle"))
				local seen, moved = false, false
				local playBeat = rig.player.playBeat
				rig.player.playBeat = function(...)
					moved = true
					assert(not page:has("Announce"), "a move under the name of the stage")
					return playBeat(...)
				end
				for _ = 1, 120 do
					page:step(1 / 30)
					if page:has("Announce") then
						seen = true
						t.expect(next(rig.player.actors) ~= nil).toBe(true) -- they stand there already
					end
				end
				t.expect(seen).toBe(true)
				t.expect(moved).toBe(true)
				t.expect(page.world.errors).toEqual({})
			end
		end)

		t.it("beating your best combo ever is a new record, but not the first one", function()
			for before, shown in { [0] = false, [1] = true, [900] = false } do
				local page, host = start({
					state = "midgame",
					edit = function(state: any)
						state.profile.counters.life.values.MAX_COMBO_REACHED = if before > 0 then before else nil
					end,
				}, "s1-05")
				finish(page)
				local best = host.replays[1].maxCombo
				t.expect(page:has(`NEW RECORD! {best} HITS`)).toBe(shown)
				t.expect(page:has(`BEST COMBO {best}`)).toBe(not shown)
				t.expect(table.concat(page:problems(), "\n")).toBe("")
			end
		end)

		t.it("fast play is never told it was too fast", function()
			local page = start({ state = "rich" }, "s1-01")
			finish(page)
			for _, request in sent(page, "Battle.finish") do
				t.expect(request.result.ok).toBe(true)
			end
		end)

		t.it("a boss is announced aloud, and stars, rewards and level-ups sound in turn", function()
			local page = BattleHost.page({
				state = "midgame",
				edit = function(state: any)
					state.profile.settings.storyScenes = false
					state.profile.settings.autoBattle = true
					for _, unit in state.profile.roster do
						unit.level, unit.xp = 20, 0
					end
					state.profile.story.stars["s1-05"] = nil
				end,
			})
			local heard: { string } = {}
			local Sound = page:module("UI/Sound")
			local play = Sound.play
			Sound.play = function(cue: string, ...)
				table.insert(heard, cue)
				play(cue, ...)
			end
			page:open("Battle", { stageId = "s1-05" })
			for _ = 1, 20 do
				page:step(0.1)
			end
			t.expect(table.find(heard, "phase") ~= nil).toBe(true)
			page:click("Speed")
			for _ = 1, 600 do
				page:step(0.1)
				if page:has("Rewards") then
					break
				end
				table.clear(heard)
			end
			for _ = 1, 20 do
				page:step(0.1)
			end
			local first, last = table.find(heard, "coins") :: number, 0
			for i, cue in heard do
				last = if cue == "crit" then i else last
			end
			t.expect(last > 0 and first > last).toBe(true)
		end)

		t.it("asks again by itself if the server wants a moment", function()
			local page, host = BattleHost.page({ state = "midgame" })
			host.refuse = { "TOO_FAST", "RATE_LIMITED" }
			page:open("Battle", { stageId = "s1-02" })
			finish(page)
			page:step(4)
			t.expect(#sent(page, "Battle.finish")).toBe(3)
			t.expect(page:has("Rewards")).toBe(true)
		end)

		t.it("two lost answers don't end a run, and it pays once", function()
			local page, host = start({ state = "rich" }, "s1-03", { repeating = true })
			host.drop = 2
			finish(page)
			t.expect(page:has("Counting")).toBe(true)
			t.expect(page:has("Home")).toBe(true) -- a way out while it asks again
			page:step(3)
			t.expect(page:has("Rewards")).toBe(true)
			t.expect(page:has("StopRun")).toBe(true)
			t.expect(#host.replays).toBe(1)
			page:step(5)
			t.expect(#host.tickets).toBe(2)
		end)

		t.it("a lost answer can be sent again, pays once and goes on with the run", function()
			local page, host = start({ state = "midgame" }, "s1-02", { repeating = true })
			host.drop = 3 -- it asks three times by itself
			finish(page)
			page:step(5)
			t.expect(page:has("Trouble")).toBe(true)
			local gold = page.server.state.profile.wallet.GOLD
			page:click("Retry")
			page:step(2)
			t.expect(page:has("Rewards")).toBe(true)
			t.expect(page.server.state.profile.wallet.GOLD).toBe(gold)
			t.expect(#host.replays).toBe(1)
			t.expect(page:has("StopRun")).toBe(true)
		end)

		t.it("a defeat gives one tip and no word about the shop", function()
			local page, host = start({
				state = "new",
				edit = function(state: any)
					state.profile.settings.storyScenes = false
					for i = 1, 9 do
						state.profile.story.stars[STORY[i]] = 1
					end
					-- The starters can win here at level 1; four Rares can't.
					local p = state.profile
					local plain = p.roster[next(p.roster) :: string]
					for slot, id in Ladder.CREW do
						p.roster[id] = table.clone(plain)
						p.teams.presets[1].slots[slot] = id
					end
				end,
			}, "s1-10")
			finish(page)
			t.expect(host.replays[1].won).toBe(false)
			t.expect(page:has("Tip")).toBe(true)
			t.expect(page:has("Learned4")).toBe(true) -- a defeat teaches a little too
			t.expect(page:has("Next")).toBe(false)
			for _, text in page:texts() do
				t.expect(string.match(string.lower(text), "shop") or string.match(string.lower(text), "robux"))
					.toBe(nil)
			end
		end)

		t.it("a defeat says who did the most damage, and only true things about elements", function()
			local page = Page.new({ state = "midgame" })
			local Beaten = page:module("Screens/Battle/Beaten")
			local BattleStats = page:module("Battle/BattleStats")
			local function lost(foes: { string }): (any, any)
				local team = Snapshot.team({ "iron_monk", "flame_fist" })
				for _, unit in team do
					unit.stats.hp = 1
				end
				local state: any = BattleSim.new(team, Snapshot.team(foes), 3)
				local stats = BattleStats.new()
				while state.phase ~= "ENDED" do
					for _, e in BattleSim.step(state) do
						stats:add(e)
					end
				end
				return stats, state
			end
			local stats, state = lost({ "crimson_crow" })
			t.expect(state.winner).toBe("B")
			t.expect(Beaten.why(stats, state)).toEqual({
				unitId = "crimson_crow",
				text = "Crimson Crow did all of the damage to your team.",
			})
			-- Who is weak to it, but stands or fell to somebody else, isn't named.
			local foe = state.units.B1
			state.units.A2.element, foe.element = "WIND", "FIRE"
			t.expect(string.find(Beaten.why(stats, state).text, "Fire is strong against", 1, true) ~= nil).toBe(true)
			stats.lastHitBy.A2 = "B2"
			t.expect(string.find(Beaten.why(stats, state).text, "strong", 1, true)).toBe(nil)
		end)

		t.it("back pauses; leaving asks first and drops the ticket", function()
			local page = start({ state = "midgame" }, "s1-05")
			page:step(2)
			local Router = page:module("App/Router")
			page:run(Router.back)
			page:step(0.5)
			t.expect(page:has("PAUSED")).toBe(true)
			t.expect(Router.current()).toBe("Battle")
			page:click("Resume")
			page:step(0.5)
			page:click("Pause")
			page:click("Leave")
			page:click("Yes")
			page:step(1.5)
			t.expect(Router.current()).toBe("Home")
			t.expect(#sent(page, "Battle.abandon")).toBe(1)
			t.expect(#sent(page, "Battle.finish")).toBe(0)
			t.expect(#page.world.errors).toBe(0)
		end)

		t.it("Auto Next climbs the waves until told to stop", function()
			local page, host = start({
				state = "midgame",
				edit = function(state: any)
					for _, unit in state.profile.roster do
						unit.level = 30
					end
				end,
			}, "wave-11", { autoNext = true })
			finish(page)
			page:step(3)
			for _ = 1, 60 do
				page:step(0.5)
				if #host.replays == 2 and page:has("Results") then
					break
				end
			end
			t.expect(host.tickets[2].stageId).toBe("wave-12")
			page:step(1.5)
			page:click("StopRun")
			page:step(6)
			t.expect(#host.tickets).toBe(2)
		end)

		-- Steps until the results of battle number `count` are up.
		local function results(page: Page.Page, host: BattleHost.Host, count: number)
			for _ = 1, 600 do
				page:step(0.5)
				if #host.replays == count and page:has("Results") then
					page:step(1)
					return
				end
			end
			error(`battle {count} never ended`)
		end

		local function strong(cleared: number, level: number): (any) -> ()
			return function(state: any)
				state.profile.settings.storyScenes = false
				for i, id in STORY do
					state.profile.story.stars[id] = if i <= cleared then 1 else nil
				end
				for _, unit in state.profile.roster do
					unit.level = level
				end
			end
		end

		t.it("Auto Next goes from stage to stage and into the next world", function()
			local page, host = start({ state = "midgame", edit = strong(7, 60) }, "s1-08")
			finish(page)
			t.expect(table.concat(page:problems(), "\n")).toBe("")
			page:click("AutoNext")
			results(page, host, 2)
			t.expect(host.tickets[2].stageId).toBe("s1-09")
			t.expect(page:has("Auto Next is on")).toBe(true)
			t.expect(table.concat(page:problems(), "\n")).toBe("")
			for _ = 1, 600 do
				page:step(0.5)
				if page:has("ChapterDone") then
					page:step(3)
					page:click("ChapterDone.Continue")
				end
				if host.tickets[4] then
					break
				end
			end
			t.expect(host.tickets[3].stageId).toBe("s1-10")
			t.expect(host.tickets[4].stageId).toBe("s2-01")
			t.expect(#page.world.errors).toBe(0)
		end)

		t.it("a defeat ends an Auto Next run", function()
			local page, host = start({ state = "midgame", edit = strong(9, 1) }, "s1-10", { autoNext = true })
			finish(page)
			t.expect(host.replays[1].won).toBe(false)
			t.expect(page:has("StopRun")).toBe(false)
			page:step(6)
			t.expect(#host.tickets).toBe(1)
		end)

		t.it("offers gear that just dropped if it is better, and puts it on there", function()
			for _, better in { true, false } do
				local page = start({
					state = "midgame",
					edit = function(state: any)
						local p = state.profile
						strong(5, 60)(state)
						for _, unit in p.roster do
							unit.weapon, unit.charm = nil, nil
						end
						if not better then
							-- Everybody wears the best there is.
							for i, id in p.teams.presets[1].slots do
								for _, defId in { "weapon_astral", "charm_hp_astral" } do
									local uid = `{defId}{i}`
									p.gear[uid] = {
										defId = defId,
										level = 10,
										secondary = "DEF",
										origin = "story",
										paidDerived = false,
										bound = true,
										favorite = false,
										createdAt = 0,
									}
									p.roster[id][if defId == "weapon_astral" then "weapon" else "charm"] = uid
								end
							end
						end
					end,
				}, "s1-06") -- its first win gives gear
				finish(page)
				t.expect(page:has("EQUIP")).toBe(better)
				if better then
					page:click("Offer.Do")
					page:step(0.5)
					local request = sent(page, "Gear.equip")[1]
					local unit = page.server.state.profile.roster[request.args.unitId]
					t.expect(unit.weapon == request.args.uid or unit.charm == request.args.uid).toBe(true)
					t.expect(page:has("EQUIPPED!")).toBe(true)
					t.expect(page:has("Offer.Do")).toBe(false)
				end
				t.expect(table.concat(page:problems(), "\n")).toBe("")
			end
		end)

		t.it("Auto Next leaves the story's end and the last event stage alone", function()
			local page = Page.new({ state = "rich" })
			local Info = page:module("Screens/Stages/Info")
			local last = StageData.chapters[#StageData.chapters].stages
			t.expect(Info.onward(Info.find(last[#last]))).toBe(nil)
			t.expect(Info.onward(Info.find("s1-10"))).toBe("s2-01")
			t.expect(Info.onward(Info.find("wave-3"))).toBe("wave-4")
		end)

		t.it("a new stage offers AUTO NEXT, a replay REPEAT, and 1-1 neither", function()
			for _, case in
				{
					{ id = "s1-05", cleared = 4, onward = true, again = false },
					{ id = "s1-05", cleared = 6, onward = false, again = true },
					{ id = "s1-01", cleared = 0, onward = false, again = false },
				}
			do
				local page = start({ state = "midgame", edit = strong(case.cleared, 60) }, case.id)
				finish(page)
				t.expect(page:has("AutoNext")).toBe(case.onward)
				t.expect(page:has("Repeat")).toBe(case.again)
				t.expect(page:has("Again")).toBe(true)
				t.expect(table.concat(page:problems(), "\n")).toBe("")
			end
		end)

		t.it("a repeat run on a cleared stage stays on it", function()
			local page, host = start({ state = "rich" }, "s1-03", { repeating = true })
			finish(page)
			page:step(4)
			t.expect(host.tickets[2].stageId).toBe("s1-03")
		end)

		t.it("the next fight of a run waits while Battle Stats is open", function()
			local page, host = start({ state = "rich" }, "s1-03", { repeating = true })
			finish(page)
			page:click("Stats")
			page:step(8)
			t.expect(page:has("BATTLE STATS")).toBe(true)
			t.expect(#host.tickets).toBe(1)
			page:click("Close")
			page:step(5)
			t.expect(#host.tickets).toBe(2)
		end)

		-- A weak team in the middle of a run that is about to end.
		local function lostWave(more: ((any) -> ())?): (Page.Page, BattleHost.Host)
			local page, host = start({
				state = "rich",
				edit = function(state: any)
					local p = state.profile
					p.waves.best, p.waves.checkpoint, p.waves.run = 37, 30, 36
					p.commerce.revives = 0
					for _, unit in p.roster do
						unit.level, unit.awakening, unit.grade, unit.weapon, unit.charm = 1, 0, 0, nil, nil
					end
					if more then
						more(state)
					end
				end,
			}, "wave-37")
			finish(page)
			t.expect(host.replays[1].won).toBe(false)
			return page, host
		end

		t.it("a lost wave offers a quiet revive, sold and used in one tap", function()
			local page, host = lostWave()
			t.expect(page:has("From wave 31")).toBe(true) -- the free way stays the main button
			t.expect(page:has("49 Robux")).toBe(true)
			t.expect(table.concat(page:problems(), "\n")).toBe("")
			page:click("Revive")
			page:step(1)
			t.expect(sent(page, "Shop.prompt")[1].args.placement).toBe("waves")
			t.expect(#sent(page, "Revive.use")).toBe(1)
			t.expect(host.tickets[2].stageId).toBe("wave-37")
			t.expect(page:has("IT'S YOURS!")).toBe(false)
			t.expect(page.server.state.profile.commerce.revives).toBe(0)
			t.expect(page.server.state.profile.waves.revives).toBe(1)
			t.expect(#page.world.errors).toBe(0)
		end)

		t.it("uses a revive the player already has without the shop", function()
			local page, host = lostWave(function(state)
				state.profile.commerce.revives = 2
			end)
			t.expect(page:has("You have 2")).toBe(true)
			page:click("Revive")
			page:step(1)
			t.expect(#sent(page, "Shop.prompt")).toBe(0)
			t.expect(host.tickets[2].stageId).toBe("wave-37")
			t.expect(page.server.state.profile.commerce.revives).toBe(1)
		end)

		t.it("a wave that broke off too often leads to a revive or the checkpoint", function()
			for _, choice in { "Revive", "Restart" } do
				local page = Page.new({
					state = "rich",
					edit = function(state: any)
						local waves = state.profile.waves
						waves.best, waves.checkpoint, waves.run, waves.tries = 37, 30, 36, 2
						state.profile.commerce.revives = 2
					end,
				})
				page:open("Battle", { stageId = "wave-37" })
				page:step(1)
				t.expect(page.server.state.profile.waves.lost).toBe(37)
				t.expect(page:has("RUN OVER")).toBe(true)
				t.expect(table.concat(page:problems(), "\n")).toBe("")
				page:click(choice)
				page:step(2)
				t.expect(page:has("RUN OVER")).toBe(false)
				local begun = sent(page, "Battle.begin")
				t.expect(begun[2].args.stageId).toBe(if choice == "Revive" then "wave-37" else "wave-31")
				t.expect(page.world.errors[1]).toBe(nil)
			end
		end)

		t.it("finished quests can be collected on the results, but don't stop a run", function()
			for _, onward in { false, true } do
				local page, host = start({
					state = "midgame",
					edit = function(state: any)
						strong(7, 60)(state)
						for _, bucket in { "day", "week", "life" } do
							state.profile.counters[bucket].claimed = {}
						end
					end,
				}, "s1-08", { autoNext = onward })
				finish(page)
				t.expect(table.concat(page:problems(), "\n")).toBe("")
				t.expect(page:has("COLLECT")).toBe(not onward)
				t.expect(page:has("Facts.Note")).toBe(onward)
				if onward then
					page:step(5)
					t.expect(host.tickets[2].stageId).toBe("s1-09")
				else
					page:click("Offer.Do")
					page:step(1)
					t.expect(sent(page, "Quests.claimAll")[1].result.ok).toBe(true)
					t.expect(page:has("COLLECTED!")).toBe(true)
					t.expect(page:has("Offer.Do")).toBe(false)
				end
			end
		end)

		t.it("keeps a revive that arrives after the player moved on", function()
			local page, host = lostWave()
			page.server.prompt = function(_, args)
				return { ok = true, data = { skuId = args.skuId } }
			end
			page:click("Revive")
			page:click("Restart")
			page:step(1)
			t.expect(host.tickets[2].stageId).toBe("wave-31")
			page.server:run(
				page.world,
				"Store.grantPurchase",
				{ purchaseId = "late", skuId = "PRODUCT_REVIVE", robux = 49 },
				false
			)
			page:step(1)
			t.expect(#sent(page, "Revive.use")).toBe(0)
			t.expect(page.server.state.profile.commerce.revives).toBe(1)
			t.expect(page:has("Your Wave Revive is saved for the next wave you lose.")).toBe(true)
		end)

		t.it("offers no revive once three are used, or where the shop is closed", function()
			local page = lostWave(function(state)
				state.profile.waves.revives = 3
				state.profile.commerce.revives = 1
			end)
			t.expect(page:has("Revive")).toBe(false)
			page = lostWave(function(state)
				state.flags = table.clone(state.flags)
				state.flags.SHOP_EXPANDED = false
			end)
			t.expect(page:has("Revive")).toBe(false)
		end)

		t.it("walking out of a wave says that the run ends, and ends it", function()
			local page = start({
				state = "rich",
				edit = function(state: any)
					local waves = state.profile.waves
					waves.best, waves.checkpoint, waves.run = 37, 30, 36
				end,
			}, "wave-37")
			page:step(2)
			page:click("Pause")
			t.expect(page:has("START OVER")).toBe(false)
			page:click("Leave")
			t.expect(page:has("This ends your run. You can start again from your last checkpoint.")).toBe(true)
			page:click("Yes")
			page:step(1.5)
			t.expect(page.server.state.profile.waves.run).toBe(0)
		end)

		t.it("has 3x speed with the pass only, and the server accepts it", function()
			for _, owned in { false, true } do
				local page, host = start({
					state = "rich",
					edit = function(state: any)
						state.passes = { PASS_SPEED_3X = owned }
					end,
				}, "s1-01")
				local Rig = page:module("Screens/Battle/Rig")
				page:click("Speed")
				t.expect(Rig.speed).toBe(2)
				page:click("Speed")
				t.expect(Rig.speed).toBe(if owned then 3 else 1)
				for _ = 1, 1200 do
					page:step(0.25)
					if page:has("Results") then
						break
					end
				end
				page:step(2)
				t.expect(host.replays[1].won).toBe(true)
				t.expect(#sent(page, "Battle.finish")).toBe(1) -- never "too fast"
			end
		end)

		t.it("shows skins, and the settings the player saved", function()
			local page = start({
				state = "everything",
				edit = function(state: any)
					state.profile.settings.reducedMotion = true
					state.profile.settings.autoBattle = true
				end,
			}, "s1-01")
			page:step(1)
			local Rig = page:module("Screens/Battle/Rig")
			local rig = Rig.mount(page:find("Battle"))
			t.expect(rig.stage.calm).toBe(true)
			t.expect(rig.controls.auto).toBe(true)
			local worn = 0
			for _ in rig.player.skins do
				worn += 1
			end
			t.expect(worn > 0).toBe(true)
		end)

		t.it("plays the move and the target the player taps", function()
			local page, host = start({
				state = "new",
				edit = function(state: any)
					state.profile.settings.autoBattle = false
					state.profile.settings.storyScenes = false
				end,
			}, "s1-01")
			page:step(2)
			local controls = page:module("Screens/Battle/Rig").mount(page:find("Battle")).controls
			local icon = controls.cards.ATTACK.icon
			t.expect(icon.ImageTransparency).toBe(0)
			page:click("Dock.ATTACK")
			page:click("Targets.B2")
			t.expect(icon.ImageTransparency > 0).toBe(true) -- not this player's turn any more
			finish(page, true)
			t.expect(sent(page, "Battle.finish")[1].args.inputs[1]).toEqual({ slot = "ATTACK", targetId = "B2" })
			t.expect(host.replays[1].ok).toBe(true)
		end)

		t.it("a unit looks like its other form until it changes back, in its skin", function()
			local function check(unitId: string, formId: string, skinId: string)
				local page = start({ state = "everything" }, "s1-05")
				page:step(1)
				local rig = page:module("Screens/Battle/Rig").mount(page:find("Battle"))
				local Sprites = page:module("Battle/Sprites")
				rig.controls:cancel()
				rig.clock:reset()
				local skin = page:module("UI/Tiles").skin(skinId)
				rig.player.skins = { A1 = skin }

				local team = Snapshot.team({ unitId })
				team[1].stats.hp *= 100
				local foes = Snapshot.team({ "iron_monk" })
				foes[1].stats.hp *= 100
				local state = BattleSim.new(team, foes, 1)
				state.units.A1.cooldowns.ULT = 0
				local log: { any } = {}
				local turns = 0
				while turns < 9 do
					for _, e in BattleSim.step(state) do
						table.insert(log, e)
						turns += if e.type == "TURN_END" then 1 else 0
					end
				end
				local looks = {}
				local done = false
				page:run(function()
					rig.player:play(log)
					done = true
				end)
				for _ = 1, 1200 do
					if done then
						break
					end
					page:step(1 / 30)
					local actor = rig.player.actors.A1
					if actor and looks[#looks] ~= actor.sprite.sheetId then
						table.insert(looks, actor.sprite.sheetId)
						t.expect(actor.sprite.skin).toBe(skin)
						t.expect(actor.image.ImageContent).toBe(Sprites.page(actor.sprite, actor.shownPage))
					end
				end
				t.expect(done).toBe(true)
				if looks[1] == unitId then
					table.remove(looks, 1)
				end
				t.expect(looks).toEqual({ formId, unitId })
				t.expect(rig.player.actors.A1.root.Visible).toBe(true)
				t.expect(page.world.errors).toEqual({})
			end
			check("black_wolf", "awakened_wolf", "skin_black_wolf_midnight")
			check("light_hawk", "awakened_hawk", "skin_light_hawk_midnight")
		end)

		t.it("a unit that chases its own launch plays the whole chase", function()
			local page = start({ state = "everything" }, "s1-05")
			page:step(1)
			local rig = page:module("Screens/Battle/Rig").mount(page:find("Battle"))
			rig.controls:cancel()
			rig.clock:reset()
			local team = Snapshot.team({ "black_wolf" })
			local foes = Snapshot.team({ "iron_monk" })
			foes[1].stats.hp *= 100
			local state = BattleSim.new(team, foes, 1, { manual = { A = true } } :: any) :: any
			local events, awaiting = BattleSim.step(state)
			local log = table.clone(events)
			while not awaiting do
				events, awaiting = BattleSim.step(state)
				table.move(events, 1, #events, #log + 1, log)
			end
			events = BattleSim.step(state, { slot = "SKILL", targetId = "B1" })
			table.move(events, 1, #events, #log + 1, log)

			local done = false
			page:run(function()
				rig.player:play(log)
				done = true
			end)
			local longest, facing = 0, true
			for _ = 1, 600 do
				if done then
					break
				end
				page:step(1 / 60)
				local actor = rig.player.actors.A1
				if actor and actor.clip and actor.clip == actor.sprite.moves.CHASE then
					longest = math.max(longest, rig.clock.now - actor.poseAt)
					facing = facing and actor.look == actor.facing
				end
			end
			t.expect(done).toBe(true)
			t.expect(longest > 0.7).toBe(true) -- of 0.8 seconds
			t.expect(facing).toBe(true)
			t.expect(page.world.errors).toEqual({})
		end)

		t.it("a full team combo has a cutscene that a tap skips and Settings turns off", function()
			local ids = { "gale_ronin", "flame_fist", "iron_monk", "venom_shade" }
			-- Seconds the finish takes, and whether the cutscene was there.
			local function finishing(on: boolean, tap: boolean, leave: boolean?): (number, boolean)
				local page = start({
					state = "everything",
					edit = function(state: any)
						state.profile.settings.teamCutscene = on
					end,
				}, "s1-05")
				page:step(1)
				local rig = page:module("Screens/Battle/Rig").mount(page:find("Battle"))
				rig.controls:cancel()
				rig.clock:reset()
				local foes = Snapshot.team(ids)
				for _, foe in foes do
					foe.stats.hp *= 100
				end
				local state = BattleSim.new(Snapshot.team(ids), foes, 1, { manual = { A = true } } :: any) :: any
				local events, awaiting = BattleSim.step(state)
				local log = table.clone(events)
				while not awaiting do
					events, awaiting = BattleSim.step(state)
					table.move(events, 1, #events, #log + 1, log)
				end
				events = BattleSim.step(state, { slot = "ATTACK", targetId = "B1" })
				for _, e in events do
					table.insert(log, e)
					if e.type == "CHAIN_END" then
						break
					end
				end
				local done, began, ended, shown = false, nil :: number?, 0, false
				local playFinish = rig.player.playFinish
				rig.player.playFinish = function(self: any, beat: any)
					began = rig.clock.now
					playFinish(self, beat)
					ended = rig.clock.now
				end
				page:run(function()
					rig.player:play(log)
					done = true
				end)
				for _ = 1, 1200 do
					if done then
						break
					end
					page:step(1 / 60)
					if page:has("AllOut.Skip") then
						shown = true
						t.expect(rig.stage.hud.Visible).toBe(false)
						if leave then
							page:module("Screens/Battle/Rig").reset(rig, nil, nil, false)
							break
						elseif tap then
							page:click("AllOut.Skip")
						end
					end
				end
				t.expect(done).toBe(not leave)
				t.expect(began ~= nil).toBe(true)
				t.expect(page:has("AllOut")).toBe(false)
				t.expect(rig.stage.hud.Visible).toBe(true)
				t.expect(rig.hud.words.Visible).toBe(true)
				for id, actor in rig.player.actors do
					t.expect(actor.root.Visible).toBe(true)
					t.expect(actor.hp).toBe(state.units[id].hp)
				end
				t.expect(page.world.errors).toEqual({})
				return ended - (began or 0), shown
			end
			local full, seen = finishing(true, false)
			t.expect(seen).toBe(true)
			t.expect(full > 1.7 and full < 2.4).toBe(true)
			local skipped, seenToo = finishing(true, true)
			t.expect(seenToo).toBe(true)
			t.expect(skipped < 1).toBe(true)
			local off, never = finishing(false, false)
			t.expect(never).toBe(false)
			t.expect(off < 1).toBe(true)
			finishing(true, false, true) -- left in the middle: everything is back
		end)

		t.it("remembers Auto, so the server knows when it is turned off", function()
			local page = start({ state = "midgame" }, "s1-05")
			page:click("Auto")
			page:step(2)
			local saves = sent(page, "Loadout.setSetting")
			t.expect(#saves).toBe(1)
			t.expect(saves[1].args.key).toBe("autoBattle")
			t.expect(saves[1].args.on).toBe(false)
		end)
	end)

	t.describe("First session", function()
		local function firstTime(state: any)
			local profile = state.profile
			profile.ftue.step = "PROLOGUE"
			profile.roster = {}
			profile.wallet.FREE_GEMS = 0
			profile.teams.presets[1].slots = { "", "", "", "" }
		end

		t.it("goes straight into the prologue, then to town with four units", function()
			local page, host = BattleHost.page({ state = "new", edit = firstTime })
			page:step(1)
			t.expect(host.tickets[1].stageId).toBe("prologue")
			page:step(4)
			t.expect(page.server.state.profile.settings.autoBattle).toBe(true)
			t.expect(page:has("Middle.Auto") and not page:has("AUTO ON")).toBe(true) -- by hand, until Auto is tapped
			finish(page, true)
			t.expect(page:has("YOUR TEAM!")).toBe(true)
			t.expect(page:has("Starter4")).toBe(true)
			t.expect(table.concat(page:problems(), "\n")).toBe("")
			page:click("Go")
			page:step(1.5)
			t.expect(page:module("App/Router").current()).toBe("Home")
			t.expect(page.server.state.profile.ftue.step).toBe("SUMMON")
			t.expect(page:has("Guide")).toBe(true)
			t.expect(#page.world.errors).toBe(0)
		end)

		t.it("has Settings from the very first fight, which waits meanwhile", function()
			local page, host = BattleHost.page({ state = "new", edit = firstTime })
			page:step(1)
			local function problems(): string
				return table.concat(page:problems(), "\n")
			end
			t.expect(page:has("Corner.Settings")).toBe(false) -- one way there, in the pause menu
			page:click("Pause")
			page:click("Body.Settings")
			page:step(0.5)
			t.expect(page:has("reducedMotion.Switch")).toBe(true)
			t.expect(page:has("HowFights")).toBe(false)
			t.expect(problems()).toBe("")
			page:click("reducedMotion.Switch")
			t.expect(page.server.state.profile.settings.reducedMotion).toBe(true)
			page:click("Close")
			page:step(0.5)
			t.expect(page:has("reducedMotion.Switch")).toBe(false)
			t.expect(page:has("PAUSED")).toBe(true)
			t.expect(problems()).toBe("")
			page:click("Resume")
			t.expect(#host.tickets).toBe(1)
			finish(page, true)
			t.expect(page:has("YOUR TEAM!")).toBe(true)
		end)

		t.it("a rejoin before the win starts the prologue again", function()
			for _ = 1, 2 do
				local _, host = BattleHost.page({ state = "new", edit = firstTime })
				t.expect(host.tickets[1].stageId).toBe("prologue")
			end
		end)

		-- Whatever was done before leaving, the hub points at the next thing.
		t.it("every step resumes with something to point at", function()
			local Ftue = require("../../src/shared/Meta/Domains/Ftue")
			local seen = {}
			-- Each step, and how many stages are cleared by then.
			local reached = { SUMMON = 0, STAGE_1 = 0, LEVEL_UP = 1, TEAM_ORDER = 4, GEAR = 6, AWAKEN = 8, QUESTS = 10 }
			for step, from in reached do
				for cleared = from, 10 do
					local target = ""
					local page = Page.new({
						state = "new",
						edit = function(state: any)
							local p = state.profile
							p.ftue.step = step
							for i = 1, cleared do
								p.story.stars[STORY[i]] = 1
							end
							if cleared >= 8 then
								p.wallet.AWAKEN_MAT, p.wallet.GOLD = 25, 500
							end
							local view = Ftue.view(p, Fixtures.ctx({ now = state.now }))
							target = view.target
							seen[view.step] = true
						end,
					})
					page:step(0.5)
					if target ~= "" then
						t.expect(page:module("UI/Anchors").get(target) ~= nil).toBe(true)
						t.expect(page:has("Guide")).toBe(true)
					end
				end
			end
			local steps = 0
			for _ in seen do
				steps += 1
			end
			t.expect(steps >= 10).toBe(true)
		end)
	end)
end
