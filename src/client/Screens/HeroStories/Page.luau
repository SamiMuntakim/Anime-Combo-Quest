--!strict
-- One hero's page: who they are on the left, their life in a paragraph and the three
-- episodes on the right.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CosmeticArt = require("../../UI/CosmeticArt")
local CosmeticView = require("../../UI/CosmeticView")
local Hero = require("../Trials/Hero")
local Kit = require("../../UI")
local Pieces = require("../Trials/Pieces")
local Router = require("../../App/Router")
local Store = require("../../App/Store")
local Tell = require("./Tell")

local Data = require(ReplicatedStorage.Shared.Data.HeroStories)
local HeroStories = require(ReplicatedStorage.Shared.Meta.Domains.HeroStories)
local StoryFight = require(ReplicatedStorage.Shared.Content.StoryFight)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

local Page = {}

local LEFT = { x = 10, width = 226 }
local RIGHT = { x = 246, width = 704 }
local HEIGHT = 464
local TOP = 116 -- the paragraph
local ROW = 112
local ACT = 150 -- the column with the buttons of an episode
local FACE = 46

-- Reads the profile, so ask for a new one after a change.
local function drawHero(parent: Frame, story: Data.Story, turn: (by: number) -> ())
	local def = Units.byId[story.hero]
	local own = Store.profile.roster[story.hero]
	local won = HeroStories.won(Store.profile, story.hero)
	local card = Kit.panel(parent, { Name = "Card", Size = UDim2.fromScale(1, 1), edge = Theme.tone(def.rarity).light })
	Kit.icon(card, def.element, { Position = UDim2.fromOffset(10, 8), ZIndex = 5 })
	Kit.body(card, def.name, {
		Name = "HeroName",
		Position = UDim2.fromOffset(48, 6),
		Size = UDim2.fromOffset(LEFT.width - 58, 36),
		TextSize = 20,
		TextYAlignment = Enum.TextYAlignment.Center,
		ZIndex = 5,
		fit = true,
	})
	Kit.slant(card, {
		tone = def.rarity,
		width = LEFT.width - 12,
		height = 100,
		halftone = true,
	}, { Name = "Floor", Position = UDim2.fromOffset(6, 176), ZIndex = 1 })
	local feet = UDim2.fromOffset(LEFT.width / 2, 258)
	local figure = Kit.figure(card, {
		unitId = story.hero,
		skin = if own then own.skin else nil,
		scale = 1.5,
		Position = feet,
		ZIndex = 3,
	})
	CosmeticView.stage(card, figure, Vector2.new(116, 190), feet)
	for i = 1, Data.EPISODES do
		Kit.icon(card, if i <= won then "STAR" else "STAR_EMPTY", {
			Name = "Star" .. i,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(LEFT.width / 2 + (i - 2) * 44, 304),
			Size = UDim2.fromOffset(40, 40),
			ZIndex = 5,
		})
	end
	Kit.heading(card, if won >= Data.EPISODES then "YOUR TITLE" else "WIN THIS TITLE", {
		Name = "TitleNote",
		Position = UDim2.fromOffset(8, 336),
		Size = UDim2.new(1, -16, 0, 18),
		TextSize = Theme.SMALL,
		TextColor3 = if won >= Data.EPISODES then Theme.GOLD else Theme.MUTED,
	})
	CosmeticArt.nameplate(card, story.title.id, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(LEFT.width / 2, 362),
		height = 28,
	})
	for i, by in { -1, 1 } do
		Kit.iconButton(card, if by < 0 then "ARROW_LEFT" else "ARROW_RIGHT", {
			Name = if by < 0 then "Before" else "After",
			AnchorPoint = Vector2.new(i - 1, 1),
			Position = UDim2.new(i - 1, if by < 0 then 10 else -10, 1, -10),
			onPress = function()
				turn(by)
			end,
		})
	end
	Kit.body(card, `{table.find(Data.order, story.hero)} of {#Data.order}`, {
		Name = "Place",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -10),
		Size = UDim2.fromOffset(90, 48),
		TextColor3 = Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
	})
end

-- The battlefield's rule and who starts hurt; nil if it is a plain fight.
local function rules(episode: Data.Episode): string?
	local lines = {}
	if episode.field then
		table.insert(lines, `{episode.field.name}: {episode.field.text}`)
	end
	for unitId, share in episode.hurt do
		table.insert(lines, `{Units.byId[unitId].name} starts with {math.round(share * 100)}% HP.`)
	end
	return if #lines > 0 then table.concat(lines, "\n") else nil
end

