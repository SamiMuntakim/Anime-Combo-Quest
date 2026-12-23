--!strict
-- Plays every episode of the Hero Stories on Auto and says whether it is fair.
--
--   lune run tools/story_check                    all of them, 200 battles each
--   lune run tools/story_check gale_ronin [500]   one hero, more battles
--   lune run tools/story_check tune [gale_ronin]  suggests `hp` and `atk` for the data files
--
-- Run it after changing an episode, a unit, an enemy or a battle rule. Auto should
-- win 60 to 95% in 4 to 8 rounds, and episode 3 should be the hardest.
--
-- hero    how much of the team's damage is the hero's (a healer's is low)
-- chases  the hero's own, a battle;  ults: the same
-- phases  how often a phase of an enemy really begins

local process = require("@lune/process")

local HeroStories = require("../src/shared/Data/HeroStories")
local StoryPlay = require("../tests/lib/StoryPlay")

-- What `tune` aims for.
local TARGETS = { 0.88, 0.8, 0.7 }
local ROUNDS = 6.3

local args = table.clone(process.args)
local tuning = args[1] == "tune"
if tuning then
	table.remove(args, 1)
end
local battles = tonumber(args[#args])
if battles then
	table.remove(args)
end
local wanted = args[1] or ""

local function round(value: number): number
	return math.round(value * 100) / 100
end

-- Tries a grid of both numbers. Takes the pair where Auto wins about as often as it
-- should, also with a little more or less ATK (so that small balance changes don't
-- break the fight), and where the hero lives long enough to use the Ult.
local function tune(episode: HeroStories.Episode): (number, number)
	local tries = battles or 40
	local best, bestHp, bestAtk = math.huge, 1, 1
	for i = -4, 6 do
		local hp = 1.15 ^ i
		local row: { StoryPlay.Report } = {}
		for n = 1, 22 do
			row[n] = StoryPlay.auto(episode, tries, 0.3 * 1.08 ^ n, hp)
		end
		for n = 2, #row - 1 do
			local at, off = row[n], 0
			for step = -1, 1 do
				off += math.abs(row[n + step].win - TARGETS[episode.index]) * (if step == 0 then 2 else 1)
			end
			off += math.max(0, math.abs(at.rounds - ROUNDS) - 0.7) + 2 * math.max(0, 1 - at.ults)
			if off < best then
				best, bestHp, bestAtk = off, hp, 0.3 * 1.08 ^ n
			end
		end
	end
	return bestHp, bestAtk
end

local wrong = 0
for _, heroId in HeroStories.order do
	if wanted ~= "" and heroId ~= wanted then
		continue
	end
	local story = HeroStories.byId[heroId]
	print(`\n{heroId}: {story.name}`)
	local last = 1
	for _, episode in story.episodes do
		if tuning then
			local hp, atk = tune(episode)
			print(`  {episode.index} {episode.name}: hp x{round(hp)}, atk x{round(atk)} of what they are now`)
			continue
		end
		local report = StoryPlay.auto(episode, battles or 200)
		local problem = StoryPlay.problem(report)
		if not problem and episode.index == #story.episodes and report.win > last then
			problem = "easier than an episode before it"
		end
		last = math.min(last, report.win)
		wrong += if problem then 1 else 0
		print(
			string.format(
				"  %d %-28s wins %3d%%  %.1f rounds  hero %2d%%  chases %.1f  ults %.1f  phases %3d%%%s",
				episode.index,
				episode.name,
				report.win * 100,
				report.rounds,
				report.hero * 100,
				report.chases,
				report.ults,
				report.phases * 100,
				if problem then "   <- " .. problem else ""
			)
		)
	end
end
if wrong > 0 then
	print(`\n{wrong} to look at. Change "hp" and "atk" in src/shared/Data/HeroStories/<hero>.luau`)
	process.exit(1)
end
