--!strict
-- How hard The Margins are, on Auto. Runs go through the real rules (Meta/Domains/
-- Margins) and the real battles, with teams of tests/lib/Panel at a certain power.
-- Players who aim their moves do better than these numbers.
--   lune run tools/margin_check                       whole runs: weak, median, strong
--   lune run tools/margin_check runs [runs=40] [smudges=0]
--   lune run tools/margin_check boons [battles=30]    what each boon is worth in a fight
--   lune run tools/margin_check boons 30 chains       the same beside two boons for long chains
--   lune run tools/margin_check bosses [battles=60]   how often each boss is won
--   lune run tools/margin_check tune [BOSS]           makes Data/Margins/Trim (or measures
--                                                     only FIGHT, ELITE or BOSS again)

local fs = require("@lune/fs")
local process = require("@lune/process")

local BattleSim = require("../src/shared/BattleSim")
local Data = require("../src/shared/Data/Margins")
local Ladder = require("../tests/lib/Ladder")
local MarginFight = require("../src/shared/Content/MarginFight")
local Margins = require("../src/shared/Meta/Domains/Margins")
local MetaFixtures = require("../tests/lib/MetaFixtures")
local Panel = require("../tests/lib/Panel")
local StageData = require("../src/shared/Data/Stages")
local State = require("../src/shared/Meta/State/Margins")

local OUT = "src/shared/Data/Margins/Trim.luau"
local MEDIAN = 5000

local function argument(i: number, default: number): number
	return tonumber(process.args[i]) or default
end

---------------------------------------------------------------------------
-- Teams
---------------------------------------------------------------------------

-- As text (Content/ArenaTeam), as an ordinary player has it on this step of the ladder.
local function packed(units: { string }, power: number): { string }
	local step = Ladder.stepFor(units, power)
	local options = Ladder.options(step)
	local gear = Ladder.gear(step)
	local out = {}
	for i, id in units do
		local weapon = if gear then `weapon_{gear.quality}.{gear.plus}.CRIT_RATE` else ""
		local charm = if gear then `charm_hp_{gear.quality}.{gear.plus}.DEF` else ""
		out[i] = `{id}:{options.level}:{options.awakening}:0:{weapon}:{charm}:`
	end
	return out
end

-- A run at its first step, with this team and the story won up to chapter `chapter`.
local function newRun(units: { string }, power: number, heat: number, seed: number, chapter: number): (any, any)
	local dice = BattleSim.Rng.new(seed)
	local ctx = MetaFixtures.ctx({
		roll = function()
			return BattleSim.Rng.float(dice)
		end,
	})
	local p = MetaFixtures.profile(ctx, nil, units)
	for i = 1, chapter do
		for _, id in StageData.chapters[i].stages do
			p.story.stars[id] = 1
		end
	end
	p.ftue.step = "DONE"
	p.margins.heat = heat
	local started: any = Margins.actions.start.run(p, ctx, { heat = heat })
	assert(started.ok, started.err)
	local run = p.margins.run :: State.Run
	run.team = packed(units, power)
	run.power = Ladder.power(units, Ladder.stepFor(units, power))
	return p, ctx
end

---------------------------------------------------------------------------
-- Whole runs
---------------------------------------------------------------------------

export type Report = {
	won: boolean,
	row: number,
	rounds: number,
	fights: number,
	boons: { string },
	boss: string,
	lostTo: string,
	hp: number,
}

local RARE = { PENCIL = 1, INK = 2, GOLD = 3 }

local function average(hp: { number }): number
	local sum = 0
	for _, one in hp do
		sum += one / 1000 / #hp
	end
	return sum
end

