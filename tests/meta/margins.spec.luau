--!strict
-- The Margins, the rules: a run can't be rerolled, its pages are limited, and every
-- way through it comes to an end.

local ArenaTeam = require("../../src/shared/Content/ArenaTeam")
local Counters = require("../../src/shared/Meta/Counters")
local Data = require("../../src/shared/Data/Margins")
local Fixtures = require("../lib/MetaFixtures")
local Ftue = require("../../src/shared/Meta/Domains/Ftue")
local MarginFight = require("../../src/shared/Content/MarginFight")
local Margins = require("../../src/shared/Meta/Domains/Margins")
local Meta = require("../../src/shared/Meta")
local Profile = require("../../src/shared/Meta/Profile")
local Rng = require("../../src/shared/BattleSim/Rng")
local Table = require("../../src/shared/Meta/Table")

local OPENS = Ftue.opensAt("MARGINS") :: string

local function player(seed: number?): (any, any)
	local dice = Rng.new(seed or 1)
	local ctx = Fixtures.ctx({
		roll = function()
			return Rng.float(dice)
		end,
	})
	ctx.flags.MARGINS = true
	local p = Fixtures.profile(ctx)
	p.ftue.step = "DONE"
	for _, id in { "s1-01", "s2-01", "s3-01", "s4-01", OPENS } do
		p.story.stars[id] = 1
	end
	return p, ctx
end

local function act(p: any, ctx: any, name: string, args: any?): any
	return (Meta.run(p, ctx, "Margins." .. name, args or {}, true))
end

local battles = 0
local function begin(p: any, ctx: any, seed: number?): any
	battles += 1
	return (
		Meta.run(p, ctx, "Margins.begin", {
			stageId = Margins.stageId(p.margins.run),
			battleId = `b{battles}`,
			seed = seed or 77,
		})
	)
end

local function settle(p: any, ctx: any, battleId: string, won: boolean, hp: { number }?): any
	return (
		Meta.run(p, ctx, "Margins.settle", {
			battleId = battleId,
			won = won,
			chases = 5,
			rounds = 4,
			hp = hp or { 0.8, 0.5, 0.2, 0 },
		})
	)
end

-- A run that stands before a fight.
local function atFight(p: any, ctx: any, kind: string?, boons: { any }?): any
	assert(act(p, ctx, "start", { heat = 0 }).ok, "no run")
	local run = p.margins.run
	run.offer, run.boons = nil, boons or {}
	run.step, run.row, run.at = "FIGHT", if kind == "BOSS" then #run.map else 1, 1
	run.fight = { kind = kind or "FIGHT", foes = if kind == "BOSS" then run.boss else "1-1", seed = 0, begun = false }
	return run
end

