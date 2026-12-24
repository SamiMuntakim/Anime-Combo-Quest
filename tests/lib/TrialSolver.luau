--!strict
-- Tries what a player could do in a Combo Trial and counts what works. Used by
-- tools/trial_check and by the tests, which only play the solutions already found.

local BattleSim = require("../../src/shared/BattleSim")
local Replay = require("../../src/shared/Meta/Replay")
local TrialFight = require("../../src/shared/Content/TrialFight")
local Trials = require("../../src/shared/Data/Trials")

type Trial = Trials.Trial
type State = BattleSim.BattleState

export type Solution = { order: string, line: string } -- `line`: see Replay.pack
export type Report = {
	orders: number, -- that a player can pick
	solvingOrders: number, -- orders with at least one way to solve it
	share: number, -- of random play that solves it, 0 to 1
	exact: boolean, -- every line was tried; if not, `share` is a sample
	solution: Solution?,
}

local TrialSolver = {}

local MAX_NODES = 400_000 -- battles forked per trial before it samples instead
local SAMPLES = 6000

-- "123" -> every order of those digits.
function TrialSolver.orders(trial: Trial): { string }
	if trial.pick == "MOVES" then
		return { TrialFight.order(trial) }
	end
	local out: { string } = {}
	local function add(prefix: string, rest: string)
		if rest == "" then
			table.insert(out, prefix)
		end
		for i = 1, #rest do
			add(prefix .. string.sub(rest, i, i), string.sub(rest, 1, i - 1) .. string.sub(rest, i + 1))
		end
	end
	add("", TrialFight.order(trial))
	return out
end

type Spot = { state: State, judge: TrialFight.Judge, awaiting: BattleSim.Awaiting? }

-- Plays on until the player has to choose, or the trial is decided.
local function advance(spot: Spot, input: any): Spot
	local first = true
	repeat
		local events, awaiting = BattleSim.step(spot.state, if first then input else nil)
		first = false
		spot.awaiting = awaiting
		TrialFight.watch(spot.judge, events, spot.state)
	until awaiting or spot.judge.status ~= "OPEN"
	return spot
end

local function begin(trial: Trial, order: string, atk: number?): Spot
	local ticket = TrialFight.ticket(trial, order)
	for _, unit in ticket.teamA do
		unit.stats.atk = math.floor(unit.stats.atk * (atk or 1))
	end
	local state = BattleSim.new(ticket.teamA, ticket.teamB, ticket.seed, ticket.options)
	return advance({ state = state, judge = TrialFight.judge(trial), awaiting = nil }, nil)
end

local function choices(awaiting: BattleSim.Awaiting): { any }
	local out: { any } = {}
	for _, action in awaiting.actions do
		if #action.targets == 0 then
			table.insert(out, { slot = action.slot })
		end
		for _, id in action.targets do
			table.insert(out, { slot = action.slot, targetId = id })
		end
	end
	return out
end

-- The whole battle on Auto. `atk` multiplies the team's ATK, to see how much
-- slack there is.
function TrialSolver.auto(trial: Trial, order: string, atk: number?): boolean
	return TrialSolver.play(trial, { order = order, line = "" }, atk)
end

-- Plays a line; a line that ends early goes on with Auto. When the player only
-- picks the order there is no line: the team fights by itself.
function TrialSolver.play(trial: Trial, solution: Solution, atk: number?): boolean
	local spot = begin(trial, solution.order, atk)
	local line = Replay.unpack(solution.line)
	local at = 0
	while spot.judge.status == "OPEN" do
		at += 1
		local input = line[at]
		if input then
			local legal = false
			for _, choice in choices(spot.awaiting :: any) do
				legal = legal or (choice.slot == input.slot and choice.targetId == input.targetId)
			end
			if not legal then
				return false
			end
		end
		advance(spot, input or TrialFight.auto(spot.state, spot.awaiting :: any))
	end
	return spot.judge.status == "MET"
end

