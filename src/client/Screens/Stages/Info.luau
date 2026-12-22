--!strict
-- Looks up any stage by id (story, wave or event) and says which one is next.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Store = require("../../App/Store")

local StageData = require(ReplicatedStorage.Shared.Data.Stages)
local Stages = require(ReplicatedStorage.Shared.Meta.Domains.Stages)

export type StageDef = StageData.StageDef

local Info = {}

-- Nil if there is no such stage, or it is an event stage that isn't open.
function Info.find(stageId: string): StageDef?
	return (Stages.find(Store.profile, Store.ctx(), stageId))
end

-- "1-5 Thunder Pass", "Wave 12"
function Info.title(stage: StageDef): string
	return if stage.kind == "STORY" then `{stage.chapter}-{stage.index} {stage.name}` else stage.name
end

-- Won before, so it can be repeated without thinking.
function Info.cleared(stage: StageDef): boolean
	if stage.kind == "STORY" then
		return Stages.stars(Store.profile, stage.id) > 0
	elseif stage.kind == "EVENT" then
		return Store.profile.counters.event.claimed[stage.id] == true
	end
	return stage.kind == "WAVE"
end

-- The furthest wave the player may start from.
function Info.wave(): string
	local starts = Stages.waveStarts(Store.profile)
	return `wave-{starts[#starts]}`
end

-- What to play after winning this one; nil if nothing follows it.
function Info.after(stage: StageDef): string?
	local index = stage.index or 0
	if stage.kind == "WAVE" then
		return if StageData.get(`wave-{index + 1}`) then `wave-{index + 1}` else nil
	elseif stage.kind == "EVENT" then
		local id = `event-{index + 1}`
		return if Info.find(id) then id else nil
	elseif stage.kind == "STORY" then
		local nextId = StageData.chapters[stage.chapter :: number].stages[index + 1]
		return nextId or (if Stages.wavesOpen(Store.profile) then Info.wave() else nil)
	end
	return nil
end

-- The most useful stage to play now: the story, then the waves.
function Info.default(): string
	return Stages.nextStory(Store.profile) or Info.wave()
end

return Info
