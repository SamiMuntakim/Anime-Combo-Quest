--!strict
-- Story scenes: which one is due, and which ones the player has seen. The story
-- only goes forward, so one number is enough: how far along it the last scene
-- was. Clients play the scenes and tell us; nothing is paid for them.

local Scenes = require("../../Data/Scenes")
local StageData = require("../../Data/Stages")
local Stages = require("./Stages")
local Types = require("../Types")

type Profile = Types.Profile
type StageDef = StageData.StageDef

-- `id`: "1:intro", "s1-05:before" or "s1-05:after". `mark`: its place in the story.
export type Told = { id: string, mark: number, lines: Scenes.Scene, music: Scenes.Music? }

local Story = {}

local function intro(chapter: StageData.Chapter): Told?
	local lines = chapter.intro
	return if lines and not chapter.hard
		then { id = `{chapter.id}:intro`, mark = chapter.id * 100, lines = lines }
		else nil
end

local function ofStage(stage: StageDef, part: "before" | "after"): Told?
	local scenes = stage.scenes
	local lines = if not scenes then nil elseif part == "before" then scenes.before else scenes.after
	if not lines or stage.kind ~= "STORY" then
		return nil
	end
	return {
		id = `{stage.id}:{part}`,
		mark = (stage.chapter :: number) * 100 + (stage.index :: number) * 2 - (if part == "before" then 1 else 0),
		lines = lines,
		music = if scenes and part == "before" then scenes.music else nil,
	}
end

local function find(id: string): (Told?, StageDef?)
	local chapterId, stageId, part = string.match(id, "^(%d+):intro$"), string.match(id, "^(.+):(%a+)$")
	if chapterId then
		local chapter = StageData.chapters[tonumber(chapterId) :: number]
		if chapter then
			return intro(chapter), StageData.get(chapter.stages[1])
		end
	elseif stageId and (part == "before" or part == "after") then
		local stage = StageData.get(stageId)
		if stage then
			return ofStage(stage, part :: any), stage
		end
	end
	return nil, nil
end

-- Nil for one that was seen, or while the player has scenes switched off.
local function unseen(p: Profile, told: Told?): Told?
	return if told and p.settings.storyScenes and told.mark > p.story.scene then told else nil
end

-- When a chapter's map opens: not while it is locked, nor after its first win.
function Story.opening(p: Profile, chapter: StageData.Chapter): Told?
	local first = StageData.get(chapter.stages[1]) :: StageDef
	if Stages.stars(p, first.id) > 0 or not Stages.unlocked(p, first) then
		return nil
	end
	return unseen(p, intro(chapter))
end

-- When a battle starts. Someone who comes straight from the last chapter hasn't
-- seen this one's map, so they get its intro here.
function Story.before(p: Profile, stage: StageDef): Told?
	if stage.kind ~= "STORY" or stage.hard or Stages.stars(p, stage.id) > 0 then
		return nil
	end
	local told = unseen(p, ofStage(stage, "before"))
	local opening = if stage.index == 1 then Story.opening(p, StageData.chapterOf(stage)) else nil
	if told and opening then
		local lines = table.clone(opening.lines)
		table.move(told.lines, 1, #told.lines, #lines + 1, lines)
		return { id = told.id, mark = told.mark, lines = lines, music = told.music }
	end
	return told or opening
end

-- When a battle was won. Ask before the win is in the profile.
function Story.after(p: Profile, stage: StageDef): Told?
	if Stages.stars(p, stage.id) > 0 then
		return nil
	end
	return unseen(p, ofStage(stage, "after"))
end

-- One line of the story log. `lines` is nil until it may be watched again.
export type Entry = { id: string, title: string, lines: Scenes.Scene?, music: Scenes.Music?, opensAfter: string }

-- A chapter's scenes in order. A stage's scenes are one entry, open once it is won.
function Story.log(p: Profile, chapter: StageData.Chapter): { Entry }
	local out: { Entry } = {}
	local start = intro(chapter)
	if start then
		local first = StageData.get(chapter.stages[1]) :: StageDef
		local open = p.story.scene >= start.mark or Stages.stars(p, first.id) > 0
		table.insert(out, {
			id = start.id,
			title = "How it began",
			lines = if open then start.lines else nil,
			opensAfter = Stages.opensAfter(first) or first.id,
		})
	end
	for _, stageId in chapter.stages do
		local stage = StageData.get(stageId) :: StageDef
		local lines: Scenes.Scene = {}
		for _, part in { "before", "after" } :: { any } do
			local told = ofStage(stage, part)
			if told then
				table.move(told.lines, 1, #told.lines, #lines + 1, lines)
			end
		end
		if #lines > 0 then
			table.insert(out, {
				id = stage.id,
				title = `{stage.chapter}-{stage.index} {stage.name}`,
				lines = if Stages.stars(p, stage.id) > 0 then lines else nil,
				music = if stage.scenes then stage.scenes.music else nil,
				opensAfter = stage.id,
			})
		end
	end
	return out
end

Story.actions = {
	saw = {
		args = { scene = "string", skipped = "boolean" },
		run = function(p: Profile, ctx: Types.Ctx, args: any): Types.Result
			local told, stage = find(args.scene)
			if not told or not stage then
				return { ok = false, err = "UNKNOWN_SCENE" }
			elseif not Stages.unlocked(p, stage) then
				return { ok = false, err = "STAGE_LOCKED" }
			end
			if told.mark > p.story.scene then
				p.story.scene = told.mark
				table.insert(ctx.log, { name = "story_scene", fields = { scene = told.id, skipped = args.skipped } })
			end
			return { ok = true, data = {} }
		end,
	},
} :: { [string]: Types.Action }

return Story
