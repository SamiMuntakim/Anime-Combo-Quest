--!strict
-- Where a player gets stuck: the share of the power asked with which each team of
-- tests/lib/Panel wins a stage half the time, on Auto.
--   lune run tools/need_check [story|hard] [battles=10] [chapter]
--
-- 77 means the team manages with 77% of the power. About 0.75 to 0.8 for the middle
-- team is usual. A stage far above its neighbours is a wall, and one that only some
-- teams need 100 for is a wall for whoever pulled that team. About five seconds a chapter.

local process = require("@lune/process")

local Ladder = require("../tests/lib/Ladder")
local Panel = require("../tests/lib/Panel")
local StageData = require("../src/shared/Data/Stages")

local LOW, HIGH, HALVINGS = 0.55, 1.15, 5

local battles = tonumber(process.args[2]) or 10
local only = tonumber(process.args[3])

local function needs(units: { string }, stage: any): number
	local low, high = LOW, HIGH
	for _ = 1, HALVINGS do
		local middle = (low + high) / 2
		if Ladder.play(Ladder.exact(units, stage.power * middle), stage, battles).win >= 0.5 then
			high = middle
		else
			low = middle
		end
	end
	return (low + high) / 2
end

for i, team in Panel do
	print(string.format("%2d %s", i, team.name))
end
print("\nstage  power  middle second-worst worst | each team")
for id, chapter in if process.args[1] == "hard" then StageData.hard else StageData.chapters do
	if only and id ~= only then
		continue
	end
	for _, stageId in chapter.stages do
		local stage = StageData.get(stageId) :: any
		local all, cells = {}, {}
		for i, team in Panel do
			all[i] = needs(team.units, stage)
			cells[i] = string.format("%3d", all[i] * 100 + 0.5)
		end
		table.sort(all)
		print(
			string.format(
				"%s %5d   %.2f   %.2f         %.2f  | %s  %s",
				stageId,
				stage.power,
				all[(#all + 1) // 2],
				all[#all - 1],
				all[#all],
				table.concat(cells, " "),
				stage.name
			)
		)
	end
end