local function drawEpisode(parent: Frame, episode: Data.Episode, y: number): Kit.Button?
	local why = HeroStories.blocked(Store.profile, episode)
	local won = Tell.isWon(episode)
	local row = Kit.panel(parent, {
		Name = "Episode" .. episode.index,
		tone = if why then "quiet" else "raised",
		edge = if not why and not won then Theme.GOLD else nil,
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.fromOffset(RIGHT.width, ROW),
	})
	Kit.icon(row, if won then "STAR" elseif why then "LOCK" else "STAR_EMPTY", {
		Name = "State",
		Position = UDim2.fromOffset(10, 8),
		Size = UDim2.fromOffset(40, 40),
	})
	local wide = RIGHT.width - 60 - ACT - 16
	Kit.body(row, `{episode.index}. {episode.name}`, {
		Name = "EpisodeName",
		Position = UDim2.fromOffset(60, 5),
		Size = UDim2.fromOffset(wide, 26),
		TextSize = 20,
		TextColor3 = if why then Theme.MUTED else Theme.GOLD,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	Kit.body(row, episode.text, {
		Name = "About",
		Position = UDim2.fromOffset(60, 31),
		Size = UDim2.fromOffset(wide, 24),
		TextSize = Theme.NOTE,
		TextColor3 = if why then Theme.MUTED else Theme.TEXT,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})

	-- Both teams, as they will stand there.
	local x = 60
	for _, unit in StoryFight.team(episode) do
		Pieces.face(row, "Friend_" .. unit.defId, unit, UDim2.fromOffset(x, 59), FACE, function()
			Hero.show(unit, `In this story everyone is level {episode.level}, friends and enemies.`)
		end)
		x += FACE + 3
	end
	Kit.heading(row, "VS", {
		Name = "Versus",
		Position = UDim2.fromOffset(x, 59),
		Size = UDim2.fromOffset(34, FACE),
		TextSize = Theme.SMALL,
		TextColor3 = Theme.MUTED,
	})
	x += 37
	for i, unit in StoryFight.enemies(episode) do
		Pieces.face(row, "Enemy" .. i, unit, UDim2.fromOffset(x, 59), FACE)
		x += FACE + 3
	end
	local rule = rules(episode)
	if rule then
		local info: GuiButton
		info = Kit.iconButton(row, "INFO", {
			Name = "Rule",
			Position = UDim2.fromOffset(x + 2, 58),
			onPress = function()
				Kit.tip(info, "IN THIS FIGHT", rule)
			end,
		}).root
	end

	local at = RIGHT.width - ACT - 8
	if why then
		local hero = Units.byId[episode.hero].name
		Kit.body(
			row,
			if why == "EPISODE_NEEDS_HERO"
				then `Opens once {hero} has joined you.`
				else `Win episode {episode.index - 1} first.`,
			{
				Name = "Why",
				Position = UDim2.fromOffset(at, 8),
				Size = UDim2.fromOffset(ACT, ROW - 16),
				TextSize = Theme.NOTE,
				TextColor3 = Theme.MUTED,
				TextXAlignment = Enum.TextXAlignment.Center,
				TextYAlignment = Enum.TextYAlignment.Center,
				fit = true,
			}
		)
		return nil
	end
	local start = Kit.button(row, {
		Name = "Start",
		Position = UDim2.fromOffset(at, 7),
		Size = UDim2.fromOffset(ACT, if won then 50 else ROW - 14),
		kind = if won then "secondary" else "primary",
		text = if won then "AGAIN" else "START",
		textSize = if won then Theme.LABEL else Theme.HEADING,
		note = if won then nil else "",
		onPress = function()
			Router.open("Battle", { stageId = HeroStories.stageId(episode) })
		end,
	})
	if won then
		Kit.button(row, {
			Name = "Watch",
			Position = UDim2.fromOffset(at, 60),
			Size = UDim2.fromOffset(ACT, 46),
			kind = "quiet",
			icon = "STORY",
			iconSize = 24,
			text = "WATCH",
			textSize = Theme.SMALL,
			onPress = function()
				Tell.again(episode)
			end,
		})
	else
		Pieces.pays(start.face, episode.reward.resources or {}, ACT - 8)
	end
	return if won then nil else start
end

-- `turn` goes to the hero before or after this one.
function Page.draw(root: Frame, hero: string, turn: (by: number) -> ())
	local story = Data.byId[hero]
	local left = Kit.group(root, {
		Name = "Hero",
		Position = UDim2.fromOffset(LEFT.x, 6),
		Size = UDim2.fromOffset(LEFT.width, HEIGHT),
	})
	drawHero(left, story, turn)
	local right = Kit.group(root, {
		Name = "Story",
		Position = UDim2.fromOffset(RIGHT.x, 6),
		Size = UDim2.fromOffset(RIGHT.width, HEIGHT),
	})
	local bio = Kit.panel(right, { Name = "Life", Size = UDim2.fromOffset(RIGHT.width, TOP - 6) })
	Kit.heading(bio, string.upper(story.name), {
		Name = "StoryName",
		Position = UDim2.fromOffset(16, 8),
		Size = UDim2.new(1, -32, 0, 28),
		TextSize = Theme.LABEL,
		TextColor3 = Theme.GOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
		fit = true,
	})
	Kit.body(bio, story.bio, {
		Name = "Bio",
		Position = UDim2.fromOffset(16, 38),
		Size = UDim2.new(1, -32, 1, -44),
		TextSize = Theme.NOTE,
		TextYAlignment = Enum.TextYAlignment.Top,
		fit = true,
	})
	local main: Kit.Button? = nil
	for i, episode in story.episodes do
		main = drawEpisode(right, episode, TOP + (i - 1) * (ROW + 6)) or main
	end
	if main then
		Kit.focus(main.root)
	end
end

return Page
