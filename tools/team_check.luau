--!strict
-- Is the story fair to teams other than the starters? Plays every stage on Auto at
-- exactly the power it asks for, with the teams of tests/lib/Panel.
--   lune run tools/team_check [story|hard] [battles=60] [chapter] [s6-08.hp=1.2 ...]
--
-- Per stage: wins of the worst and the median team, the gap between best and worst,
-- how many teams reach the second and third star (the median of all battles played),
-- rounds, then each team's wins. Per team, at the end: its average in each chapter.
--   !   below the target, `?` near it. The targets are in docs/01-gameplay/modes-and-social.md
--   *   after the second star: fewer than one battle in five ends with everyone standing
--
-- To try numbers without touching the files: `s6-08.hp=1.2 s6-08.atk=0.9` multiplies
-- what the stage has.
-- The chapters are independent, so ten of these can run at once.

local process = require("@lune/process")

local Ladder = require("../tests/lib/Ladder")
local Panel = require("../tests/lib/Panel")
local StageData = require("../src/shared/Data/Stages")

local TARGET = {
	story = { median = 0.85, worst = 0.55 },
	hard = { median = 0.75, worst = 0.45 },
}

local FLAWLESS = 0.2

local hard = process.args[1] == "hard"
local battles = tonumber(process.args[2]) or 60
local only = tonumber(process.args[3])
local target = if hard then TARGET.hard else TARGET.story

local tries: { [string]: { [string]: number } } = {}
for _, arg in process.args do
	local id, stat, value = string.match(arg, "^(%w+%-%d+)%.(%a+)=([%d%.]+)$")
	if id then
		tries[id :: string] = tries[id :: string] or {}
		tries[id :: string][stat :: string] = tonumber(value) :: number
	end
end

local function changed(stage: any): any
	local by = tries[stage.id]
	if not by then
		return stage
	end
	local out = table.clone(stage)
	out.enemies = {}
	for i, enemy in stage.enemies do
		out.enemies[i] = table.clone(enemy)
		out.enemies[i].hp *= by.hp or 1
		out.enemies[i].atk *= by.atk or 1
	end
	return out
end

local function median(values: { number }): number
	local sorted = table.clone(values)
	table.sort(sorted)
	local n = #sorted
	return (sorted[(n + 1) // 2] + sorted[n // 2 + 1]) / 2
end

for i, team in Panel do
	print(string.format("%2d %-10s %s  (%s)", i, team.name, table.concat(team.units, " > "), team.about))
end
local head = {}
for i in Panel do
	head[i] = string.format("%4d", i)
end
print(`\n  stage  power  worst median gap | flawless goal rounds | {table.concat(head)}`)

local byChapter: { { number } } = {}
for id, chapter in if hard then StageData.hard else StageData.chapters do
	if only and id ~= only then
		continue
	end
	local sums = table.create(#Panel, 0)
	for _, stageId in chapter.stages do
		local stage = StageData.get(stageId) :: any
		if next(tries) and not tries[stageId] then
			continue
		end
		local wins, flawless, goals, cells, rounds = {}, {}, {}, {}, 0
		for i, team in Panel do
			local out = Ladder.play(Ladder.exact(team.units, stage.power), changed(stage), battles)
			wins[i], flawless[i], goals[i] = out.win, out.flawless, out.goal
			cells[i] = string.format("%4d", out.win * 100 + 0.5)
			rounds += out.rounds / #Panel
			sums[i] += out.win / #chapter.stages
		end
		local middle, worst = median(wins), math.min(table.unpack(wins))
		local mark = if middle < target.median or worst < target.worst
			then "!"
			elseif middle < target.median + 0.05 or worst < target.worst + 0.05 then "?"
			else " "
		print(
			string.format(
				"%s %s %5d   %3d%%   %3d%% %3d | %3d%%%s   %3d%%  %4.1f | %s  %s",
				mark,
				stageId,
				stage.power,
				worst * 100 + 0.5,
				middle * 100 + 0.5,
				(math.max(table.unpack(wins)) - worst) * 100 + 0.5,
				median(flawless) * 100 + 0.5,
				if median(flawless) < FLAWLESS then "*" else " ",
				median(goals) * 100 + 0.5,
				rounds,
				table.concat(cells),
				stage.name
			)
		)
	end
	byChapter[id] = sums
end

if not next(tries) then
	print("\nAverage wins per chapter; ! marks a weak one")
	for i, team in Panel do
		local cells = {}
		for _, sums in byChapter do
			table.insert(
				cells,
				string.format("%3d%s", sums[i] * 100 + 0.5, if sums[i] < target.median - 0.1 then "!" else " ")
			)
		end
		print(string.format("  %-10s %s", team.name, table.concat(cells, " ")))
	end
end
