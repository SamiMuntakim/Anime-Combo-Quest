--!strict
-- What the quest page has waiting after a battle: the results say so and collect it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Results = require("./Results")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Ftue = require(ReplicatedStorage.Shared.Meta.Domains.Ftue)
local Quests = require(ReplicatedStorage.Shared.Meta.Domains.Quests)
local Types = require(ReplicatedStorage.Shared.Meta.Types)

export type News = {
	short: string, -- "2 QUESTS DONE"
	text: string, -- which one, or how the day's quests stand
	daily: string, -- "Daily quests: 2 of 3"
}

local QuestNews = {}

-- Nil if there is nothing to collect, or quests aren't open yet.
function QuestNews.find(p: Types.Profile, ctx: Types.Ctx): News?
	if not Ftue.unlocked(p, "QUESTS") then
		return nil
	end
	local view = Quests.view(p, ctx)
	local ready: { string } = {}
	for _, list in
		{ view.daily.tasks, { view.daily.track }, view.weekly.tasks, { view.weekly.track }, view.achievements }
	do
		for _, task in list do
			if task.ready then
				table.insert(ready, task.text)
			end
		end
	end
	if #ready == 0 then
		return nil
	end
	local track = view.daily.track
	local daily = `Daily quests: {math.min(track.progress, track.target)} of {track.target}`
	return {
		short = `{string.upper(Text.plural(#ready, "quest"))} DONE`,
		text = if #ready == 1 then ready[1] else `Your rewards are waiting. {daily}`,
		daily = daily,
	}
end

-- During a run only how many there are: it goes on by itself, so there is nothing to tap.
function QuestNews.show(page: Results.Results, running: boolean)
	local quests = QuestNews.find(Store.profile, Store.ctx())
	if quests and running then
		page.note(quests.short)
	elseif quests and page.free() then
		local offered: Results.Offered
		offered = page.offer({
			icon = "QUESTS",
			title = `{quests.short}!`,
			text = quests.text,
			button = "COLLECT",
		}, function(button)
			if Act.claim(button, "Quests.claimAll").ok then
				offered.done("COLLECTED!", quests.daily)
			end
		end)
	end
end

return QuestNews
