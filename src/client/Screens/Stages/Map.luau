--!strict
-- A chapter as a road through its world: ten stages, the way to the other
-- chapters and to Hard Mode, the story so far, and the star chests below.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Kit = require("../../UI")
local Landscape = require("./Landscape")
local Lead = require("../../App/Lead")
local Press = require("../../UI/Press")
local Shapes = require("../../UI/Shapes")
local Store = require("../../App/Store")
local StoryLog = require("./StoryLog")
local Text = require("../../App/Text")
local Unlocks = require("../../App/Unlocks")
local WorldPicker = require("./WorldPicker")

local Ftue = require(ReplicatedStorage.Shared.Meta.Domains.Ftue)
local StageData = require(ReplicatedStorage.Shared.Data.Stages)
local Stages = require(ReplicatedStorage.Shared.Meta.Domains.Stages)

local Theme = Kit.Theme

local Map = {}

Map.SIZE = Vector2.new(592, 464)

-- Middle of each stage's stone.
local SPOTS = {
	Vector2.new(62, 302),
	Vector2.new(178, 322),
	Vector2.new(296, 314),
	Vector2.new(414, 322),
	Vector2.new(522, 262),
	Vector2.new(406, 222),
	Vector2.new(288, 226),
	Vector2.new(164, 220),
	Vector2.new(64, 158),
	Vector2.new(196, 122),
}
local STONE, BOSS = 58, 78

local function road(parent: Frame, reached: number)
	for i = 1, #SPOTS - 1 do
		local from, to = SPOTS[i], SPOTS[i + 1]
		local along = (to - from).Unit
		local a, b = from + along * 40, to - along * 40
		local steps = math.max(2, math.floor((b - a).Magnitude / 15))
		for n = 0, steps do
			local at = a:Lerp(b, n / steps)
			local walked = i < reached
			local stone = Instance.new("Frame")
			stone.Name = "Road"
			stone.AnchorPoint = Vector2.new(0.5, 0.5)
			stone.BackgroundColor3 = if walked then Theme.GOLD else Theme.tone("quiet").light
			stone.BorderColor3 = Theme.INK
			stone.BorderSizePixel = 2
			-- Whole art pixels, so every stone is as sharp as the next.
			stone.Position = UDim2.fromOffset(math.round(at.X / 2) * 2, math.round(at.Y / 2) * 2)
			stone.Size = UDim2.fromOffset(8, 8)
			stone.Parent = parent
		end
	end
end

local function drawStage(parent: Frame, stage: StageData.StageDef, chosen: boolean, isNext: boolean, onChoose: () -> ())
	local index = stage.index :: number
	local spot = SPOTS[index]
	local size = if stage.boss then BOSS else STONE
	local stars = Stages.stars(Store.profile, stage.id)
	local open = Stages.unlocked(Store.profile, stage)
	local button = Press.button("Stage" .. index)
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.Position = UDim2.fromOffset(spot.X, spot.Y)
	button.Size = UDim2.fromOffset(size, size)
	button.ZIndex = if chosen then 4 else 3
	button.Parent = parent
	local tone = if not open then "quiet" elseif stage.boss then "red" elseif stars > 0 then "gold" else "blue"
	local box = Shapes.box(button, { tone = tone, lip = 3 })
	if stage.boss then
		local boss = stage.enemies[1]
		for _, enemy in stage.enemies do
			if enemy.boss then
				boss = enemy
			end
		end
		local face = Kit.portrait(button, boss.unitId, {
			Position = UDim2.fromOffset(9, 4),
			Size = UDim2.fromOffset(60, 60),
		})
		if not open then
			face.ImageColor3 = Color3.fromRGB(44, 72, 102)
		end
		Kit.icon(button, "CROWN", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0, -6),
			ZIndex = 3,
		})
	elseif open then
		Kit.heading(button, tostring(index), {
			Name = "Number",
			Size = UDim2.new(1, 0, 1, -8),
			TextSize = Theme.HEADING,
		})
	end
	if not open then
		Kit.icon(button, "LOCK", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, -3),
			ZIndex = 3,
		})
	end
	-- Name, and the stars won, on one tag under the stone.
	local tag = Kit.group(button, {
		Name = "Tag",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, if open then 8 else 2),
		Size = UDim2.fromOffset(if #stage.name > 16 then 126 else 112, 20), -- more would touch the next one
		BackgroundColor3 = Theme.INK,
		BackgroundTransparency = 0.15,
		ZIndex = 3,
	})
	Kit.body(tag, stage.name, {
		Name = "StageName",
		Size = UDim2.fromScale(1, 1),
		TextSize = Theme.NOTE,
		TextColor3 = if open then Theme.TEXT else Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	if open then
		for i = 1, 3 do
			Kit.icon(button, if i <= stars then "STAR" else "STAR_EMPTY", {
				Name = "Star" .. i,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, (i - 2) * 20, 1, -2),
				Size = UDim2.fromOffset(if i == 2 then 24 else 20, if i == 2 then 24 else 20),
				ZIndex = 4,
			})
		end
	end
	-- What winning it opens, so there is always something to look forward to.
	local opens = if stars == 0 then Unlocks.at(stage.id) else nil
	if opens then
		local chip = Kit.panel(button, {
			Name = "Opens_" .. opens.id,
			tone = "pink",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(4, 6),
			Size = UDim2.fromOffset(34, 34),
			ZIndex = 5,
		})
		Kit.icon(chip, opens.icon, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(24, 24),
		})
	end
	if chosen then
		Shapes.brackets(button, Theme.TEXT, { ZIndex = 5 })
	end
	if isNext then
		local arrow = Kit.icon(button, "ARROW_DOWN", {
			Name = "Next",
			AnchorPoint = Vector2.new(0.5, 1),
			ZIndex = 5,
			ImageColor3 = Theme.GOLD,
		})
		-- Low enough to stay off the name of the stage above.
		local rest = if stage.boss then -20 else 4
		arrow.Position = UDim2.new(0.5, 0, 0, rest)
		Kit.Motion.loop(arrow, function(t)
			arrow.Position = UDim2.new(0.5, 0, 0, rest - math.abs(math.sin(t * 4)) * 5)
		end)
	end
	Press.bind(button, {
		down = function(on)
			Shapes.setBox(box, { tone = tone, lip = if on then 0 else 3, drop = if on then 3 else 0 })
		end,
		press = onChoose,
	})
