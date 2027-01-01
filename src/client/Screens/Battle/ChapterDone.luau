--!strict
-- A chapter is over: its world, the boss who holds nothing any more, the Links won
-- so far, and everything that opens now. Shown once, after the first win over a
-- chapter's last boss and its scene, before the rewards.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CosmeticFx = require("../../UI/CosmeticFx")
local Kit = require("../../UI")
local Landscape = require("../Stages/Landscape")
local Lead = require("../../App/Lead")
local Store = require("../../App/Store")
local Unlocks = require("../../App/Unlocks")
local WorldPicker = require("../Stages/WorldPicker")

local Economy = require(ReplicatedStorage.Shared.Data.Economy)
local StageData = require(ReplicatedStorage.Shared.Data.Stages)
local Stages = require(ReplicatedStorage.Shared.Meta.Domains.Stages)

local Theme = Kit.Theme

local ChapterDone = {}

-- Links the team holds after each chapter: one is lost in the sixth and made again
-- in the seventh (docs/01-gameplay/story-bible.md).
local LINKS = { 1, 2, 3, 4, 5, 5, 7, 8, 9, 10 }

local PICTURE = 0.74 -- of the map's picture
local LEFT, WIDE = 28, 436 -- the picture's column
local RIGHT, ROW = 492, Vector2.new(440, 74)

type Row = { icon: string, tone: string, title: string, text: string }

-- True for the first win over a chapter's last boss. Ask before the win is in the
-- profile.
function ChapterDone.due(stage: StageData.StageDef): boolean
	return stage.kind == "STORY"
		and not stage.hard
		and stage.index == #StageData.chapterOf(stage).stages
		and Stages.stars(Store.profile, stage.id) == 0
end

local function awakens(before: number, cap: number): number?
	for tier, need in Economy.AWAKEN do
		if need.level and need.level > before and need.level <= cap then
			return tier
		end
	end
	return nil
end

local COUNT = { "first", "second", "third", "fourth", "fifth" }

