--!strict
-- How a pet can be earned: every reward in the game that holds it, minus what
-- this player already collected, and the Den, where all of them turn up.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Screens = require("../../Screens")
local Store = require("../../App/Store")

local LiveOps = require(ReplicatedStorage.Shared.Meta.LiveOps)
local Pets = require(ReplicatedStorage.Shared.Meta.Domains.Pets)
local QuestData = require(ReplicatedStorage.Shared.Data.Quests)
local Raids = require(ReplicatedStorage.Shared.Data.Raids)
local StageData = require(ReplicatedStorage.Shared.Data.Stages)
local Stages = require(ReplicatedStorage.Shared.Meta.Domains.Stages)

export type Way = {
	icon: string,
	text: string,
	screen: string?, -- where to go for it; nil is the Den, right here
	params: { [string]: any }?,
}

local LAST_WAVE = 200 -- how far to look for pets in the waves

local Ways = {}

local function holds(reward: any, petId: string): boolean
	return reward ~= nil and reward.pets ~= nil and table.find(reward.pets, petId) ~= nil
end

local function stageWays(petId: string, out: { Way })
	local p = Store.profile
	for _, chapters in { StageData.chapters, if Store.flag("HARD_MODE") then StageData.hard else {} } do
		for _, chapter in chapters do
			for i, stageId in chapter.stages do
				local stage = StageData.get(stageId) :: StageData.StageDef
				if holds(stage.firstClear, petId) and (p.story.stars[stageId] or 0) == 0 then
					table.insert(out, {
						icon = "STORY",
						text = `Beat Stage {chapter.id}-{i}{if chapter.hard then " in Hard Mode" else ""}`,
						screen = "Stages",
						params = { stageId = stageId },
					})
				end
			end
		end
	end
	local starts = Stages.waveStarts(p)
	for n = 1, LAST_WAVE do
		if holds(StageData.wave(n).firstClear, petId) and not p.waves.claimed[tostring(n)] then
			local from = 1
			for _, start in starts do
				from = if start <= n then math.max(from, start) else from
			end
			table.insert(out, {
				icon = "WAVES",
				text = `Beat Wave {n} in Infinite Waves`,
				screen = "Stages",
				params = { stageId = `wave-{from}` },
			})
		end
	end
end

function Ways.of(petId: string): { Way }
	local p, out = Store.profile, {}
	stageWays(petId, out)
	for _, def in QuestData.achievements do
		for _, tier in def.tiers do
			if holds(tier.reward, petId) and not p.counters.life.claimed[`{def.id}_{tier.target}`] then
				table.insert(out, {
					icon = "QUESTS",
					text = string.format(def.text, tier.target),
					screen = "Quests",
					params = { tab = "achievements" },
				})
			end
		end
	end
	for _, boss in if Store.flag("RAIDS") then Raids.ROTATION else {} do
		if boss.pet == petId then
			table.insert(out, {
				icon = "RAID",
				text = `Extreme Raid: first win of the week against {boss.name}`,
				screen = "Raid",
			})
		end
	end
	local ctx = Store.ctx()
	local event = LiveOps.event(ctx.now, ctx.flags)
	for _, item in if event then event.shop else {} do
		if holds(item.reward, petId) then
			table.insert(out, {
				icon = "EVENT_TOKENS",
				text = `{(event :: any).name}: {item.cost} Event Tokens`,
				screen = "Event",
				params = { tab = "shop", item = item.id },
			})
		end
	end
	local here = false
	for _, offer in Pets.den(p, ctx).offers do
		here = here or offer.petId == petId
	end
	table.insert(out, {
		icon = "PETS",
		text = if here
			then `In the Pet Den this week: {Pets.trackCost(petId)} tracks`
			else `Visits the Pet Den: {Pets.trackCost(petId)} tracks`,
	})
	return out
end

function Ways.canGo(way: Way): boolean
	return way.screen == nil or Screens.canOpen(way.screen)
end

return Ways
