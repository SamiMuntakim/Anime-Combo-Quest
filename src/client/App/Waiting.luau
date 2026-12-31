--!strict
-- What waits for each hero: power that is there for the taking. The red dots on Heroes, on
-- a hero's card and inside its page all ask here, so they appear and go away together.
-- Never "could level up": that is nearly always true, and a dot that is always there says
-- nothing.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Data.Economy)
local Ftue = require(ReplicatedStorage.Shared.Meta.Domains.Ftue)
local GearData = require(ReplicatedStorage.Shared.Data.Gear)
local Teams = require(ReplicatedStorage.Shared.Meta.Domains.Teams)
local Types = require(ReplicatedStorage.Shared.Meta.Types)
local Upgrades = require(ReplicatedStorage.Shared.Meta.Upgrades)

export type Mark = {
	copy: boolean?, -- an extra copy to use, for any hero below +5
	awaken: boolean?, -- only for the active team, or saved-up Shards would mark nearly all
	WEAPON: boolean?, -- an empty place and free gear for it; the active team too
	CHARM: boolean?,
	crest: boolean?, -- none picked yet, and Ore for its first level; the active team too
}

local Waiting = {}

-- The kinds of gear that lie in the bag with nobody wearing them.
local function freeGear(p: Types.Profile): { [string]: boolean }
	local worn: { [string]: boolean } = {}
	for _, unit in p.roster do
		if unit.weapon then
			worn[unit.weapon] = true
		end
		if unit.charm then
			worn[unit.charm] = true
		end
	end
	local out: { [string]: boolean } = {}
	for uid, item in p.gear do
		if not worn[uid] then
			out[GearData.byId[item.defId].slot] = true
		end
	end
	return out
end

-- Only heroes with something waiting are in it. One pass over the save: cheap enough for
-- every redraw.
function Waiting.all(p: Types.Profile): { [string]: Mark }
	local out: { [string]: Mark } = {}
	local function mark(unitId: string): Mark
		local known: Mark = out[unitId] or {}
		out[unitId] = known
		return known
	end
	for _, copy in p.copies do
		local unit = p.roster[copy.unitId]
		if unit and unit.grade < Economy.GRADE_MAX then
			mark(copy.unitId).copy = true
		end
	end
	local awakens = Ftue.unlocked(p, "AWAKEN")
	local crests = Ftue.unlocked(p, "CRESTS") and not Upgrades.shortOf(p, Upgrades.crestCost(0) :: any)
	local free: { [string]: boolean } = if Ftue.unlocked(p, "GEAR") then freeGear(p) else {}
	for _, unitId in Teams.active(p).slots do
		local unit = p.roster[unitId]
		if unit then
			if awakens and Upgrades.canAwaken(p, unitId) then
				mark(unitId).awaken = true
			end
			if crests and not unit.crest then
				mark(unitId).crest = true
			end
			if free.WEAPON and not unit.weapon then
				mark(unitId).WEAPON = true
			end
			if free.CHARM and not unit.charm then
				mark(unitId).CHARM = true
			end
		end
	end
	return out
end

return Waiting
