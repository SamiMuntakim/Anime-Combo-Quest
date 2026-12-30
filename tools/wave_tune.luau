--!strict
-- Evens out the deep waves: plays each of the hundred line-ups of Data/WaveCrews
-- on Auto with a team of the wave's own power, looks for the strength at which
-- that team wins four times in five, and writes Data/WaveTrim. Run it after a
-- crew, a deep modifier or a deep battlefield changed. Takes a few minutes; several
-- can share the work, each writing its lines, joined by `join`.
--   lune run tools/wave_tune                          all of it
--   lune run tools/wave_tune part <n> <of> <file>     every <of>th wave
--   lune run tools/wave_tune join <file> <file> ...   makes Data/WaveTrim
--   lune run tools/wave_tune check [battles=40]       how often each is won now

local fs = require("@lune/fs")
local process = require("@lune/process")

local Ladder = require("../tests/lib/Ladder")
local Profile = require("../src/shared/Meta/Profile")
local StageData = require("../src/shared/Data/Stages")
local WaveCrews = require("../src/shared/Data/WaveCrews")

local OUT = "src/shared/Data/WaveTrim.luau"
local AROUND = 100 -- waves until the line-ups repeat
local WIN = 0.8
local BATTLES = 100
local TRIES = 7
local LOW, HIGH = 0.4, 2.2

local units = Profile.STARTERS

-- The wave as it would be with another trim.
local function trimmed(stage: any, by: number): any
	local out = table.clone(stage)
	out.enemies = {}
	for i, enemy in stage.enemies do
		out.enemies[i] = table.clone(enemy)
		out.enemies[i].hp *= by
		out.enemies[i].atk *= by
	end
	return out
end

local function tune(n: number): string
	local stage = StageData.wave(n)
	local lineup = WaveCrews.of(n)
	local team = Ladder.exact(units, stage.power)
	local low, high = LOW, HIGH
	for _ = 1, TRIES do
		local middle = (low + high) / 2
		if Ladder.play(team, trimmed(stage, middle / lineup.trim), BATTLES).win >= WIN then
			low = middle
		else
			high = middle
		end
	end
	-- Rounded down: a little stronger can turn a sure win into a sure loss.
	return string.format('\t["%s"] = %.2f,', WaveCrews.key(n, lineup.entries), math.floor(low * 100) / 100)
end

local function write(lines: { string })
	-- By place in the hundred.
	local function place(line: string): number
		return tonumber(string.match(line, "%d+")) or 0
	end
	table.sort(lines, function(a, b)
		return place(a) < place(b)
	end)
	fs.writeFile(
		OUT,
		"--!strict\n"
			.. "-- Written by `lune run tools/wave_tune`; don't edit. How strong each line-up of the\n"
			.. "-- deep waves is made (HP and ATK), so a team of the wave's own power wins about as\n"
			.. "-- often whoever comes. By place in the hundred and who is there: a line-up that\n"
			.. "-- isn't here has 1.\n\n"
			.. "return table.freeze({\n"
			.. table.concat(lines, "\n")
			.. "\n} :: { [string]: number })\n"
	)
end

local mode = process.args[1]
if mode == "check" then
	local battles, total = tonumber(process.args[2]) or 40, 0
	for n = WaveCrews.FIRST, WaveCrews.FIRST + AROUND - 1 do
		local stage = StageData.wave(n)
		local got = Ladder.play(Ladder.exact(units, stage.power), stage, battles)
		total += got.win
		print(
			string.format(
				"  %3d %-10s %3d%% in %4.1f rounds",
				n,
				(stage.modifier :: any).name,
				got.win * 100,
				got.rounds
			)
		)
	end
	print(string.format("average %d%%", total / AROUND * 100))
elseif mode == "join" then
	local lines: { string } = {}
	for i = 2, #process.args do
		for _, line in string.split(fs.readFile(process.args[i]), "\n") do
			if line ~= "" then
				table.insert(lines, line)
			end
		end
	end
	assert(#lines == AROUND, `{#lines} line-ups instead of {AROUND}`)
	write(lines)
else
	local part, of = 1, 1
	if mode == "part" then
		part, of = tonumber(process.args[2]) :: number, tonumber(process.args[3]) :: number
	end
	local lines = {}
	for n = WaveCrews.FIRST + part - 1, WaveCrews.FIRST + AROUND - 1, of do
		table.insert(lines, tune(n))
	end
	if mode == "part" then
		fs.writeFile(process.args[4], table.concat(lines, "\n") .. "\n")
	else
		write(lines)
	end
end
