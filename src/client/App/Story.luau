--!strict
-- Plays the story scene that is due, once, and lets the server remember it.
-- What is due is worked out in Meta/Domains/Story, how it looks in UI/Dialogue.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../UI")
local Lead = require("./Lead")
local Net = require("./Net")
local Store = require("./Store")

local Scenes = require(ReplicatedStorage.Shared.Data.Scenes)
local StoryRules = require(ReplicatedStorage.Shared.Meta.Domains.Story)
local Teams = require(ReplicatedStorage.Shared.Meta.Domains.Teams)

local Story = {}

local REPORT_AFTER = 1 -- seconds; the battle's own request goes first
local REPORT_TRIES = 4

-- The furthest scene played on this visit: the save hears of it a moment later,
-- or never if the connection is bad.
local told = 0
local heard: { [string]: boolean } = {} -- by `Story.once`

-- The first fighter of the team, in the skin they wear.
local function lead(): { unitId: string, skin: string? }
	local profile = Store.profile
	for _, unitId in Teams.active(profile).slots do
		local unit = profile.roster[unitId]
		if unit then
			return { unitId = unitId, skin = unit.skin }
		end
	end
	local unitId, skin = Lead.get()
	return { unitId = unitId, skin = skin }
end

local function report(id: string, skipped: boolean)
	for _ = 1, REPORT_TRIES do
		task.wait(REPORT_AFTER)
		local result = Net.request("Story.saw", { scene = id, skipped = skipped })
		if result.ok or not (result.err == "BUSY" or result.err == "RATE_LIMITED") then
			return
		end
	end
end

function Story.isNew(scene: StoryRules.Told?): boolean
	return scene ~= nil and scene.mark > told
end

-- Yields until the scene is over. Does nothing for nil or one just seen.
function Story.tell(scene: StoryRules.Told?)
	if not scene or scene.mark <= told then
		return
	end
	told = scene.mark
	local finished = Kit.dialogue(scene.lines, lead(), scene.music)
	task.spawn(report, scene.id, not finished)
end

-- A scene that doesn't belong to the chapters (Hero Stories): once a visit, unless
-- scenes are switched off. The save says elsewhere how far that story is. Yields.
function Story.once(id: string, lines: Scenes.Scene, music: Scenes.Music?)
	if heard[id] or not Store.profile.settings.storyScenes then
		return
	end
	heard[id] = true
	Kit.dialogue(lines, lead(), music)
end

-- The same again for the story log; nobody counts this. Yields.
function Story.replay(lines: Scenes.Scene, music: Scenes.Music?)
	Kit.dialogue(lines, lead(), music)
end

return Story
