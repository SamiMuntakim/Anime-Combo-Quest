--!strict
-- Counts won battles for the errands a player has taken. Domains/Stages calls it with
-- what the server's own replay says; everything else about errands is in Domains/Town.

local Townsfolk = require("../Data/Townsfolk")
local Types = require("./Types")
local Units = require("../Data/Units")

export type Battle = {
	stageId: string,
	alliesLost: number,
	rounds: number,
	maxCombo: number,
	team: { string }, -- unit ids
	links: { string }, -- Errands.link, each once
}

local Errands = {}

-- "Unit b chased a hit of unit a", as the replay writes it down.
function Errands.link(a: string, b: string): string
	return `{a}>{b}`
end

local function hasElement(team: { string }, element: string): boolean
	for _, unitId in team do
		local unit = Units.byId[unitId]
		if unit and unit.element == element then
			return true
		end
	end
	return false
end

function Errands.counts(win: Townsfolk.Win, battle: Battle): boolean
	if win.stage and win.stage ~= battle.stageId then
		return false
	elseif win.unit and not table.find(battle.team, win.unit) then
		return false
	elseif win.element and not hasElement(battle.team, win.element) then
		return false
	elseif win.link and not table.find(battle.links, Errands.link(win.link[1], win.link[2])) then
		return false
	elseif win.flawless and battle.alliesLost > 0 then
		return false
	elseif win.rounds and battle.rounds > win.rounds then
		return false
	end
	return not win.combo or battle.maxCombo >= win.combo
end

-- After a won battle.
function Errands.won(p: Types.Profile, battle: Battle)
	for id, taken in p.hub.errands do
		local errand = Townsfolk.errands[id]
		if errand and errand.goal.win and Errands.counts(errand.goal.win, battle) then
			taken.done += 1
		end
	end
end

return table.freeze(Errands)
