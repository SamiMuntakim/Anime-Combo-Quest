--!strict
-- Plays stages on Auto at every strength around the recommended one and prints
-- what a team needs. "Step" is tests/lib/Ladder: a team's level, plus the gear
-- and awakenings an ordinary player has by then.
--   lune run tools/stage_check [story|hard|waves|events] [battles=60] [unit,unit,unit,unit]
--
--   asks   the recommended power, the step it means, and how often that wins
--   75%    the first step that wins three times in four, and its power: a good
--          recommendation is close to it
--   star   how often a win at the recommended power has the second and third star

local process = require("@lune/process")

local EventData = require("../src/shared/Data/Events")
local Events = require("../src/shared/Meta/Domains/Events")
local Ladder = require("../tests/lib/Ladder")
local Profile = require("../src/shared/Meta/Profile")
local StageData = require("../src/shared/Data/Stages")

local what = process.args[1] or "story"
local battles = tonumber(process.args[2]) or 60
local team = if process.args[3] then string.split(process.args[3], ",") else Profile.STARTERS

local function row(label: string, stage: any)
	local step = Ladder.stepFor(team, stage.power)
	local at = Ladder.play(Ladder.team(team, step), stage, battles)
	local needs = Ladder.TOP + 1
	for try = 1, Ladder.TOP do
		if Ladder.play(Ladder.team(team, try), stage, battles).win >= 0.75 then
			needs = try
			break
		end
	end
	local stars = if stage.star then string.format("  stars %3d%% %3d%%", at.flawless * 100, at.goal * 100) else ""
	print(
		string.format(
			"  %-9s %-20s asks %4d (step %2d) wins %3d%% in %4.1f rounds, %3d%% HP%s   75%% at step %2d, %4d",
			label,
			stage.name,
			stage.power,
			step,
			at.win * 100,
			at.rounds,
			at.hp * 100,
			stars,
			needs,
			Ladder.power(team, math.min(needs, Ladder.TOP))
		)
	)
end

print(table.concat(team, " > "))
if what == "waves" then
	for wave = 1, 200 do
		row(tostring(wave), StageData.wave(wave))
	end
elseif what == "events" then
	for _, def in EventData.list do
		print(def.name)
		for n = 1, #def.stages do
			local stage: any = Events.stage(def, n)
			row(
				tostring(n),
				{ name = stage.name, kind = "EVENT", enemies = stage.enemies, power = stage.recommendedPower }
			)
		end
	end
else
	for _, chapter in if what == "hard" then StageData.hard else StageData.chapters do
		print(chapter.name)
		for _, stageId in chapter.stages do
			row(stageId, StageData.get(stageId))
		end
	end
end
