--!strict
-- The story log of a chapter: a button on its map and a window where the scenes
-- the player has reached can be watched again. The last chapter's ends with the
-- credits.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Credits = require("./Credits")
local Info = require("./Info")
local Kit = require("../../UI")
local Store = require("../../App/Store")
local Story = require("../../App/Story")

local StageData = require(ReplicatedStorage.Shared.Data.Stages)
local Stages = require(ReplicatedStorage.Shared.Meta.Domains.Stages)
local StoryRules = require(ReplicatedStorage.Shared.Meta.Domains.Story)

local Theme = Kit.Theme

local StoryLog = {}

local COLUMNS = 2
local CARD = Vector2.new(330, 72)
local GAP = 12

-- `map` is what it opens over: once that is gone, it doesn't come back.
local function open(map: Frame, chapter: StageData.Chapter)
	local list = StoryRules.log(Store.profile, chapter)
	if chapter.stages[#chapter.stages] == Credits.STAGE then
		local won = Stages.stars(Store.profile, Credits.STAGE) > 0
		table.insert(list, {
			id = "credits",
			title = "Everybody, one more time",
			lines = if won then {} else nil,
			opensAfter = Credits.STAGE,
		})
	end
	local rows = math.ceil(#list / COLUMNS)
	local window = Kit.window({
		title = "STORY SO FAR",
		tone = "violet",
		size = Vector2.new(CARD.X * COLUMNS + GAP + 40, 84 + rows * (CARD.Y + GAP) - GAP),
	})
	for i, entry in list do
		local lines = entry.lines
		local card = Kit.button(window.body, {
			Name = "Scene" .. i,
			Position = UDim2.fromOffset((i - 1) % COLUMNS * (CARD.X + GAP), (i - 1) // COLUMNS * (CARD.Y + GAP)),
			Size = UDim2.fromOffset(CARD.X, CARD.Y),
			tone = if lines then "violet" else "quiet",
			enabled = lines ~= nil,
			onPress = function()
				if lines then
					-- Over the map, not over this list; then back to it.
					window.close()
					if entry.id == "credits" then
						Credits.play()
					else
						Story.replay(lines, entry.music)
					end
					if map.Parent then
						open(map, chapter)
					end
				end
			end,
		})
		Kit.icon(card.face, if lines then "PLAY" else "LOCK", { Position = UDim2.fromOffset(14, 16) })
		local stage = Info.find(entry.opensAfter)
		Kit.body(card.face, if lines or not stage then entry.title else `Beat {Info.title(stage)}`, {
			Name = "Title",
			Position = UDim2.fromOffset(56, 0),
			Size = UDim2.new(1, -68, 1, 0),
			TextSize = 20,
			TextColor3 = if lines then Theme.TEXT else Theme.MUTED,
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
	end
end

-- Nothing until there is more to see than the chapter's opening.
function StoryLog.button(map: Frame, chapter: StageData.Chapter)
	local won = false
	for i, entry in StoryRules.log(Store.profile, chapter) do
		won = won or (i > 1 and entry.lines ~= nil)
	end
	if not won or chapter.hard then
		return
	end
	Kit.button(map, {
		Name = "Scenes",
		Position = UDim2.fromOffset(6, 54),
		Size = UDim2.fromOffset(132, 44),
		icon = "STORY",
		iconSize = 24,
		text = "SCENES",
		textSize = Theme.SMALL,
		tone = "violet",
		ZIndex = 3,
		onPress = function()
			open(map, chapter)
		end,
	})
end

-- Also from the page of a world in the Codex.
StoryLog.open = open

return StoryLog
