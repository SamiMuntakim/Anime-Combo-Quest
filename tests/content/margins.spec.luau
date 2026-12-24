--!strict
-- The Margins' content: boons that say what they do and suit somebody, events with
-- honest odds, line-ups and bosses that make a battle.

local ArenaTeam = require("../../src/shared/Content/ArenaTeam")
local BattleSim = require("../../src/shared/BattleSim")
local Cosmetics = require("../../src/shared/Data/Cosmetics")
local Data = require("../../src/shared/Data/Margins")
local MarginFight = require("../../src/shared/Content/MarginFight")
local Mobs = require("../../src/shared/Data/Mobs")
local Panel = require("../lib/Panel")
local SceneRules = require("../lib/SceneRules")
local StageData = require("../../src/shared/Data/Stages")

local BOONS = Data.boons

local function packed(units: { string }): { string }
	local out = {}
	for i, id in units do
		out[i] = `{id}:30:2:0:::`
	end
	return out
end

local function run(kind: string, foes: string, heat: number?): any
	local team = packed(Panel[1].units)
	return {
		id = "1",
		heat = heat or 0,
		team = team,
		power = ArenaTeam.power(team),
		hp = { 1000, 1000, 1000, 1000 },
		boss = foes,
		map = {},
		row = if kind == "BOSS" then #Data.ROWS else 4,
		at = 1,
		step = "FIGHT",
		boons = {},
		met = {},
		marks = {},
		won = 0,
		pages = 0,
		breaks = 0,
		spare = false,
		fight = { kind = kind, foes = foes, seed = 5, begun = true },
	}
end