-- The inputs of a whole battle, as the client would send them.
function TrialSolver.inputs(trial: Trial, solution: Solution): { Replay.Input }
	local ticket = TrialFight.ticket(trial, solution.order)
	local state = BattleSim.new(ticket.teamA, ticket.teamB, ticket.seed, ticket.options)
	local line = Replay.unpack(solution.line)
	local out: { Replay.Input } = {}
	local awaiting: BattleSim.Awaiting? = nil
	while state.phase ~= "ENDED" do
		local input: Replay.Input? = nil
		if awaiting then
			local mine = line[#out + 1] or TrialFight.auto(state, awaiting)
			input = mine
			table.insert(out, mine)
		end
		local _
		_, awaiting = BattleSim.step(state, input :: any)
	end
	return out
end

local MOST = 30 -- percent

-- How much weaker and stronger the team can get, in percent of ATK, with the
-- solution still working. 30 is as far as it looks.
function TrialSolver.slack(trial: Trial, solution: Solution): (number, number)
	local function reach(sign: number): number
		local at = 0
		while at < MOST and TrialSolver.play(trial, solution, 1 + sign * (at + 5) / 100) do
			at += 5
		end
		return at
	end
	return reach(-1), reach(1)
end

local KEEP = 40 -- solutions to compare

-- The one most likely to survive a balance change; the shorter one when equal.
local function sturdiest(trial: Trial, found: { Solution }): Solution?
	table.sort(found, function(a: Solution, b: Solution): boolean
		if #a.line ~= #b.line then
			return #a.line < #b.line
		end
		return a.order .. a.line < b.order .. b.line
	end)
	local best: Solution? = nil
	local bestSlack = -1
	for i = 1, math.min(#found, KEEP) do
		local down, up = TrialSolver.slack(trial, found[i])
		-- When equal, better too strong for the trial than just strong enough.
		local value = math.min(down, up) * 100 + down
		if value > bestSlack then
			best, bestSlack = found[i], value
		end
	end
	return best
end

function TrialSolver.solve(trial: Trial): Report
	local orders = TrialSolver.orders(trial)
	local report: Report = { orders = #orders, solvingOrders = 0, share = 0, exact = true, solution = nil }
	local solutions: { Solution } = {}
	if trial.pick == "ORDER" then
		for _, order in orders do
			if TrialSolver.auto(trial, order) then
				table.insert(solutions, { order = order, line = "" })
			end
		end
		report.solvingOrders = #solutions
		report.share = #solutions / #orders
		report.solution = sturdiest(trial, solutions)
		return report
	end

	local nodes = 0
	local line: { any } = {}
	local function found(order: string)
		if #solutions < 5000 then
			table.insert(solutions, { order = order, line = Replay.pack(line) })
		end
	end
	local function search(spot: Spot, order: string): number
		if spot.judge.status ~= "OPEN" then
			if spot.judge.status == "MET" then
				found(order)
				return 1
			end
			return 0
		end
		if nodes > MAX_NODES then
			return 0
		end
		local options = choices(spot.awaiting :: any)
		local sum = 0
		for _, input in options do
			nodes += 1
			local nextSpot =
				{ state = BattleSim.fork(spot.state, 1), judge = TrialFight.copy(spot.judge), awaiting = nil :: any }
			line[#line + 1] = input
			sum += search(advance(nextSpot, input), order)
			line[#line] = nil
		end
		return sum / #options
	end
	for _, order in orders do
		local share = search(begin(trial, order), order)
		report.share += share / #orders
		report.solvingOrders += if share > 0 then 1 else 0
	end
	if nodes > MAX_NODES then
		-- Too many lines: play at random, many times.
		report.exact, report.share, report.solvingOrders = false, 0, 0
		local dice = BattleSim.Rng.new(77)
		local solving: { [string]: boolean } = {}
		for _ = 1, SAMPLES do
			local order = orders[BattleSim.Rng.int(dice, 1, #orders)]
			local spot = begin(trial, order)
			table.clear(line)
			while spot.judge.status == "OPEN" do
				local options = choices(spot.awaiting :: any)
				local input = options[BattleSim.Rng.int(dice, 1, #options)]
				table.insert(line, input)
				advance(spot, input)
			end
			if spot.judge.status == "MET" then
				report.share += 1 / SAMPLES
				found(order)
				if not solving[order] then
					solving[order] = true
					report.solvingOrders += 1
				end
			end
		end
	end
	report.solution = sturdiest(trial, solutions)
	return report
end

return TrialSolver
