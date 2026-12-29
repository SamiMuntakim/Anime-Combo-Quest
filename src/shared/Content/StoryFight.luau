--!strict
-- An episode of a Hero Story (Data/HeroStories) as a battle: a lent team against
-- fixed enemies, everyone at the episode's level. The server makes the ticket with
-- it, the page shows the same units, and tools/story_check measures them.

local HeroStories = require("../Data/HeroStories")
local Moves = require("../Data/Moves")
local Phases = require("../BattleSim/Phases")
local Snapshot = require("./Snapshot")
local Types = require("../BattleSim/Types")

type Episode = HeroStories.Episode

local StoryFight = {}

-- In these stories everybody is as fast: they were made for turns by slot.
local function even(unit: Types.UnitSnapshot)
	unit.stats.spd = nil
end

function StoryFight.team(episode: Episode): Types.TeamSnapshot
	local team = Snapshot.team(episode.team, { level = episode.level })
	for _, unit in team do
		even(unit)
		local hurt = episode.hurt[unit.defId]
		if hurt then
			unit.startHp = math.floor(unit.stats.hp * hurt)
		end
	end
	return team
end

function StoryFight.enemies(episode: Episode): Types.TeamSnapshot
	local team = {}
	for i, enemy in episode.enemies do
		local unit = Snapshot.unit(enemy.unitId, { level = enemy.level })
		unit.stats.hp = math.floor(unit.stats.hp * enemy.hp)
		unit.stats.atk = math.floor(unit.stats.atk * enemy.atk)
		even(unit)
		if enemy.passive then
			unit.passive = Phases.resolve(enemy.passive, Moves)
		end
		team[i] = unit
	end
	return team
end

-- The parts of a Protocol.BattleTicket that make the battle.
function StoryFight.ticket(episode: Episode, seed: number): any
	return {
		teamA = StoryFight.team(episode),
		teamB = StoryFight.enemies(episode),
		seed = seed,
		options = { opener = "A", manual = { A = true }, field = episode.field },
	}
end

return table.freeze(StoryFight)