-- What this boss opens. Worked out from the rules, not from the profile: the win
-- may not have come back from the server yet.
function ChapterDone.opened(stage: StageData.StageDef): { Row }
	local id = stage.chapter :: number
	local rows: { Row } = {}
	local nextWorld = StageData.chapters[id + 1]
	if nextWorld then
		table.insert(rows, {
			icon = "MAP",
			tone = "violet",
			title = "A NEW WORLD",
			text = `Chapter {nextWorld.id}: {nextWorld.name}`,
		})
	else
		table.insert(rows, {
			icon = "CROWN",
			tone = "gold",
			title = "THE WHOLE STORY",
			text = "Ten worlds, and you saved every page.",
		})
	end
	local item = Unlocks.at(stage.id)
	if item then
		table.insert(rows, { icon = item.icon, tone = item.tone, title = string.upper(item.name), text = item.text })
	end
	local gain = Economy.LEVEL_CAP_GAIN[id] or 0
	if gain > 0 then
		local before = Economy.LEVEL_CAP_START
		for chapter = 1, id - 1 do
			before += Economy.LEVEL_CAP_GAIN[chapter]
		end
		local cap = before + gain
		local tier = awakens(before, cap)
		table.insert(rows, {
			icon = "LEVEL_CAP",
			tone = "blue",
			title = `TOP LEVEL {cap}`,
			text = if tier
				then `And from level {Economy.AWAKEN[tier].level}: the {COUNT[tier]} awakening!`
				else "Your units can train further now.",
		})
	end
	-- (The first chapter's comes a little later and has its own moment.)
	if
		Store.flag("HARD_MODE")
		and Stages.opensAfter(StageData.get(StageData.hard[id].stages[1]) :: any) == stage.id
	then
		table.insert(rows, {
			icon = "HARD",
			tone = "red",
			title = "HARD MODE",
			text = "The same chapter, tougher, with 30 new stars.",
		})
	end
	return rows
end

local function links(parent: Frame, chapter: number)
	local held = LINKS[chapter]
	local before = LINKS[chapter - 1] or 0
	local strip = Kit.panel(parent, {
		Name = "Links",
		Position = UDim2.fromOffset(LEFT, 444),
		Size = UDim2.fromOffset(WIDE, 76),
		ZIndex = 4,
	})
	Kit.heading(strip, if held > before then `LINK {held} OF {#LINKS}` else `{held} OF {#LINKS} LINKS LEFT`, {
		Name = "LinkCount",
		Position = UDim2.fromOffset(0, 8),
		Size = UDim2.new(1, 0, 0, 20),
		TextSize = Theme.SMALL,
		TextColor3 = Theme.GOLD,
	})
	for i = 1, #LINKS do
		local icon = Kit.icon(strip, "SET", {
			Name = if i <= held then "Won" .. i else "Missing" .. i,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(WIDE / 2 + (i - (#LINKS + 1) / 2) * 41, 50),
			Size = UDim2.fromOffset(32, 32),
			ImageColor3 = if i <= held then Color3.new(1, 1, 1) else Color3.fromRGB(44, 72, 102),
		})
		if i <= held and i > before then
			task.delay(0.8 + (i - before) * 0.15, function()
				if icon.Parent then
					Kit.Motion.pop(icon, 2.6, 0.5)
					Kit.Sound.play("crit", 1.2)
				end
			end)
		end
	end
end

-- Yields until the player goes on, or `parent` is gone.
function ChapterDone.play(parent: Frame, stage: StageData.StageDef)
	local chapter = StageData.chapterOf(stage)
	local root = Kit.group(parent, { Name = "ChapterDone", Size = UDim2.fromScale(1, 1), ZIndex = 12 })
	Kit.backdrop(Kit.group(root, { Name = "Behind", Size = UDim2.fromScale(1, 1), ZIndex = -1 }), "DUSK")
	local shade = Instance.new("Frame")
	shade.Name = "Shade"
	shade.Active = true
	shade.AnchorPoint = Vector2.new(0.5, 0.5)
	shade.BackgroundColor3 = Color3.fromRGB(14, 27, 48)
	shade.BackgroundTransparency = 0.45
	shade.BorderSizePixel = 0
	shade.Position = UDim2.fromScale(0.5, 0.5)
	shade.Size = UDim2.fromScale(3, 3)
	shade.ZIndex = 0
	shade.Parent = root
	if not Kit.Motion.reduced then
		CosmeticFx.fireworks(Kit.group(root, { Name = "Sky", ZIndex = 1 }), Vector2.new(960, 420), 4)
	end
	Kit.Sound.play("chapter")

	local title = Kit.heading(root, `CHAPTER {chapter.id} COMPLETE!`, {
		Name = "Title",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(480, 44),
		Size = UDim2.fromOffset(860, 64),
		TextSize = Theme.HUGE,
		TextColor3 = Theme.GOLD,
		outline = 2,
		ZIndex = 5,
		fit = true,
	})
	Kit.Motion.pop(title, 2, 0.35)

	-- The world, with the two who fought for it.
	local size = Landscape.SIZE * PICTURE
	local place = Kit.group(root, {
		Name = "Place",
		Position = UDim2.fromOffset(LEFT, 122),
		Size = UDim2.fromOffset(size.X, size.Y),
		ZIndex = 3,
	})
	local picture = Kit.group(place, { Size = UDim2.fromOffset(Landscape.SIZE.X, Landscape.SIZE.Y) })
	local scale = Instance.new("UIScale")
	scale.Scale = PICTURE
	scale.Parent = picture
	Landscape.draw(picture, UDim2.new(), chapter.id, false)
	local lead, skin = Lead.get()
	Kit.figure(place, {
		unitId = lead,
		skin = skin,
		scale = 1.5,
		look = 1,
		Position = UDim2.fromOffset(130, size.Y - 18),
		ZIndex = 3,
	})
	Kit.figure(place, {
		unitId = WorldPicker.boss(chapter),
		scale = 1.5,
		look = -1,
		Position = UDim2.fromOffset(size.X - 130, size.Y - 18),
		ZIndex = 3,
	})
	Kit.plate(root, {
		Name = "World",
		Position = UDim2.fromOffset(LEFT - 8, 376),
		width = WIDE + 16,
		height = 48,
		tone = "violet",
		text = string.upper(chapter.name),
		ZIndex = 5,
	})
	Kit.Motion.slide(place, -500, 0, 0.35)
	links(root, chapter.id)

	Kit.heading(root, "NOW OPEN", {
		Name = "NowOpen",
		Position = UDim2.fromOffset(RIGHT, 92),
		Size = UDim2.fromOffset(ROW.X, 26),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 4,
	})
	for i, row in ChapterDone.opened(stage) do
		local card = Kit.panel(root, {
			Name = "Opened" .. i,
			tone = "raised",
			Position = UDim2.fromOffset(RIGHT, 124 + (i - 1) * (ROW.Y + 6)),
			Size = UDim2.fromOffset(ROW.X, ROW.Y),
			ZIndex = 4,
		})
		local badge = Kit.panel(card, {
			tone = row.tone,
			Position = UDim2.fromOffset(9, 9),
			Size = UDim2.fromOffset(56, 56),
		})
		Kit.icon(badge, row.icon, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(48, 48),
		})
		Kit.heading(card, row.title, {
			Name = "What",
			Position = UDim2.fromOffset(78, 10),
			Size = UDim2.new(1, -90, 0, 26),
			TextColor3 = Theme.GOLD,
			TextXAlignment = Enum.TextXAlignment.Left,
			fit = true,
		})
		Kit.body(card, row.text, {
			Name = "Text",
			Position = UDim2.fromOffset(78, 38),
			Size = UDim2.new(1, -90, 0, 26),
			fit = true,
		})
		Kit.Motion.slide(card, 520, 0, 0.3 + i * 0.12)
	end

	local done = false
	local go = Kit.hero(root, {
		Name = "Continue",
		Position = UDim2.fromOffset(654, 446),
		Size = UDim2.fromOffset(290, 82),
		kind = "primary",
		text = "REWARDS",
		textSize = Theme.HEADING,
		icon = "CHEST",
		iconSize = 40,
		ZIndex = 6,
		onPress = function()
			done = true
		end,
	})
	Kit.focus(go.root)
	while not done and root.Parent do
		task.wait(0.05)
	end
	root:Destroy()
end

return ChapterDone
