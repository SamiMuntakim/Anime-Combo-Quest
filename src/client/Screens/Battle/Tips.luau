--!strict
-- One useful thing to do after a defeat. Always something the player can do
-- right now by playing, and never the shop.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ftue = require(ReplicatedStorage.Shared.Meta.Domains.Ftue)
local GearData = require(ReplicatedStorage.Shared.Data.Gear)
local GearDomain = require(ReplicatedStorage.Shared.Meta.Domains.Gear)
local Snapshot = require(ReplicatedStorage.Shared.Content.Snapshot)
local StageData = require(ReplicatedStorage.Shared.Data.Stages)
local Stages = require(ReplicatedStorage.Shared.Meta.Domains.Stages)
local TeamChain = require(ReplicatedStorage.Shared.Meta.TeamChain)
local Types = require(ReplicatedStorage.Shared.Meta.Types)
local Units = require(ReplicatedStorage.Shared.Data.Units)
local Upgrades = require(ReplicatedStorage.Shared.Meta.Upgrades)

export type Tip = { text: string, button: string?, screen: string?, params: { [string]: any }? }

local Tips = {}

local function name(unitId: string): string
	return Units.byId[unitId].name
end

-- The last story stage they won: it pays best. The first one if they won none.
local function furthest(p: Types.Profile): string
	local best = StageData.chapters[1].stages[1]
	for _, chapter in StageData.chapters do
		for _, stageId in chapter.stages do
			best = if Stages.stars(p, stageId) > 0 then stageId else best
		end
	end
	return best
end

-- `slots` is the team that lost.
function Tips.afterDefeat(p: Types.Profile, slots: { string }): Tip
	local team: { string } = {}
	for _, unitId in slots do
		if p.roster[unitId] then
			table.insert(team, unitId)
		end
	end
	-- The weakest first: that is where a level helps most.
	table.sort(team, function(a: string, b: string): boolean
		return p.roster[a].level < p.roster[b].level
	end)

	local owned = 0
	for _ in p.roster do
		owned += 1
	end
	if #team < #slots and owned > #team then
		return { text = "Your team has an empty spot. Add one more unit!", button = "TEAM", screen = "Team" }
	end
	if Ftue.unlocked(p, "LEVELING") then
		for _, unitId in team do
			if Upgrades.affordableLevels(p, unitId) > 0 then
				return {
					text = `Level up {name(unitId)}. You have enough Training XP!`,
					button = "LEVEL UP",
					screen = "Units",
					params = { unitId = unitId, tab = "level" },
				}
			end
		end
	end
	if Ftue.unlocked(p, "GEAR") then
		local wearers = GearDomain.wearers(p)
		for _, unitId in team do
			local unit = p.roster[unitId]
			for uid, item in p.gear do
				local slot = GearData.byId[item.defId].slot
				if not wearers[uid] and not (if slot == "WEAPON" then unit.weapon else unit.charm) then
					return {
						text = `{name(unitId)} has an empty gear slot, and you have gear for it.`,
						button = "GEAR",
						screen = "Units",
						params = { unitId = unitId, tab = "gear" },
					}
				end
			end
		end
	end
	if Ftue.unlocked(p, "AWAKEN") then
		for _, unitId in team do
			local cost = Upgrades.awakenCost(p.roster[unitId].awakening)
			if cost and not Upgrades.shortOf(p, cost) then
				return {
					text = `Awaken {name(unitId)}. You have enough shards!`,
					button = "AWAKEN",
					screen = "Units",
					params = { unitId = unitId, tab = "awaken" },
				}
			end
		end
	end
	local play = TeamChain.best(Snapshot.teamFromProfile(p, slots))
	local better = TeamChain.build(p)
	if better and better.hits > (if play and #play.links > 0 then play.hits else 0) then
		return {
			text = `Your units can chain {better.hits} hits in a row. Try BUILD A CHAIN!`,
			button = "TEAM",
			screen = "Team",
		}
	end
	local again = furthest(p)
	local stage = StageData.get(again) :: StageData.StageDef
	local xp = (stage.reward.resources :: { [string]: number }).UNIT_XP
	return {
		text = `Replay {stage.chapter}-{stage.index} {stage.name}. Every win gives {xp} Training XP for level ups.`,
		button = "STAGES",
		screen = "Stages",
		params = { stageId = again },
	}
end

return Tips