return function(t)
	t.describe("The Margins", function()
		t.it("open with the story and close with the flag", function()
			local p, ctx = player()
			p.story.stars[OPENS] = nil
			t.expect(act(p, ctx, "start", { heat = 0 }).err).toBe("MARGIN_LOCKED")
			p.story.stars[OPENS] = 1
			ctx.flags.MARGINS = false
			t.expect(act(p, ctx, "start", { heat = 0 }).err).toBe("FEATURE_OFF")
			ctx.flags.MARGINS = true
			t.expect(act(p, ctx, "start", { heat = 1 }).err).toBe("BAD_ARGS")
			t.expect(act(p, ctx, "start", { heat = 0 }).ok).toBe(true)
			t.expect(act(p, ctx, "start", { heat = 0 }).err).toBe("MARGIN_RUNNING")
		end)

		t.it("give an older save its place, and keep a run that is on", function()
			local p, ctx = player()
			p.margins = nil
			Profile.upgrade(p, ctx.now)
			t.expect(p.margins.runs).toBe(0)
			act(p, ctx, "start", { heat = 0 })
			local before = Table.clone(p.margins)
			Profile.upgrade(p, ctx.now)
			t.expect(Table.equal(p.margins, before)).toBe(true)
		end)

		t.it("draw a map whose every place can be reached and leads on", function()
			for seed = 1, 60 do
				local p, ctx = player(seed)
				act(p, ctx, "start", { heat = 0 })
				local map = p.margins.run.map
				t.expect(#map).toBe(#Data.ROWS)
				for r = 1, #map - 1 do
					local reached = {}
					for i, place in map[r] do
						assert(#place.to >= 1, "a dead end")
						for _, to in place.to do
							assert(map[r + 1][to] and (math.abs(to - i) <= 1 or #map[r + 1] == 1), "a way to nowhere")
							reached[to] = true
						end
					end
					for i in map[r + 1] do
						assert(reached[i], `nobody gets to {r + 1}-{i}`)
					end
				end
				-- Only worlds the player knows, or the Blank Page's own people.
				for _, row in map do
					for _, place in row do
						if place.foes then
							local world = tonumber(string.match(place.foes, "^%d+")) :: number
							assert(world <= 4 or (world == 10 and place.kind == "FIGHT"), `{place.foes} came too early`)
						end
					end
				end
			end
		end)

		t.it("show the same boons and the same fight again, whatever the player does", function()
			local p, ctx = player()
			act(p, ctx, "start", { heat = 0 })
			local offer = table.clone(p.margins.run.offer)
			t.expect(#offer).toBe(3)
			t.expect(act(p, ctx, "move", { at = 1 }).err).toBe("MARGIN_STEP")
			t.expect(act(p, ctx, "pick", { at = 4 }).err).toBe("BAD_ARGS")
			t.expect(p.margins.run.offer).toEqual(offer)
			t.expect(act(p, ctx, "pick", { at = 2 }).ok).toBe(true)
			t.expect(p.margins.run.boons).toEqual({ { id = offer[2], level = 1 } })
			t.expect(act(p, ctx, "pick", { at = 2 }).err).toBe("MARGIN_STEP")
			t.expect(act(p, ctx, "move", { at = 1 }).data.step).toBe("FIGHT")
			t.expect(act(p, ctx, "move", { at = 1 }).err).toBe("MARGIN_STEP")
			local first = begin(p, ctx, 11)
			local second = begin(p, ctx, 22)
			t.expect(first.data.seed).toBe(11)
			t.expect(second.data.seed).toBe(11)
			t.expect(Table.equal(first.data.teamB, second.data.teamB)).toBe(true)
			-- The first one is over: only the latest battle counts.
			t.expect(settle(p, ctx, first.data.battleId, true).err).toBe("MARGIN_STEP")
			t.expect(settle(p, ctx, second.data.battleId, true).ok).toBe(true)
			t.expect(settle(p, ctx, second.data.battleId, true).err).toBe("MARGIN_STEP")
		end)

		t.it("count a fight that breaks off again and again as lost", function()
			local p, ctx = player()
			atFight(p, ctx)
			for _ = 0, Data.BREAKS do
				t.expect(begin(p, ctx).ok).toBe(true)
			end
			t.expect(begin(p, ctx).err).toBe("MARGIN_SPENT")
			Meta.run(p, ctx, "Margins.forfeit", {})
			t.expect(p.margins.run).toBe(nil)
			t.expect(p.margins.last.won).toBe(false)
		end)

		t.it("never let a device settle, begin or forfeit", function()
			local p, ctx = player()
			atFight(p, ctx)
			for name, args in
				{
					begin = { stageId = "margin-1-1", battleId = "x", seed = 1 },
					settle = { battleId = "x", won = true, chases = 1, rounds = 1, hp = {} },
					leave = { battleId = "x" },
					forfeit = {},
				} :: any
			do
				t.expect(act(p, ctx, name, args).err).toBe("UNKNOWN_ACTION")
			end
		end)

		t.it("carry HP over: some comes back, and who fell gets up", function()
			local p, ctx = player()
			atFight(p, ctx)
			local ticket = begin(p, ctx).data
			local done = settle(p, ctx, ticket.battleId, true, { 1, 0.5, 0.2, 0 })
			local rules = Data.rules(0)
			t.expect(p.margins.run.hp).toEqual({
				1000,
				math.floor(1000 * (0.5 + 0.5 * rules.afterFight) + 0.5),
				math.floor(1000 * (0.2 + 0.8 * rules.afterFight) + 0.5),
				rules.getUp * 1000,
			})
			t.expect(p.margins.run.step).toBe("PICK")
			t.expect(done.data.pages).toBe(1)
			t.expect(done.data.granted.resources.GOLD).toBe(Data.PAGE.GOLD)
			t.expect(Counters.get(p, "life", "BATTLES_WON")).toBe(1)
			t.expect(Counters.get(p, "life", "MAX_COMBO_REACHED")).toBe(0) -- boons would spoil the record
		end)

		t.it("fill pages of the Codex, but not with a boss in borrowed looks", function()
			local p, ctx = player()
			atFight(p, ctx)
			local face = MarginFight.faces("1-1")[1]
			settle(p, ctx, begin(p, ctx).data.battleId, true)
			t.expect(p.codex.beaten[face]).toBe(1)
			local before = table.clone(p.codex.beaten)
			act(p, ctx, "quit")
			atFight(p, ctx, "BOSS")
			settle(p, ctx, begin(p, ctx).data.battleId, true)
			t.expect(p.codex.beaten).toEqual(before)
		end)

		t.it("pay only so many pages a week", function()
			local p, ctx = player()
			atFight(p, ctx)
			p.margins.pages = Data.PAGES_A_WEEK
			local gold = p.wallet.GOLD
			t.expect(settle(p, ctx, begin(p, ctx).data.battleId, true).data.pages).toBe(0)
			t.expect(p.wallet.GOLD).toBe(gold)
			ctx.now += 7 * 86400
			t.expect(Margins.pagesLeft(p, ctx)).toBe(Data.PAGES_A_WEEK)
			Meta.refresh(p, ctx)
			t.expect(p.margins.pages).toBe(0)
			t.expect(p.margins.run ~= nil).toBe(true)
		end)

		t.it("end with a lost fight or by walking out, but not while the Spare Page is there", function()
			local p, ctx = player()
			atFight(p, ctx)
			t.expect(settle(p, ctx, begin(p, ctx).data.battleId, false).data.over).toBe(true)
			t.expect(p.margins.run).toBe(nil)
			atFight(p, ctx, nil, { { id = "spare_page", level = 1 } })
			local ticket = begin(p, ctx, 5).data
			Meta.run(p, ctx, "Margins.leave", { battleId = ticket.battleId })
			t.expect(p.margins.run.hp).toEqual({ 500, 500, 500, 500 })
			local again = begin(p, ctx, 6).data
			t.expect(again.seed).toBe(6)
			t.expect(settle(p, ctx, again.battleId, false).data.over).toBe(true)
			t.expect(p.margins.last.fights).toBe(0)
			act(p, ctx, "seen")
			t.expect(p.margins.last).toBe(nil)
		end)

		t.it("open the next smudge and pay each milestone once", function()
			local p, ctx = player()
			atFight(p, ctx, "BOSS")
			local boss = p.margins.run.boss
			local done = settle(p, ctx, begin(p, ctx).data.battleId, true)
			t.expect(done.data.over).toBe(true)
			t.expect(done.data.granted.cosmetics).toEqual({ "title_margin_doodler" })
			t.expect(p.margins.heat).toBe(1)
			t.expect(p.margins.last.opened).toBe(1)
			t.expect(p.margins.last.milestones).toEqual({ "first" })
			t.expect(Counters.get(p, "life", "MARGINS_WON")).toBe(1)
			for _ = 1, #Data.bosses.order - 1 do
				atFight(p, ctx, "BOSS")
				t.expect(p.margins.run.boss ~= boss).toBe(true) -- new ones first
				done = settle(p, ctx, begin(p, ctx).data.battleId, true)
				t.expect(p.margins.heat).toBe(1) -- the same again opens nothing
			end
			t.expect(p.margins.claimed).toEqual({ first = true, wins5 = true, bosses = true })
			t.expect(p.cosmetics.frame_torn_page ~= nil).toBe(true)
		end)

		t.it("keep the team as it was when the run began", function()
			local p, ctx = player()
			atFight(p, ctx)
			local before = begin(p, ctx).data.teamA
			for _, unit in p.roster do
				unit.level = 30
			end
			t.expect(Table.equal(begin(p, ctx).data.teamA, before)).toBe(true)
		end)

		t.it("rest: heal, or make a boon better, once", function()
			local p, ctx = player()
			local run = atFight(p, ctx, nil, { { id = "encore", level = 1 }, { id = "stain_dull", level = 1 } })
			run.fight, run.step, run.hp = nil, "REST", { 100, 100, 100, 900 }
			t.expect(act(p, ctx, "rest", { grow = "stain_dull" }).err).toBe("BAD_ARGS")
			t.expect(act(p, ctx, "rest", { grow = "snowball" }).err).toBe("BAD_ARGS")
			t.expect(act(p, ctx, "rest", { grow = "encore" }).ok).toBe(true)
			t.expect(p.margins.run.boons[1].level).toBe(2)
			t.expect(act(p, ctx, "rest", {}).err).toBe("MARGIN_STEP")
			p.margins.run.step = "REST"
			act(p, ctx, "rest", {})
			t.expect(p.margins.run.hp).toEqual({ 500, 500, 500, 1000 })
		end)

		t.it("play out every option of every event, and do what its note says", function()
			for _, id in Data.events.order do
				local event = Data.events.byId[id]
				for o, option in event.options do
					for seed = 1, 12 do
						local p, ctx = player(seed)
						local run = atFight(p, ctx, nil, {
							{ id = "encore", level = 1 },
							{ id = "snowball", level = 1 },
							{ id = "high_five", level = 2 },
							{ id = "stain_dull", level = 1 },
						})
						run.fight, run.step, run.event, run.hp = nil, "EVENT", id, { 60, 400, 700, 1000 }
						local wasPages = p.margins.pages
						t.expect(act(p, ctx, "choose", { option = o }).ok).toBe(true)
						t.expect(act(p, ctx, "choose", { option = o }).err).toBe("MARGIN_STEP")
						run = p.margins.run
						for _, hp in run.hp do
							assert(hp >= 50 and hp <= 1000 and hp == math.floor(hp), `{id}: {hp} HP`)
						end
						t.expect(p.margins.pages - wasPages).toBe(run.result.pages)
						local seen = {}
						for _, boon in run.boons do
							assert(not seen[boon.id], `{id}: {boon.id} twice`)
							seen[boon.id] = true
						end
						for _, result in option.results do
							if result.text == run.result.text then
								for _, what in result.acts do
									if what.op == "BOON" then
										local got = Data.boons.byId[run.result.boons[1].id]
										t.expect(got.rarity).toBe(what.rarity)
									end
								end
							end
						end
						local step = act(p, ctx, "go").data.step
						t.expect(step).toBe(if run.fight then "FIGHT" elseif run.offer then "PICK" else "MAP")
					end
				end
			end
		end)

		t.it("lock options that would do nothing", function()
			local p, ctx = player()
			local run = atFight(p, ctx, nil, { { id = "encore", level = 2 } })
			run.fight, run.step, run.event = nil, "EVENT", "copy_shop"
			t.expect(act(p, ctx, "choose", { option = 1 }).err).toBe("BAD_ARGS") -- nothing left to trace
			t.expect(act(p, ctx, "choose", { option = 9 }).err).toBe("BAD_ARGS")
			t.expect(act(p, ctx, "choose", { option = 3 }).ok).toBe(true)
		end)

		t.it("bring back what was remembered", function()
			local p, ctx = player()
			local run = atFight(p, ctx)
			run.fight, run.step, run.marks, run.met = nil, "MAP", { "bob" }, { "sandwich" }
			run.map[2] =
				{ { kind = "EVENT", to = { 1 } }, { kind = "EVENT", to = { 2 } }, { kind = "EVENT", to = { 3 } } }
			act(p, ctx, "move", { at = Margins.ways(run)[1] })
			t.expect(p.margins.run.event).toBe("bob_returns")
		end)

		-- With every step picked at random, at any number of smudges.
		t.it("always come to an end, with boons that suit", function()
			local longest = 0
			for seed = 1, 150 do
				local p, ctx = player(seed)
				local gen = Rng.new(seed * 31)
				p.margins.heat = #Data.HEATS
				act(p, ctx, "start", { heat = Rng.int(gen, 0, #Data.HEATS) })
				local steps = 0
				while p.margins.run do
					steps += 1
					assert(steps < 60, "a run without an end")
					local run = p.margins.run
					local result: any
					if run.step == "PICK" then
						local facts = MarginFight.facts(run.team, run.boons)
						t.expect(#run.offer).toBe(Data.rules(run.heat).choices)
						for _, id in run.offer do
							assert(MarginFight.suits(id, facts, run.boons), `{id} was offered for nothing`)
						end
						result = act(p, ctx, "pick", { at = Rng.int(gen, 0, #run.offer) })
					elseif run.step == "MAP" then
						local ways = Margins.ways(run)
						result = act(p, ctx, "move", { at = ways[Rng.int(gen, 1, #ways)] })
					elseif run.step == "EVENT" then
						repeat
							result = act(p, ctx, "choose", { option = Rng.int(gen, 1, 3) })
						until result.ok
					elseif run.step == "RESULT" then
						result = act(p, ctx, "go")
					elseif run.step == "REST" then
						result = act(p, ctx, "rest", {})
					else
						local ticket = begin(p, ctx)
						assert(ticket.ok, ticket.err)
						local hp = {}
						for i = 1, 4 do
							hp[i] = if Rng.chance(gen, 0.2) then 0 else Rng.float(gen)
						end
						result = settle(p, ctx, ticket.data.battleId, Rng.chance(gen, 0.97), hp)
					end
					assert(result.ok, result.err)
					longest = math.max(longest, #run.boons)
					t.expect(p.margins.pages <= Data.PAGES_A_WEEK).toBe(true)
				end
				t.expect(p.margins.runs).toBe(1)
			end
			assert(longest >= 6, "runs give too few boons")
		end)

		t.it("read teams back that were packed for a run", function()
			local p, ctx = player()
			act(p, ctx, "start", { heat = 0 })
			t.expect(#ArenaTeam.looks(p.margins.run.team)).toBe(4)
			t.expect(p.margins.run.power > 0).toBe(true)
		end)
	end)
end
