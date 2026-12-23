--!strict
-- What every Combo Trial is like, and proof that it can be solved.
--
--   lune run tools/trial_check              all of them, with the saved solutions
--   lune run tools/trial_check t3           only those whose id starts with "t3"
--   lune run tools/trial_check solve [t3]   looks for solutions again and saves
--                                           them in tests/lib/TrialSolutions
--
-- Run it after changing a trial, a unit or a rule. The tests replay the saved
-- solutions; when a balance change breaks some, `solve` finds new ones. It only
-- fails when no way is left, and then the trial itself has to change.
--
-- share   how often random play (order and moves) solves it
-- orders  orders that can solve it, of all the player can pick
-- auto    whether Auto solves it in the order it starts with
-- slack   the saved solution still works with this much less and more ATK

local fs = require("@lune/fs")
local process = require("@lune/process")

local TrialFight = require("../src/shared/Content/TrialFight")
local TrialSolver = require("../tests/lib/TrialSolver")
local Trials = require("../src/shared/Data/Trials")

local FILE = "tests/lib/TrialSolutions.luau"

local solving = process.args[1] == "solve"
local wanted = (if solving then process.args[2] else process.args[1]) or ""

local saved: { [string]: TrialSolver.Solution } = if fs.isFile(FILE)
	then table.clone((require :: any)("../tests/lib/TrialSolutions"))
	else {}

local function slack(trial: Trials.Trial, solution: TrialSolver.Solution): string
	local down, up = TrialSolver.slack(trial, solution)
	return `-{down}% +{up}%`
end

local broken: { string } = {}
local set = 0
for _, id in Trials.order do
	local trial = Trials.byId[id]
	if string.sub(id, 1, #wanted) ~= wanted then
		continue
	end
	if trial.set ~= set then
		set = trial.set
		print(`\n{set}. {Trials.sets[set].name}`)
	end
	local report = TrialSolver.solve(trial)
	local auto = TrialSolver.auto(trial, TrialFight.order(trial))
	if solving then
		saved[id] = report.solution :: any
	end
	local solution = saved[id]
	local works = solution ~= nil and TrialSolver.play(trial, solution)
	local note = ""
	if not report.solution then
		note = "  NO SOLUTION"
	elseif not works then
		note = "  SAVED SOLUTION IS BROKEN: run solve"
	elseif auto and trial.set > 1 then
		note = "  AUTO SOLVES IT"
	end
	if note ~= "" then
		table.insert(broken, `{id} {trial.name}`)
	end
	print(
		string.format(
			"%s  %-24s %-5s  share %5.1f%%%s  orders %2d/%-2d  auto %-3s  slack %-10s  %s%s",
			id,
			trial.name,
			trial.pick,
			report.share * 100,
			if report.exact then " " else "~",
			report.solvingOrders,
			report.orders,
			if auto then "yes" else "no",
			if works then slack(trial, solution) else "-",
			if solution then `{solution.order} {solution.line}` else "",
			note
		)
	)
end

if solving then
	local lines = {
		"--!strict",
		"-- A way to solve every Combo Trial. Written by `lune run tools/trial_check solve`;",
		"-- replayed by tests/content/trials. `line` is read by Meta/Replay.unpack.",
		"",
		"return {",
	}
	for _, id in Trials.order do
		if saved[id] then
			table.insert(lines, `\t["{id}"] = \{ order = "{saved[id].order}", line = "{saved[id].line}" \},`)
		end
	end
	table.insert(lines, "} :: { [string]: { order: string, line: string } }")
	fs.writeFile(FILE, table.concat(lines, "\n") .. "\n")
	print(`\nSaved to {FILE}`)
end
if #broken > 0 then
	print(`\nLook at: {table.concat(broken, ", ")}`)
	process.exit(1)
end
print("\nEvery trial can be solved.")
