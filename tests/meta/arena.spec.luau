--!strict
-- Async Arena: teams as text, rivals, tickets, battles, rating, defences,
-- seasons and replays.

local Arena = require("../../src/shared/Meta/Domains/Arena")
local ArenaTeam = require("../../src/shared/Content/ArenaTeam")
local Autoplay = require("../lib/Autoplay")
local BattleSim = require("../../src/shared/BattleSim")
local Calendar = require("../../src/shared/Meta/Calendar")
local Data = require("../../src/shared/Data/Arena")
local Fixtures = require("../lib/MetaFixtures")
local Ftue = require("../../src/shared/Meta/Domains/Ftue")
local Ledger = require("../../src/shared/Meta/Ledger")
local Meta = require("../../src/shared/Meta")
local Replay = require("../../src/shared/Meta/Replay")
local Snapshot = require("../../src/shared/Content/Snapshot")
local Table = require("../../src/shared/Meta/Table")

local OPENS = Ftue.opensAt("ARENA") :: string -- the stage that opens them

return function(t)
	-- Past stage 1-10, team at `level`, first rivals found.
	local function player(level: number?, overrides: any?): (any, any)
		local ctx: any = Fixtures.ctx(overrides)
		local p: any = Fixtures.profile(ctx)
		p.ftue.step = "DONE"
		p.story.stars[OPENS] = 1
		for _, unit in p.roster do
			unit.level = level or 12
		end
		Meta.refresh(p, ctx)
		return p, ctx
	end
	local function run(p: any, ctx: any, name: string, args: any): any
		return (Meta.run(p, ctx, `Arena.{name}`, args))
	end
	local function find(p: any, ctx: any, cards: { any }?)
		assert(run(p, ctx, "setOpponents", { userId = 1, cards = cards or {} }).ok, "no rivals")
	end
	local battles = 0
	local function begin(p: any, ctx: any, stageId: string?, rival: any?): any
		battles += 1
		return run(p, ctx, "begin", {
			stageId = stageId or "arena-2",
			battleId = `b{battles}`,
			seed = battles * 7919,
			rival = rival,
		})
	end
	-- Plays the ticket on Auto and settles it. `won` overrules the result.
	local function settle(p: any, ctx: any, ticket: any, won: boolean?): any
		local inputs = Autoplay(ticket)
		local outcome: any = Replay.run(ticket, inputs)
		return run(p, ctx, "settle", {
			battleId = ticket.battleId,
			won = if won == nil then outcome.won else won,
			maxCombo = outcome.maxCombo,
			chases = outcome.chases,
			rounds = outcome.rounds,
			inputs = inputs,
		})
	end
	local function fight(p: any, ctx: any, won: boolean): any
		find(p, ctx)
		local begun = begin(p, ctx)
		assert(begun.ok, begun.err)
		local result = settle(p, ctx, begun.data, won)
		assert(result.ok, result.err)
		return result.data
	end
	local function card(userId: number, rating: number, power: number?): any
		local team = Arena.teamOf(Data.BOT_TEAMS[4], power or 2800)
		return {
			userId = userId,
			name = `P{userId}`,
			rating = rating,
			power = ArenaTeam.power(team),
			team = team,
			at = 0,
		}
	end

	t.describe("Arena teams", function()
		t.it("come back from text exactly as strong", function()
			local p, ctx = player(17)
			Ledger.grant(p, ctx, { gear = { { defId = "weapon_refined", secondary = "CRIT_RATE" } } }, "test")
			local uid = next(p.gear) :: string
			p.gear[uid].level = 4
			local unit = p.roster.yellow_flash
			unit.weapon, unit.awakening, unit.grade, unit.skin = uid, 2, 3, "skin_yellow_flash_signal"
			local packed = ArenaTeam.pack(p, Fixtures.TEAM)
			t.expect(packed[1]).toBe("yellow_flash:17:2:3:weapon_refined.4.CRIT_RATE::skin_yellow_flash_signal")
			t.expect(ArenaTeam.snapshot(packed)).toEqual(Snapshot.teamFromProfile(p, Fixtures.TEAM))
			t.expect(ArenaTeam.looks(packed)[1])
				.toEqual({ unitId = "yellow_flash", level = 17, awakening = 2, skin = "skin_yellow_flash_signal" })
		end)

		t.it("skip what isn't in the game anymore", function()
			local packed = { "gone_unit:1:0:0:::", "iron_monk:3:0:0:old_sword.2.ATK::", "nonsense" }
			t.expect(#ArenaTeam.looks(packed)).toBe(1)
			t.expect(ArenaTeam.snapshot(packed)[1].stats).toEqual(Snapshot.stats("iron_monk", 3))
		end)

		t.it("lift the weaker side to the allowed gap, whichever it is", function()
			local strong, weak = Arena.teamOf(Data.BOT_TEAMS[1], 4000), Arena.teamOf(Data.BOT_TEAMS[2], 2000)
			local function power(team: any): number
				local total = 0
				for _, unit in team do
					total += Snapshot.power(unit.stats)
				end
				return total
			end
			local a, b, lift = ArenaTeam.fight(strong, weak)
			t.expect(power(a) / power(b)).toBeCloseTo(Data.GAP, 0.01)
			t.expect(lift.A).toBe(0)
			t.expect(lift.B > 0.5).toBe(true)
			a, b, lift = ArenaTeam.fight(weak, strong)
			t.expect(power(b) / power(a)).toBeCloseTo(Data.GAP, 0.01)
			t.expect(lift.B).toBe(0)
			local _, _, none = ArenaTeam.fight(strong, strong)
			t.expect(none).toEqual({ A = 0, B = 0 })
		end)

		t.it("give the attacker about an even fight on Auto", function()
			local dice = BattleSim.Rng.new(9)
			local function roll(): number
				return BattleSim.Rng.float(dice)
			end
			local wins, count = 0, 600
			for seed = 1, count do
				local a, b = ArenaTeam.fight(Arena.bot(1000, 2800, roll).team, Arena.bot(1000, 2800, roll).team)
				local state = BattleSim.run(a, b, seed, { opener = "B", secondSideShield = Data.SHIELD })
				wins += if state.winner == "A" then 1 else 0
			end
			local share = wins / count
			assert(share > 0.46 and share < 0.66, `the attacker wins {share}`)
		end)
	end)

	t.describe("Arena access", function()
		t.it("needs the flag and stage 1-10", function()
			local p, ctx = player(nil, { flags = {} })
			t.expect(run(p, ctx, "setOpponents", { userId = 1, cards = {} }).err).toBe("FEATURE_OFF")
			t.expect(begin(p, ctx).err).toBe("FEATURE_OFF")
			t.expect(run(p, ctx, "setDefence", { slots = {} }).err).toBe("FEATURE_OFF")
			t.expect(p.arena.season).toBe(0)
			ctx.flags = Fixtures.ctx().flags
			p.story.stars = {}
			t.expect(run(p, ctx, "setDefence", { slots = {} }).err).toBe("ARENA_LOCKED")
			t.expect(p.arena.season).toBe(0)
		end)

		t.it("keeps clients away from everything the server decides", function()
			local p, ctx = player()
			for _, name in { "setOpponents", "begin", "settle", "giveUp", "arrive", "defended" } do
				t.expect((Meta.run(p, ctx, `Arena.{name}`, {}, true) :: any).err).toBe("UNKNOWN_ACTION")
			end
		end)
	end)

	t.describe("Arena rivals", function()
		t.it("are training rivals when nobody is there: easier, even, harder", function()
			for _, level in { 8, 12, 30 } do
				local p, ctx = player(level)
				find(p, ctx)
				local mine = Snapshot.teamPower(p, Fixtures.TEAM)
				local names = {}
				t.expect(#p.arena.opponents).toBe(3)
				for i, rival in p.arena.opponents do
					t.expect(rival.userId).toBe(0)
					t.expect(rival.rating).toBe(math.max(Data.FLOOR, 1000 + Data.STEPS[i]))
					t.expect(rival.power).toBe(ArenaTeam.power(rival.team))
					t.expect(rival.power / (mine * Data.BOT_POWER[i])).toBeCloseTo(1, 0.03)
					assert(not names[rival.name], "the same rival twice")
					names[rival.name] = true
				end
			end
		end)

		t.it("are the closest fair players, never yourself or the last one fought", function()
			local p, ctx = player()
			local power = Snapshot.teamPower(p, Fixtures.TEAM)
			local cards = {
				card(1, 1000, power), -- me
				card(2, 910, power),
				card(3, 1005, power),
				card(4, 1095, power),
				card(5, 1000, power * 1.8), -- far too strong
				card(6, 1700, power),
			}
			find(p, ctx, cards)
			local ids = {}
			for i, rival in p.arena.opponents do
				ids[i] = rival.userId
			end
			t.expect(ids).toEqual({ 2, 3, 4 })
			local begun = begin(p, ctx)
			settle(p, ctx, begun.data, true)
			t.expect(#p.arena.opponents).toBe(0)
			find(p, ctx, cards)
			for _, rival in p.arena.opponents do
				t.expect(rival.userId == 3 or rival.userId == 1).toBe(false)
			end
		end)
	end)

	t.describe("Arena battles", function()
		t.it("use a ticket at the start and come back after a crash", function()
			local p, ctx = player()
			find(p, ctx)
			t.expect(begin(p, ctx, "arena-4").err).toBe("RIVAL_GONE")
			local first = begin(p, ctx, "arena-1")
			t.expect(first.ok).toBe(true)
			t.expect(p.arena.tickets).toBe(Data.TICKETS - 1)
			t.expect(first.data.options.opener).toBe("B")
			t.expect(first.data.options.secondSideShield).toBe(Data.SHIELD)

			-- Rejoined: whatever they tap, it is the same battle and the same ticket.
			run(p, ctx, "arrive", {})
			p.teams.presets[1].slots = { "crimson_crow", "", "", "" }
			local again = begin(p, ctx, "arena-3")
			t.expect(again.data).toEqual(first.data)
			t.expect(p.arena.tickets).toBe(Data.TICKETS - 1)

			-- It broke off a second time.
			run(p, ctx, "arrive", {})
			t.expect(p.arena.battle).toBe(nil)
			t.expect(p.arena.losses).toBe(1)
			t.expect(p.arena.rating < 1000).toBe(true)
			t.expect(settle(p, ctx, again.data, true).err).toBe("BATTLE_NOT_FOUND")
		end)

		t.it("can be started twice, not again and again until the luck is right", function()
			local p, ctx = player()
			find(p, ctx)
			begin(p, ctx)
			t.expect(begin(p, ctx).ok).toBe(true)
			t.expect(begin(p, ctx).err).toBe("BATTLE_SPENT")
			run(p, ctx, "arrive", {})
			t.expect(p.arena.battle).toBe(nil)
			t.expect(p.arena.losses).toBe(1)
		end)

		t.it("need new rivals when the team got much stronger since they were found", function()
			local p, ctx = player()
			p.teams.presets[1].slots = { "crimson_crow", "", "", "" }
			find(p, ctx)
			p.teams.presets[1].slots = table.clone(Fixtures.TEAM)
			t.expect(begin(p, ctx).err).toBe("RIVALS_OLD")
			t.expect(p.arena.tickets).toBe(Data.TICKETS)
			find(p, ctx)
			p.roster[Fixtures.TEAM[1]].level += 1 -- one level is fine
			t.expect(begin(p, ctx).ok).toBe(true)
		end)

		t.it("pay once and move the rating", function()
			local p, ctx = player()
			find(p, ctx)
			local ticket = begin(p, ctx).data
			local gold = p.wallet.GOLD
			local result = settle(p, ctx, ticket, true)
			t.expect(result.data.change).toBe(ticket.mode.win)
			t.expect(p.arena.rating).toBe(1000 + ticket.mode.win)
			t.expect(p.arena.best).toBe(p.arena.rating)
			t.expect(p.wallet.GOLD - gold).toBe(100)
			t.expect(p.counters.day.values.BATTLES_WON).toBe(1)
			t.expect(settle(p, ctx, ticket, true).err).toBe("BATTLE_NOT_FOUND")
			t.expect(p.wallet.GOLD - gold).toBe(100)

			find(p, ctx)
			local left = begin(p, ctx).data
			local before = p.arena.rating
			run(p, ctx, "giveUp", { battleId = left.battleId })
			t.expect(p.arena.rating).toBe(before - left.mode.loss)
			t.expect(p.wallet.GOLD - gold).toBe(100)
			t.expect(Arena.tape(p.arena.history[1])).toBe(nil)
		end)

		t.it("allow 5 a day, not more tomorrow", function()
			local p, ctx = player()
			for _ = 1, Data.TICKETS do
				fight(p, ctx, true)
			end
			find(p, ctx)
			t.expect(begin(p, ctx).err).toBe("NO_TICKETS")
			ctx.now += 3 * Calendar.DAY
			Meta.refresh(p, ctx)
			t.expect(p.arena.tickets).toBe(Data.TICKETS)
		end)

		t.it("pay more against stronger rivals, and never go below the floor", function()
			local easyWin, easyLoss = Arena.stakes(1000, 910)
			local hardWin, hardLoss = Arena.stakes(1000, 1090)
			t.expect(easyWin < hardWin).toBe(true)
			t.expect(easyLoss > hardLoss).toBe(true)
			local p, ctx = player()
			for _ = 1, 30 do
				fight(p, ctx, false)
				ctx.now += Calendar.HOUR * 6
				p.arena.tickets = 5
			end
			t.expect(p.arena.rating).toBe(Data.FLOOR)
		end)

		t.it("give the weekly bonus on the 5th win of the week, once", function()
			local p, ctx = player()
			ctx.now = Calendar.nextWeek(ctx.now)
			local gems = 0
			for i = 1, 8 do
				p.arena.tickets = 5
				local data = fight(p, ctx, true)
				t.expect(data.weekly).toBe(i == Data.WEEKLY_WINS)
				gems += data.granted.resources.FREE_GEMS or 0
			end
			t.expect(gems).toBe(50)
		end)

		t.it("say what they did in the log", function()
			local p, ctx = player()
			fight(p, ctx, true)
			local names = {}
			for _, entry in ctx.log do
				names[entry.name] = entry.fields
			end
			t.expect(names.arena_start.rival).toBe("bot")
			t.expect(names.arena_result.won).toBe(true)
		end)
	end)

	t.describe("Arena defence", function()
		t.it("follows the active team until one is picked", function()
			local p, ctx = player()
			p.teams.presets[1].slots = { "crimson_crow", "", "yellow_flash", "" }
			t.expect(Arena.defence(p)).toEqual({ "crimson_crow", "yellow_flash" })
			t.expect(run(p, ctx, "setDefence", { slots = { "orange_fox_ninja" } }).ok).toBe(true)
			t.expect(Arena.defence(p)).toEqual({ "orange_fox_ninja" })
			t.expect(run(p, ctx, "setDefence", { slots = { "jade_empress" } }).err).toBe("UNIT_NOT_OWNED")
			t.expect(run(p, ctx, "setDefence", { slots = { "crimson_crow", "crimson_crow" } }).err)
				.toBe("DUPLICATE_UNIT")
			t.expect(run(p, ctx, "setDefence", { slots = {} }).ok).toBe(true)
			t.expect(#Arena.defence(p)).toBe(2)
		end)

		-- What Lib/ArenaBoard would hold after `n` lost defences.
		local function board(p: any, ctx: any, n: number): any
			local log = {}
			for i = n, math.max(1, n - Data.HISTORY + 1), -1 do
				table.insert(log, {
					n = i,
					record = {
						id = `d{i}`,
						at = ctx.now,
						attack = false,
						won = false,
						change = -4,
						rival = card(50 + i, 1000),
						team = ArenaTeam.pack(p, Fixtures.TEAM),
						seed = 5,
						inputs = "",
						revenged = false,
					},
				})
			end
			return { count = n, log = log, season = p.arena.season, change = -4 * n }
		end

		t.it("takes in every result once, however often it is told", function()
			local p, ctx = player()
			run(p, ctx, "defended", { board = board(p, ctx, 2) })
			t.expect(p.arena.rating).toBe(992)
			t.expect(p.arena.unseen).toBe(2)
			run(p, ctx, "defended", { board = board(p, ctx, 2) })
			t.expect(p.arena.rating).toBe(992)
			t.expect(#p.arena.history).toBe(2)
			run(p, ctx, "defended", { board = board(p, ctx, 14) }) -- more than the list holds
			t.expect(p.arena.rating).toBe(1000 - 14 * 4)
			t.expect(#p.arena.history).toBe(Data.HISTORY)
			t.expect(p.arena.history[1].id).toBe("d14")
			t.expect(p.arena.unseen).toBe(Data.HISTORY)
			Meta.run(p, ctx, "Arena.seen", {}, true)
			t.expect(p.arena.unseen).toBe(0)
		end)

		t.it("last season's results don't touch this season's rating", function()
			local p, ctx = player()
			local old = board(p, ctx, 3)
			old.season -= 1
			run(p, ctx, "defended", { board = old })
			t.expect(p.arena.rating).toBe(1000)
			t.expect(#p.arena.history).toBe(3)
		end)

		t.it("can be answered with one revenge", function()
			local p, ctx = player()
			run(p, ctx, "defended", { board = board(p, ctx, 1) })
			t.expect(Arena.canRevenge(p.arena.history[1])).toBe(true)
			t.expect(begin(p, ctx, "arena-revenge-d1").err).toBe("RIVAL_GONE")
			t.expect(p.arena.tickets).toBe(Data.TICKETS)
			t.expect(begin(p, ctx, "arena-revenge-nope", card(51, 1000)).err).toBe("NO_REVENGE")
			local begun = begin(p, ctx, "arena-revenge-d1", card(51, 1040))
			t.expect(begun.data.mode.kind).toBe("REVENGE")
			t.expect(begun.data.mode.rating).toBe(1040)
			settle(p, ctx, begun.data, true)
			t.expect(begin(p, ctx, "arena-revenge-d1", card(51, 1040)).err).toBe("NO_REVENGE")
		end)
	end)

	t.describe("Arena seasons", function()
		t.it("follow each other, four weeks each, from a Monday", function()
			local season = Data.season(Fixtures.NOW)
			t.expect(season.endsAt - season.startsAt).toBe(28 * Calendar.DAY)
			t.expect(Calendar.weekStart(Calendar.week(season.startsAt))).toBe(season.startsAt)
			t.expect(Data.season(season.endsAt - 1).number).toBe(season.number)
			t.expect(Data.season(season.endsAt).number).toBe(season.number + 1)
			t.expect(Data.season(season.endsAt).startsAt).toBe(season.endsAt)
		end)

		t.it("pay the best tier into the inbox once, even much later", function()
			local p, ctx = player()
			fight(p, ctx, true)
			p.arena.rating, p.arena.best = 1420, 1610
			find(p, ctx)
			begin(p, ctx) -- left open
			ctx.now += 200 * Calendar.DAY
			ctx.flags = {} -- and the Arena was even switched off
			Meta.refresh(p, ctx)
			Meta.refresh(p, ctx)
			t.expect(#p.commerce.inbox).toBe(1)
			local reward = p.commerce.inbox[1].reward
			t.expect(reward.resources.FREE_GEMS).toBe(250)
			t.expect(reward.cosmetics)
				.toEqual({ "title_arena_brawler", "frame_arena_rival", "title_arena_ace", "frame_arena_master" })
			t.expect(p.arena.rating).toBe(1210)
			t.expect(p.arena.best).toBe(1210)
			t.expect(p.arena.battle).toBe(nil)
			t.expect(p.arena.losses).toBe(0)
			ctx.now += 28 * Calendar.DAY
			Meta.refresh(p, ctx)
			t.expect(#p.commerce.inbox).toBe(1) -- no battles, no reward
		end)

		t.it("stay near a tenth of a free player's monthly gems", function()
			local best = Data.seasonReward(#Data.TIERS).resources :: any
			t.expect(best.FREE_GEMS + 4 * 50 <= 550).toBe(true)
			t.expect(Data.tier(0)).toBe(1)
			t.expect(Data.tier(1100)).toBe(2)
			t.expect(Data.tier(9999)).toBe(#Data.TIERS)
		end)
	end)

	t.describe("Arena replays", function()
		t.it("play the same battle again, for both sides", function()
			local p, ctx = player()
			for _ = 1, 3 do
				find(p, ctx)
				local ticket = begin(p, ctx).data
				settle(p, ctx, ticket)
				local record = p.arena.history[1]
				local tape = Arena.tape(record) :: any
				t.expect(tape.ticket.teamA).toEqual(ticket.teamA)
				t.expect(tape.ticket.teamB).toEqual(ticket.teamB)
				t.expect(tape.ticket.mode.kind).toBe("REPLAY")
				local theirs = Arena.defenceRecord(record, record.rival)
				theirs.rival = Table.clone(record.rival)
				theirs.rival.team = record.team
				t.expect(theirs.won).toBe(not record.won)
				t.expect((Arena.tape(theirs) :: any).ticket.teamA).toEqual(ticket.teamA)
			end
		end)

		t.it("are not offered once units have changed", function()
			local p, ctx = player()
			find(p, ctx)
			settle(p, ctx, begin(p, ctx).data)
			local record = p.arena.history[1]
			record.won = not record.won -- as if today's rules decided otherwise
			t.expect(Arena.tape(record)).toBe(nil)
			record.won = not record.won
			record.inputs = "UB4" .. record.inputs
			t.expect(Arena.tape(record)).toBe(nil)
		end)
	end)

	t.describe("Arena spar", function()
		t.it("uses the other player's defence and changes nothing", function()
			local p, ctx = player()
			local other = player(20)
			other.arena.defence = { "crimson_crow" }
			local before = Table.clone(p)
			local result: any = Arena.sparTicket(p, other, "Ann", "arena-spar-2", "b", 3)
			t.expect(result.data.mode.kind).toBe("SPAR")
			t.expect(result.data.teamB[1].defId).toBe("crimson_crow")
			t.expect(#result.data.teamB).toBe(1)
			t.expect(p).toEqual(before)
			t.expect(ctx.log).toEqual({})
		end)
	end)
end