end

local function chests(parent: Frame, chapter: StageData.Chapter)
	local p = Store.profile
	local most = #chapter.stages * 3
	local stars = Stages.chapterStars(p, chapter.id, chapter.hard)
	local card = Kit.panel(parent, {
		Name = "Chests",
		Position = UDim2.fromOffset(0, Map.SIZE.Y - 74),
		Size = UDim2.fromOffset(Map.SIZE.X - 4, 74),
	})
	Kit.icon(card, "STAR", { Position = UDim2.fromOffset(14, 19), Size = UDim2.fromOffset(36, 36) })
	Kit.heading(card, `{stars}/{most}`, {
		Name = "Total",
		Position = UDim2.fromOffset(54, 19),
		Size = UDim2.fromOffset(82, 36),
		TextXAlignment = Enum.TextXAlignment.Left,
		fit = true,
	})
	local from, wide = 146, 396
	Kit.bar(card, {
		Position = UDim2.fromOffset(from, 28),
		Size = UDim2.fromOffset(wide, 20),
		value = stars,
		max = most,
		text = "",
	})
	for _, chest in chapter.chests do
		local taken = p.story.chests[Stages.chestKey(chapter.id, chest.stars, chapter.hard)] == true
		local ready = not taken and stars >= chest.stars
		local button: Kit.Button
		button = Kit.button(card, {
			Name = "Chest" .. chest.stars,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(from + wide * chest.stars / most, 37),
			Size = UDim2.fromOffset(62, 62),
			tone = if ready then "gold" elseif taken then "panel" else "quiet",
			ready = ready,
			ZIndex = 3,
			onPress = function()
				if ready then
					local args = { chapter = chapter.id, stars = chest.stars, hard = chapter.hard }
					Act.claim(button, "Stages.claimChest", args, "STAR CHEST")
					return
				end
				local parts = {}
				for _, entry in Kit.rewardEntries(chest.reward) do
					table.insert(
						parts,
						if entry.kind == "resource" then `{Text.number(entry.amount)} {entry.name}` else entry.name
					)
				end
				Kit.tip(
					button.root,
					if taken then "ALREADY OPENED" else `AT {chest.stars} STARS`,
					table.concat(parts, ", ")
				)
			end,
		})
		local icon = Kit.icon(button.face, if taken then "CHECK" else "CHEST", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, -10),
		})
		Kit.heading(button.face, tostring(chest.stars), {
			Name = "Needs",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -3),
			Size = UDim2.fromOffset(50, 18),
			TextSize = Theme.SMALL,
			TextColor3 = if ready then Theme.TEXT else Theme.MUTED,
		})
		if ready then
			Kit.Motion.loop(icon, function(t)
				icon.Rotation = math.sin(t * 10) * (if t % 1.6 < 0.6 then 10 else 0)
			end)
		end
	end
end