local function text(at: string, words: string, most: number)
	assert(#words > 0 and #words <= most, `{at}: {#words} letters, room for {most}`)
	assert(not string.find(words, "[{}]"), `{at}: a number is missing in "{words}"`)
	SceneRules.clean(at, words)
end

return function(t)
	t.describe("Boons", function()
		t.it("are about forty, each with a name of its own and true texts for both levels", function()
			assert(#BOONS.good >= 40, `only {#BOONS.good} boons`)
			local names: { [string]: boolean } = {}
			for id, def in BOONS.byId do
				t.expect(def.id).toBe(id)
				assert(not names[def.name], `two boons are called {def.name}`)
				names[def.name] = true
				text(id, def.name, 18)
				for level = 1, BOONS.LEVELS do
					text(id, def.texts[level], 100)
					assert(def.rules[level] or def.extra[level], `{id} does nothing on level {level}`)
				end
				assert(def.bad or def.texts[1] ~= def.texts[2], `{id} doesn't get better`)
				for _, other in def.without or {} do
					assert(BOONS.byId[other], `{id}: no boon {other}`)
				end
			end
		end)

		t.it("suit real teams: each at least three of the panel, and any team most of them", function()
			local suited: { [string]: number } = {}
			for _, team in Panel do
				local facts, n = MarginFight.facts(packed(team.units), {}), 0
				for _, id in BOONS.good do
					if MarginFight.suits(id, facts, {}) then
						n += 1
						suited[id] = (suited[id] or 0) + 1
					end
				end
				assert(n >= 32, `{team.name} can only use {n}`)
			end
			-- One may need what no hero does, if other boons do it.
			local every: any = {}
			for _, id in BOONS.good do
				table.insert(every, { id = id, level = 1 })
			end
			local facts = MarginFight.facts({}, every)
			for _, id in BOONS.good do
				local needs = BOONS.byId[id].needs
				local helped = needs ~= nil and needs.status ~= nil and facts.status[needs.status]
				assert(helped or (suited[id] or 0) >= 3, `{id} suits {suited[id] or 0} teams`)
			end
		end)

		t.it("open the way for others: one that makes Marks makes Mark boons useful", function()
			local team = packed({ "iron_monk", "gale_ronin", "lightning_avenger", "lotus_sage" })
			local facts = MarginFight.facts(team, {})
			t.expect(facts.status.MARK).toBe(nil)
			t.expect(MarginFight.suits("dot_to_dot", facts, {})).toBe(false)
			local with: any = { { id = "red_circle", level = 1 } }
			t.expect(MarginFight.suits("dot_to_dot", MarginFight.facts(team, with), with)).toBe(true)
			t.expect(MarginFight.suits("red_circle", MarginFight.facts(team, with), with)).toBe(false)
		end)
	end)

	t.describe("Events of The Margins", function()
		t.it("are twenty or more, with honest odds and a way out for everyone", function()
			assert(#Data.events.order >= 20, `only {#Data.events.order} events`)
			local remembered: { [string]: boolean }, waits: { [string]: boolean } = {}, {}
			for _, id in Data.events.order do
				local def = Data.events.byId[id]
				text(id, def.name, 24)
				text(id, def.text, 150)
				assert(Mobs.byId[def.who], `{id}: nobody is called {def.who}`)
				assert(#def.options >= 1 and #def.options <= 3, id)
				local free = false
				if def.after then
					waits[def.after] = true
				end
				for _, option in def.options do
					text(id, option.text, 34)
					text(id, option.note, 90)
					free = free or option.needs == nil
					local odds = 0
					for _, result in option.results do
						odds += result.odds or 1
						text(id, result.text, 80)
						local next = 0
						for _, act in result.acts do
							if act.op == "MARK" then
								remembered[act.id :: string] = true
							elseif act.op == "STAIN" and act.id then
								assert(BOONS.byId[act.id].bad, `{id}: {act.id} is no stain`)
							end
							next += if act.op == "FIGHT" or act.op == "OFFER" then 1 else 0
						end
						assert(next <= 1, `{id}: a fight and an offer at once`)
					end
					assert(math.abs(odds - 1) < 1e-9, `{id}: the odds of "{option.text}" add up to {odds}`)
				end
				assert(free, `{id}: somebody could be stuck here`)
			end
			t.expect(remembered).toEqual(waits)
		end)
	end)

	t.describe("Fights of The Margins", function()
		t.it("are there for every line-up, field and boss, at any number of smudges", function()
			for world = 1, MarginFight.WORLDS do
				for i = 1, 10 do
					local foes = `{world}-{i}`
					assert(Data.trim[foes], `{foes} was never measured: lune run tools/margin_check tune`)
					local led = table.find(MarginFight.LED, i) ~= nil
					local ticket = MarginFight.ticket(run(if led then "ELITE" else "FIGHT", foes))
					t.expect(#ticket.teamB > 0 and #ticket.teamB <= 4).toBe(true)
					t.expect(#MarginFight.faces(foes)).toBe(#ticket.teamB)
					for _, unit in ticket.teamB do
						t.expect(unit.stats.hp > 0 and unit.stats.atk >= 0).toBe(true)
					end
				end
			end
			for _, id in Data.fieldOrder do
				text(id, Data.fields[id].name, 20)
				text(id, Data.fields[id].text, 90)
			end
		end)

		t.it("end with a boss that plays to the end, harder with smudges", function()
			assert(#Data.bosses.order >= 5, "too few bosses")
			for _, id in Data.bosses.order do
				local def = Data.bosses.byId[id]
				assert(Data.trim[id], `{id} was never measured`)
				text(id, def.name, 20)
				text(id, def.text, 110)
				text(id, def.tip, 110)
				assert(StageData.get(def.like), `{id}: no stage {def.like}`)
				local ticket, hard = MarginFight.ticket(run("BOSS", id)), MarginFight.ticket(run("BOSS", id, 10))
				local hp = 0
				for i, unit in ticket.teamB do
					assert(hard.teamB[i].stats.hp > unit.stats.hp, id)
					hp += unit.stats.hp
				end
				t.expect(hard.options.secondSideShield).toBe(0.12)
				local state = BattleSim.run(ticket.teamA, ticket.teamB, 3, ticket.options)
				t.expect(state.phase).toBe("ENDED")
				assert(state.round >= 3, `{id} was over in {state.round} rounds`)
			end
		end)

		t.it("get what the boons add to the team, and the HP that is left", function()
			local one = run("FIGHT", "1-1")
			local plain = MarginFight.ticket(one).teamA
			one.hp = { 500, 1000, 1000, 1 }
			one.boons = { { id = "thick_paper", level = 1 }, { id = "encore", level = 2 } }
			local ticket = MarginFight.ticket(one)
			t.expect(ticket.teamA[1].stats.hp > plain[1].stats.hp).toBe(true)
			t.expect(ticket.teamA[1].startShare).toBe(0.5)
			t.expect(#ticket.options.boons.A).toBe(1)
			local state = BattleSim.new(ticket.teamA, ticket.teamB, 1, ticket.options)
			t.expect(state.units.A4.alive and state.units.A4.hp >= 1).toBe(true)
		end)
	end)

	t.describe("The rules of The Margins", function()
		t.it("get harder with each smudge, never easier", function()
			for heat = 1, #Data.HEATS do
				local before, now = Data.rules(heat - 1), Data.rules(heat)
				assert(
					now.foes >= before.foes
						and now.rest <= before.rest
						and now.shield >= before.shield
						and now.stains >= before.stains
						and now.choices <= before.choices
						and now.getUp <= before.getUp
						and now.bossHp >= before.bossHp
						and now.afterFight <= before.afterFight,
					`smudge {heat} makes something easier`
				)
				local changed = false
				for key, value in now :: any do
					changed = changed or value ~= (before :: any)[key]
				end
				assert(changed, `smudge {heat} does nothing`)
				text(`smudge {heat}`, Data.HEATS[heat].text, 90)
			end
		end)

		t.it("pay no gems, and looks that exist", function()
			t.expect((Data.PAGE :: any).FREE_GEMS).toBe(nil)
			for _, milestone in Data.MILESTONES do
				t.expect((milestone.reward.resources or {} :: any).FREE_GEMS).toBe(nil)
				for _, id in milestone.reward.cosmetics or {} do
					t.expect(Cosmetics.byId[id].source).toBe("The Margins")
				end
			end
		end)
	end)
end
