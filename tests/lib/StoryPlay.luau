--!strict
-- Plays an episode of a Hero Story on Auto and says how it went. For
-- tools/story_check and tests/content/herostories.

local BattleSim = require("../../src/shared/BattleSim")
local HeroStories = require("../../src/shared/Data/HeroStories")
local StoryFight = require("../../src/shared/Content/StoryFight")

export type Report = {
	win: number, -- share of the battles
	rounds: number, -- of a win
	hero: number, -- the hero's part of the team's moves and chases that did something, 0.25 is fair
	chases: number, -- the hero's, a battle
	ults: number, -- the hero's, a battle
	phases: number, -- share of the battles in which each phase of an enemy began
}

local StoryPlay = {}

-- What Auto may win, and how long it may take.
StoryPlay.WIN = { 0.6, 0.95 }
StoryPlay.ROUNDS = { 4, 8 }

-- `atk` and `hp` multiply the enemies' on top of the episode's own.
function StoryPlay.auto(episode: HeroStories.Episode, battles: number, atk: number?, hp: number?): Report
	local ticket = StoryFight.ticket(episode, 1)
	local phaseCount = 0
	for _, unit in ticket.teamB do
		unit.stats.atk = math.floor(unit.stats.atk * (atk or 1))
		unit.stats.hp = math.floor(unit.stats.hp * (hp or 1))
		phaseCount += if unit.passive then #(unit.passive.phases or {}) else 0
	end
	local hero = `A{table.find(episode.team, episode.hero)}`
	local wins, rounds, chases, ults, phases, heroDamage, damage = 0, 0, 0, 0, 0, 0, 0
	for seed = 1, battles do
		local state, log = BattleSim.run(ticket.teamA, ticket.teamB, seed * 7919, ticket.options)
		if state.winner == "A" then
			wins += 1
			rounds += state.round
		end
		for _, e: any in log do
			if e.type == "CHASE_TRIGGERED" and e.chaser == hero then
				chases += 1
			elseif e.type == "ACTION_CAST" and e.caster == hero and e.slot == "ULT" then
				ults += 1
			elseif e.type == "PHASE_STARTED" then
				phases += 1
			elseif e.type == "HIT_LANDED" and string.sub(e.target, 1, 1) == "B" then
				damage += e.damage
				heroDamage += if e.attacker == hero then e.damage else 0
			end
		end
	end
	return {
		win = wins / battles,
		rounds = rounds / math.max(1, wins),
		hero = heroDamage / math.max(1, damage),
		chases = chases / battles,
		ults = ults / battles,
		phases = phases / battles / math.max(1, phaseCount),
	}
end

-- What keeps the episode from being fair, or nil.
function StoryPlay.problem(report: Report): string?
	local win, rounds = StoryPlay.WIN, StoryPlay.ROUNDS
	if report.win < win[1] then
		return `Auto wins only {math.round(report.win * 100)}%: lower "atk", or "hp"`
	elseif report.win > win[2] then
		return `Auto wins {math.round(report.win * 100)}%: raise "atk", or "hp"`
	elseif report.rounds < rounds[1] then
		return string.format('over in %.1f rounds: raise "hp"', report.rounds)
	elseif report.rounds > rounds[2] then
		return string.format('takes %.1f rounds: lower "hp"', report.rounds)
	end
	return nil
end

return table.freeze(StoryPlay)