-- `thinks`: takes the boon that goes best with those it has, and rests when tired.
-- Otherwise everything is picked blindly.
local function pickBoon(run: State.Run, thinks: boolean, roll: () -> number): number
	local offer = run.offer or {}
	if #offer == 0 then
		return 0
	elseif not thinks then
		return math.floor(roll() * #offer) + 1
	end
	local best, most = 1, -1
	for i, id in offer do
		local def = Data.boons.byId[id]
		local worth = (RARE :: any)[def.rarity] :: number
		for _, own in run.boons do
			worth += if Data.boons.byId[own.id].theme == def.theme then 0.6 else 0
		end
		if worth > most then
			best, most = i, worth
		end
	end
	return best
end

local function pickWay(run: State.Run, thinks: boolean, roll: () -> number): number
	local ways = Margins.ways(run)
	if not thinks then
		return ways[math.floor(roll() * #ways) + 1]
	end
	local hp = average(run.hp)
	local want = if hp < 0.45
		then { REST = 3, EVENT = 2, FIGHT = 1, ELITE = 0 }
		else { ELITE = if hp > 0.75 then 3 else 0, FIGHT = 2, EVENT = 1, REST = 1 }
	local best, most = ways[1], -1
	for _, at in ways do
		local worth = (want :: any)[run.map[run.row + 1][at].kind] or 0
		if worth > most then
			best, most = at, worth
		end
	end
	return best
end

local function playRun(p: any, ctx: any, thinks: boolean): Report
	local roll = ctx.roll
	local report: Report =
		{ won = false, row = 0, rounds = 0, fights = 0, boons = {}, boss = p.margins.run.boss, lostTo = "", hp = 0 }
	local function act(name: string, args: any): any
		local result: any = Margins.actions[name].run(p, ctx, args)
		assert(result.ok, `{name}: {result.err}`)
		return result.data
	end
	while p.margins.run do
		local run = p.margins.run :: State.Run
		if run.step == "PICK" then
			act("pick", { at = pickBoon(run, thinks, roll) })
		elseif run.step == "MAP" then
			act("move", { at = pickWay(run, thinks, roll) })
		elseif run.step == "EVENT" then
			local event, can = Data.events.byId[run.event :: string], {}
			for i, option in event.options do
				if Margins.allowed(run, option) then
					table.insert(can, i)
				end
			end
			act("choose", { option = can[math.floor(roll() * #can) + 1] })
		elseif run.step == "RESULT" then
			act("go", {})
		elseif run.step == "REST" then
			local grow = nil
			for _, own in run.boons do
				if own.level < Data.boons.LEVELS and not Data.boons.byId[own.id].bad then
					grow = own.id
				end
			end
			act("rest", { grow = if thinks and average(run.hp) < 0.75 then nil else grow })
		else
			local seed = math.floor(roll() * 1e6)
			local ticket = act("begin", { stageId = Margins.stageId(run), battleId = "b", seed = seed })
			local state = BattleSim.run(ticket.teamA, ticket.teamB, ticket.seed, ticket.options)
			local hp = {}
			for i, id in state.sides.A do
				hp[i] = math.max(0, state.units[id].hp / state.units[id].maxHp)
			end
			report.rounds += state.round
			report.fights += 1
			report.row = run.row
			local fight = run.fight :: State.Fight
			report.boons = {}
			for _, own in run.boons do
				table.insert(report.boons, own.id)
			end
			local won = state.winner == "A"
			act("settle", { battleId = "b", won = won, chases = 0, rounds = state.round, hp = hp })
			if won and fight.kind == "BOSS" then
				report.won, report.hp = true, average(hp :: any) * 1000
			elseif not won then
				report.lostTo = fight.foes
			end
		end
	end
	return report
end

local function runs(count: number, heat: number)
	print(`{count} runs for each team, {heat} smudges. Won: picks blindly / thinks a little`)
	for _, class in { { "weak", 2500, 4 }, { "median", MEDIAN, 4 }, { "strong", 10000, 6 } } :: { { any } } do
		local all = { { won = 0, n = 0, rounds = 0, fights = 0 }, { won = 0, n = 0, rounds = 0, fights = 0 } }
		local line = {}
		local lost: { [string]: number }, rows: { [number]: number } = {}, {}
		for t, team in Panel do
			local share = {}
			for policy = 1, 2 do
				local sum, won = all[policy], 0
				for i = 1, count do
					local p, ctx = newRun(team.units, class[2], heat, t * 1000 + i * 7919 + policy, class[3])
					local report = playRun(p, ctx, policy == 2)
					won += if report.won then 1 else 0
					sum.rounds += report.rounds
					sum.fights += report.fights
					if not report.won then
						lost[report.lostTo] = (lost[report.lostTo] or 0) + 1
						rows[report.row] = (rows[report.row] or 0) + 1
					end
				end
				sum.won += won
				sum.n += count
				share[policy] = string.format("%d", won / count * 100)
			end
			table.insert(line, `{team.name} {share[1]}/{share[2]}`)
		end
		print(
			string.format(
				"\n%-7s power %5d   %d%% / %d%%   %.1f fights, %.1f rounds each",
				class[1],
				class[2],
				all[1].won / all[1].n * 100,
				all[2].won / all[2].n * 100,
				all[2].fights / all[2].n,
				all[2].rounds / all[2].fights
			)
		)
		print("  " .. table.concat(line, ", "))
		local worst = {}
		for foes in lost do
			table.insert(worst, foes)
		end
		table.sort(worst, function(a, b)
			return lost[a] > lost[b]
		end)
		local told = {}
		for i = 1, math.min(8, #worst) do
			table.insert(told, `{worst[i]} {lost[worst[i]]}`)
		end
		local where = {}
		for row = 1, #Data.ROWS do
			table.insert(where, `{row}:{rows[row] or 0}`)
		end
		print(`  lost to {table.concat(told, ", ")}`)
		print(`  lost on row {table.concat(where, " ")}`)
	end
end

---------------------------------------------------------------------------
-- Single fights
---------------------------------------------------------------------------

local function bare(units: { string }, power: number, boons: { State.Boon }): State.Run
	return {
		id = "1",
		heat = 0,
		team = packed(units, power),
		power = Ladder.power(units, Ladder.stepFor(units, power)),
		hp = table.create(#units, 1000),
		boss = "",
		map = {},
		row = 5,
		at = 1,
		step = "FIGHT",
		boons = boons,
		met = {},
		marks = {},
		won = 0,
		pages = 0,
		breaks = 0,
		spare = false,
	}
end

-- How a fight went, from -1 (nobody of theirs was scratched) to 1 (nobody of ours).
local function score(run: State.Run, kind: string, foes: string, field: string?, seed: number, by: number): number
	run.fight = { kind = kind, foes = foes, field = field, seed = seed, begun = true }
	local ticket = MarginFight.ticket(run)
	for _, unit in ticket.teamB do
		unit.stats.hp *= by
		unit.stats.atk *= by
	end
	local state = BattleSim.run(ticket.teamA, ticket.teamB, seed, ticket.options)
	local left = { A = 0, B = 0 }
	for side, ids in state.sides :: any do
		for _, id in ids do
			left[side] += state.units[id].hp / state.units[id].maxHp / #ids
		end
	end
	return left.A - left.B
end

local MIXED = { "1-1", "2-3", "3-4", "4-2", "10-6", "2-7", "3-8", "10-1" }

-- What a boon is worth: how much better hard fights go with it, in points of HP. Many
-- only shine in long chains: `beside` is what the team has already.
local function boons(battles: number, beside: { State.Boon })
	local teams = {}
	for _, team in Panel do
		local run = bare(team.units, MEDIAN, {})
		run.row = 9 -- a hard one, or every fight would go well anyway
		local much = if #beside > 0 then 1.9 else 1.5
		local function mean(own: { State.Boon }): number
			local sum: any = 0
			run.boons = own
			for i = 1, battles do
				sum += score(run, "FIGHT", MIXED[i % #MIXED + 1], nil, i * 7919, much) / battles
			end
			return sum
		end
		table.insert(teams, { name = team.name, run = run, mean = mean, base = mean(beside) })
	end
	local lines: { any } = {}
	for id, def in Data.boons.byId do
		local text = string.format("%-16s %-6s %-6s", id, def.rarity, def.theme)
		local sort = 0
		for level = 1, if def.bad then 1 else Data.boons.LEVELS do
			local sum: number, n, low, high = 0, 0, math.huge, -math.huge
			for _, team in teams do
				local facts = MarginFight.facts(team.run.team, beside)
				if MarginFight.suits(id, facts, beside) then
					local own = table.clone(beside)
					table.insert(own, { id = id, level = level })
					local gain = (team.mean(own) - team.base) * 100
					sum += gain
					n += 1
					low, high = math.min(low, gain), math.max(high, gain)
				end
			end
			if n > 0 then
				text ..= string.format("  | level %d %+5.1f (%+4.0f to %+4.0f) %2d teams", level, sum / n, low, high, n)
				sort = if level == 1 then sum / n else sort
			end
		end
		table.insert(lines, { text = text, sort = sort })
	end
	table.sort(lines, function(a: any, b: any)
		return a.sort > b.sort
	end)
	for _, line in lines do
		print(line.text)
	end
end

-- Won with a few boons, as it is at the end of a run.
local function bosses(battles: number)
	for _, id in Data.bosses.order do
		local told = {}
		local total = 0
		for t, team in Panel do
			local won = 0
			for i = 1, battles do
				local p, ctx = newRun(team.units, MEDIAN, 0, t * 100 + i * 7919, 4)
				local run = p.margins.run :: State.Run
				for _ = 1, 5 do
					Margins.actions.pick.run(p, ctx, { at = 1 })
					run.step, run.offer = "PICK", nil
					local left = {}
					for _, boon in Data.boons.good do
						if MarginFight.suits(boon, MarginFight.facts(run.team, run.boons), run.boons) then
							table.insert(left, boon)
						end
					end
					run.offer = { left[math.floor(ctx.roll() * #left) + 1] }
				end
				run.hp = table.create(#team.units, 850)
				run.row = #Data.ROWS
				won += if score(run, "BOSS", id, nil, i * 7919, 1) > 0 then 1 else 0
			end
			total += won / battles / #Panel
			table.insert(told, string.format("%s %d", team.name, won / battles * 100))
		end
		print(string.format("%-14s %3d%%   %s", id, total * 100, table.concat(told, ", ")))
	end
end

---------------------------------------------------------------------------
-- Trims
---------------------------------------------------------------------------

-- How much stronger than usual these have to be made to be an even fight.
local function even(kind: string, foes: string, battles: number): number
	local low, high = 0.3, 5
	for _ = 1, 7 do
		local middle = math.sqrt(low * high)
		local sum = 0
		for _, team in Panel do
			local run = bare(team.units, MEDIAN, {})
			run.row = if kind == "BOSS" then #Data.ROWS else 5
			for i = 1, battles do
				sum += if score(run, kind, foes, nil, i * 104729, middle) > 0 then 1 else -1
			end
		end
		if sum > 0 then
			low = middle
		else
			high = middle
		end
	end
	return math.sqrt(low * high)
end

local function tune()
	local lines: { string } = {}
	local only = process.args[2]
	local function group(kind: string, list: { string }, battles: number)
		if only and only ~= kind then
			for _, foes in list do
				table.insert(lines, string.format('\t["%s"] = %.2f,', foes, Data.trim[foes] or 1))
			end
			return
		end
		local found, middle = {}, 0
		for i, foes in list do
			found[i] = even(kind, foes, battles)
			middle += math.log(found[i]) / #list
		end
		middle = math.exp(middle)
		for i, foes in list do
			local trim = (Data.trim[foes] or 1) * found[i] / middle
			table.insert(lines, string.format('\t["%s"] = %.2f,', foes, trim))
		end
		print(`{kind}: even at {string.format("%.2f", middle)}`)
	end
	local ordinary, led = {}, {}
	for world = 1, MarginFight.WORLDS do
		for _, i in MarginFight.ORDINARY do
			table.insert(ordinary, `{world}-{i}`)
		end
		for _, i in MarginFight.LED do
			table.insert(led, `{world}-{i}`)
		end
	end
	group("FIGHT", ordinary, 5)
	group("ELITE", led, 8)
	group("BOSS", table.clone(Data.bosses.order), 12)
	fs.writeFile(
		OUT,
		"--!strict\n"
			.. "-- Written by `lune run tools/margin_check tune`; don't edit. How strong each line-up\n"
			.. "-- of The Margins is made (HP and ATK), so that all of a kind are equally hard: those\n"
			.. "-- of a world (Content/MarginFight.lineup), then the bosses. One that isn't here has 1.\n\n"
			.. "return table.freeze({\n"
			.. table.concat(lines, "\n")
			.. "\n} :: { [string]: number })\n"
	)
end

local mode = process.args[1] or "runs"
if mode == "boons" then
	boons(
		argument(2, 30),
		if process.args[3] == "chains"
			then { { id = "any_which_way", level = 1 }, { id = "red_circle", level = 1 } }
			else {}
	)
elseif mode == "bosses" then
	bosses(argument(2, 60))
elseif mode == "tune" then
	tune()
else
	runs(argument(2, 40), argument(3, 0))
end
