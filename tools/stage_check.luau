--!strict
-- Plays every story stage on Auto and prints how often the player's team wins.
--   lune run tools/stage_check [battles=300] [level=1] [unit,unit,unit,unit]

local process = require("@lune/process")

local BattleSim = require("../src/shared/BattleSim")
local Snapshot = require("../src/shared/Content/Snapshot")
local Stages = require("../src/shared/Data/Stages")

local battles = tonumber(process.args[1]) or 300
local level = tonumber(process.args[2]) or 1
local team = string.split(process.args[3] or "tidebreaker,orange_fox_ninja,yellow_flash,jade_empress", ",")

print(`{table.concat(team, " > ")}, level {level}`)
for _, chapter in Stages.chapters do
	print(chapter.name)
	for i, stageId in chapter.stages do
		local stage = Stages.get(stageId) :: Stages.StageDef
		local wins, rounds, left = 0, 0, 0
		for seed = 1, battles do
			local state = BattleSim.run(Snapshot.team(team, { level = level }), Snapshot.enemies(stage), seed)
			rounds += state.round
			if state.winner == "A" then
				wins += 1
				for _, id in state.sides.A do
					left += state.units[id].hp / state.units[id].maxHp / #state.sides.A
				end
			end
		end
		print(
			string.format(
				"  %-5s %-16s win %3d%%   rounds %4.1f   HP left %3d%%",
				`{chapter.id}-{i}`,
				stage.name,
				wins / battles * 100,
				rounds / battles,
				left / math.max(wins, 1) * 100
			)
		)
	end
end
