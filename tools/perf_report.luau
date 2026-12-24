--!strict
-- What the game costs, against its budgets (tools/perf/Budgets):
--
--   lune run tools/perf_report [section ...]
--
-- download  what every client gets sent
-- start     from joining to the first battle of a new player
-- battle    a whole boss fight at 3x with long chains, frame by frame
-- plaza     the town with 20 players
-- screens   every menu: instances, images, redraws
-- worlds    ten battles in a row, one in each world, then the town
-- server    loading the rules, replaying battles, the plaza of a full server
--
-- Without a name it runs all of them, which takes under a minute. Ends with 1 if a budget
-- is broken. Figures marked "here" are milliseconds in Lune on this computer: they say
-- whether a change made things faster, never how fast a phone is. What to measure on a
-- phone is in docs/06-production-and-launch/studio-checklist.md.

local process = require("@lune/process")

local Budgets = require("./perf/Budgets")
local Scenes = require("./perf/Scenes")

local ORDER = { "download", "start", "battle", "plaza", "screens", "worlds", "server" }

local lines: { string } = {}
local function tell(line: string)
	table.insert(lines, "    " .. line)
end

local RUN: { [string]: () -> Scenes.Values } = {
	download = Scenes.download,
	start = Scenes.start,
	battle = function()
		return Scenes.battle(200)
	end,
	plaza = function()
		return Scenes.plaza(10)
	end,
	screens = function()
		return Scenes.screens(tell)
	end,
	worlds = function()
		return Scenes.worlds(10, tell)
	end,
	server = function()
		return Scenes.server(tell)
	end,
}

local broken = 0
for _, section in if #process.args > 0 then table.clone(process.args) :: { string } else ORDER do
	local run = RUN[section]
	if not run then
		print(`no section "{section}"; there are: {table.concat(ORDER, ", ")}`)
		process.exit(1)
	end
	table.clear(lines)
	local values = run()
	print(`\n{string.upper(section)}`)
	for _, budget in Budgets do
		local value = values[budget.id]
		if budget.section == section and value then
			local over = budget.limit ~= nil and value > budget.limit
			broken += if over then 1 else 0
			print(
				string.format(
					"  %-62s %9.4g %-5s %-14s%s%s",
					budget.text,
					value,
					budget.unit,
					if budget.limit then string.format("of %.4g", budget.limit) else "",
					if budget.kind == "here" then "here " else "",
					if over then "OVER" else ""
				)
			)
		end
	end
	for _, line in lines do
		print(line)
	end
end
print(if broken > 0 then `\n{broken} over budget` else "\nAll within budget.")
process.exit(if broken > 0 then 1 else 0)
