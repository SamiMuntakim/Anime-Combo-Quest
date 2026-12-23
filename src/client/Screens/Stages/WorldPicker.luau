--!strict
-- All worlds at once: name, stars, lock, and a dot where a star chest waits. Two
-- taps from any chapter to any other.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../../UI")
local Store = require("../../App/Store")

local StageData = require(ReplicatedStorage.Shared.Data.Stages)
local Stages = require(ReplicatedStorage.Shared.Meta.Domains.Stages)

local Theme = Kit.Theme

local WorldPicker = {}

local COLUMNS = 5
local CARD = Vector2.new(168, 184)
local GAP = 8

-- The boss of a chapter's last stage, whose face stands for the world.
function WorldPicker.boss(chapter: StageData.Chapter): string
	local stage = StageData.get(chapter.stages[#chapter.stages]) :: StageData.StageDef
	for _, enemy in stage.enemies do
		if enemy.boss then
			return enemy.unitId
		end
	end
	return stage.enemies[1].unitId
end

local function isOpen(chapter: StageData.Chapter): boolean
	return Stages.unlocked(Store.profile, StageData.get(chapter.stages[1]) :: StageData.StageDef)
end

local function stars(parent: Frame, chapter: StageData.Chapter, y: number)
	local won, most = Stages.chapterStars(Store.profile, chapter.id, chapter.hard), #chapter.stages * 3
	Kit.icon(parent, if chapter.hard then "HARD" else "STAR", {
		Position = UDim2.fromOffset(38, y),
		Size = UDim2.fromOffset(20, 20),
	})
	Kit.heading(parent, `{won}/{most}`, {
		Name = if chapter.hard then "HardStars" else "Stars",
		Position = UDim2.fromOffset(64, y),
		Size = UDim2.new(1, -72, 0, 20),
		TextSize = Theme.SMALL,
		TextColor3 = if won == most then Theme.GOLD else Theme.TEXT,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
end

-- `here` is the chapter on the map. The list keeps to its mode where it can.
function WorldPicker.open(here: StageData.Chapter, onPick: (chapter: StageData.Chapter) -> ())
	local p = Store.profile
	local rows = math.ceil(#StageData.chapters / COLUMNS)
	local window = Kit.window({
		title = "WORLDS",
		tone = "violet",
		size = Vector2.new(COLUMNS * (CARD.X + GAP) - GAP + 40, rows * (CARD.Y + GAP) - GAP + 84),
	})
	local nextId = Stages.nextStory(p)
	local nextChapter = if nextId then (StageData.get(nextId) :: StageData.StageDef).chapter else nil
	for id, chapter in StageData.chapters do
		local open, hard = isOpen(chapter), StageData.hard[id]
		local hardOpen = Store.flag("HARD_MODE") and isOpen(hard)
		local chest = Stages.chestReady(p, id) or (hardOpen and Stages.chestReady(p, id, true))
		local card = Kit.button(window.body, {
			Name = "World" .. id,
			Position = UDim2.fromOffset((id - 1) % COLUMNS * (CARD.X + GAP), (id - 1) // COLUMNS * (CARD.Y + GAP)),
			Size = UDim2.fromOffset(CARD.X, CARD.Y),
			tone = if id == here.id then "violet" elseif open then "raised" else "quiet",
			ready = chest,
			onPress = function()
				window.close()
				-- Straight to the chest, if that is in the other mode.
				local mode = if here.hard and hardOpen then hard else chapter
				if chest and not Stages.chestReady(p, id, mode.hard) then
					mode = if mode.hard then chapter else hard
				end
				onPick(mode)
			end,
		})
		local face = Kit.portrait(card.face, WorldPicker.boss(chapter), {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 6),
			Size = UDim2.fromOffset(72, 72),
		})
		if not open then
			face.ImageColor3 = Color3.fromRGB(48, 42, 70)
			Kit.icon(card.face, "LOCK", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0, 44),
				ZIndex = 3,
			})
		end
		Kit.heading(card.face, tostring(id), {
			Name = "Id",
			Position = UDim2.fromOffset(10, 6),
			Size = UDim2.fromOffset(40, 28),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = if open then Theme.GOLD else Theme.MUTED,
		})
		Kit.body(card.face, chapter.name, {
			Name = "WorldName",
			Position = UDim2.fromOffset(6, 82),
			Size = UDim2.new(1, -12, 0, 40),
			TextColor3 = if open then Theme.TEXT else Theme.MUTED,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
		if not open then
			Kit.body(card.face, `Beat Chapter {id - 1}`, {
				Name = "Closed",
				Position = UDim2.fromOffset(6, 132),
				Size = UDim2.new(1, -12, 0, 24),
				TextSize = Theme.NOTE,
				TextColor3 = Theme.MUTED,
				TextXAlignment = Enum.TextXAlignment.Center,
				fit = true,
			})
			continue
		end
		stars(card.face, chapter, 126)
		if hardOpen then
			stars(card.face, hard, 150)
		end
		if id == nextChapter then
			Kit.pill(card.root, {
				Name = "Next",
				tone = "gold",
				text = "NEXT",
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, -8),
				ZIndex = 8,
			})
		end
		if id == here.id then
			Kit.focus(card.root)
		end
	end
end

return WorldPicker