-- Where to stand in a chapter: its first stage still to beat, or its boss.
function Map.enter(chapter: StageData.Chapter): string
	return Stages.nextIn(Store.profile, chapter) or chapter.stages[#chapter.stages]
end

-- The chapter's name between two arrows, and NORMAL / HARD once that exists.
local function header(parent: Frame, chapter: StageData.Chapter, onChoose: (stageId: string) -> ())
	local p = Store.profile
	local list = if chapter.hard then StageData.hard else StageData.chapters
	-- The name is a button too: it opens the list of all worlds.
	Kit.hero(parent, {
		Name = "Chapter",
		Position = UDim2.fromOffset(288, 52),
		Size = UDim2.fromOffset(246, 42),
		tone = if chapter.hard then "red" else "violet",
		icon = if #chapter.name > 18 then nil else "MAP", -- a long name needs the room
		iconSize = 24,
		text = string.upper(`{chapter.id}. {chapter.name}`),
		textSize = Theme.SMALL,
		ZIndex = 2,
		onPress = function()
			WorldPicker.open(chapter, function(other)
				onChoose(Map.enter(other))
			end)
		end,
	})
	for _, step in { -1, 1 } do
		local other = list[chapter.id + step]
		Kit.button(parent, {
			Name = if step < 0 then "LastWorld" else "NextWorld",
			Position = UDim2.fromOffset(if step < 0 then 240 else 542, 52),
			Size = UDim2.fromOffset(40, 42),
			icon = if step < 0 then "ARROW_LEFT" else "ARROW_RIGHT",
			iconSize = 24,
			kind = "secondary",
			enabled = other ~= nil,
			ready = other ~= nil and Stages.chestReady(p, other.id, other.hard),
			ZIndex = 3,
			onPress = function()
				onChoose(Map.enter(other))
			end,
		})
	end
	if not Store.flag("HARD_MODE") then
		return
	end
	local news = Unlocks.news()
	for i, mode in { StageData.chapters, StageData.hard } do
		local there = mode[chapter.id]
		local locked = there.hard and not Ftue.unlocked(p, "HARD_MODE")
		local on = there.hard == chapter.hard
		Kit.button(parent, {
			Name = if there.hard then "Hard" else "Normal",
			Position = UDim2.fromOffset(262 + (i - 1) * 94, 102),
			Size = UDim2.fromOffset(90, 44),
			enabled = not locked,
			icon = if locked then "LOCK" else nil,
			iconSize = 18,
			onDenied = function()
				Kit.toast("Win Stage 2-4 to unlock Hard Mode.", "info")
			end,
			text = if there.hard then "HARD" else "NORMAL",
			textSize = Theme.SMALL,
			tone = if not on then "quiet" elseif there.hard then "red" else "violet",
			ready = not on
				and (
					Stages.chestReady(p, there.id, there.hard)
					or (there.hard and news ~= nil and news.id == "HARD_MODE")
				),
			ZIndex = 3,
			onPress = function()
				if not on then
					-- The current Normal chapter often hasn't unlocked its Hard counterpart yet.
					local stageId = Map.enter(there)
					if
						there.hard
						and Unlocks.isOpen("HARD_MODE")
						and not Stages.unlocked(p, StageData.get(stageId) :: StageData.StageDef)
					then
						stageId = Unlocks.hardStage()
					end
					onChoose(stageId)
				end
			end,
		})
	end
end

-- Draws a chapter into `parent`, Map.SIZE big.
function Map.draw(parent: Frame, chapter: StageData.Chapter, chosen: string, onChoose: (stageId: string) -> ())
	parent:ClearAllChildren()
	local nextId = Stages.nextIn(Store.profile, chapter)
	if nextId and not Stages.unlocked(Store.profile, StageData.get(nextId) :: any) then
		nextId = nil
	end
	local at = 0
	for i, stageId in chapter.stages do
		if stageId == nextId then
			at = i
		end
	end
	Landscape.draw(parent, UDim2.fromOffset(0, 48), chapter.id, chapter.hard)
	local walked = if Stages.nextIn(Store.profile, chapter) then at else #chapter.stages
	road(parent, walked)
	header(parent, chapter, onChoose)
	for i, stageId in chapter.stages do
		drawStage(parent, StageData.get(stageId) :: any, stageId == chosen, i == at, function()
			onChoose(stageId)
		end)
	end
	StoryLog.button(parent, chapter)
	-- The player's own fighter waits beside the road.
	local unitId, skin = Lead.get()
	Kit.figure(parent, {
		unitId = unitId,
		skin = skin,
		Position = UDim2.fromOffset(474, 204),
		look = -1,
		ZIndex = 2,
	})
	chests(parent, chapter)
end

return Map
