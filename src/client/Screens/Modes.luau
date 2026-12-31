--!strict
-- PLAY opens here. Story is always first and widest, with difficulty chosen on its map.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Info = require("./Stages/Info")
local Kit = require("../UI")
local Press = require("../UI/Press")
local Ready = require("../App/Ready")
local Screens = require("../Screens")
local Shapes = require("../UI/Shapes")
local Store = require("../App/Store")
local Text = require("../App/Text")
local Unlocks = require("../App/Unlocks")

local Arena = require(ReplicatedStorage.Shared.Meta.Domains.Arena)
local Codex = require(ReplicatedStorage.Shared.Meta.Domains.Codex)
local CodexData = require(ReplicatedStorage.Shared.Data.Codex)
local Events = require(ReplicatedStorage.Shared.Meta.Domains.Events)
local Ftue = require(ReplicatedStorage.Shared.Meta.Domains.Ftue)
local HeroStories = require(ReplicatedStorage.Shared.Meta.Domains.HeroStories)
local HeroStoryData = require(ReplicatedStorage.Shared.Data.HeroStories)
local LiveOps = require(ReplicatedStorage.Shared.Meta.LiveOps)
local Margins = require(ReplicatedStorage.Shared.Meta.Domains.Margins)
local Raid = require(ReplicatedStorage.Shared.Meta.Domains.Raid)
local Raids = require(ReplicatedStorage.Shared.Data.Raids)
local StageData = require(ReplicatedStorage.Shared.Data.Stages)
local Stages = require(ReplicatedStorage.Shared.Meta.Domains.Stages)
local TrialData = require(ReplicatedStorage.Shared.Data.Trials)
local Trials = require(ReplicatedStorage.Shared.Meta.Domains.Trials)

local Theme = Kit.Theme

local ORDER = { "EVENTS", "WAVES", "TRIALS", "HERO_STORIES", "ARENA", "RAIDS", "MARGINS" }
local WIDE = 924
local BANNER = 88 -- Story
local CARD = 146 -- how high the others are
local STRIP = 48 -- the Codex below the cards
local GAP = 10

-- What the banner continues: the story, then its Hard Mode; nil when both are done.
local function nextStage(): string?
	local stageId = Stages.nextStory(Store.profile)
	if stageId or not Unlocks.isOpen("HARD_MODE") then
		return stageId
	end
	local tough = Unlocks.hardStage()
	return if Stages.stars(Store.profile, tough) == 0 then tough else nil
end

-- After the last win, let players revisit Story instead of sending them to Waves.
local function story(): Unlocks.Item
	local final = StageData.chapters[#StageData.chapters]
	local stageId = nextStage() or final.stages[#final.stages]
	local stage = StageData.get(stageId) :: StageData.StageDef
	local chapter = StageData.chapterOf(stage)
	return {
		id = "STORY",
		name = "Story",
		text = if stage.hard
			then `Story complete! Next: Hard Mode of {chapter.name}`
			else `Chapter {chapter.id} • {chapter.name}`,
		icon = "STORY",
		tone = "gold",
		screen = "Stages",
		params = function()
			return { stageId = stageId }
		end,
	}
end

-- One line of what is waiting there.
local STATUS: { [string]: () -> string } = {
	EVENTS = function()
		local view = Events.view(Store.profile, Store.ctx())
		return if view then `{Text.countdown(view.endsAt - Store.now())} left` else ""
	end,
	WAVES = function()
		return `Best: wave {Store.profile.waves.best}`
	end,
	TRIALS = function()
		return `{Trials.count(Store.profile)} of {#TrialData.order} solved`
	end,
	HERO_STORIES = function()
		return `{HeroStories.finished(Store.profile)} of {#HeroStoryData.order} finished`
	end,
	ARENA = function()
		return `{Text.plural(Arena.ticketsLeft(Store.profile, Store.ctx()), "ticket")} left today`
	end,
	RAIDS = function()
		return `{Raid.rewardsLeft(Store.profile, Store.ctx())} of {Raids.REWARDED} rewards left`
	end,
	MARGINS = function()
		local run = Store.profile.margins.run
		return if run
			then `On step {math.max(1, run.row)} of {#run.map}`
			else `{Margins.pagesLeft(Store.profile, Store.ctx())} pages left this week`
	end,
}

local function ready(item: Unlocks.Item): boolean
	-- Waves shares the Stages screen, but only Story has star chests.
	return item.id ~= "WAVES" and Ready.check(item.screen)
end

-- What most players came for: one tap to where they left off.
local function banner(parent: Frame): Kit.Button
	local item = story()
	local nextId = nextStage()
	local button = Kit.hero(parent, {
		Name = "STORY",
		Size = UDim2.fromOffset(WIDE, BANNER),
		kind = "primary",
		ready = ready(item),
		onPress = function()
			Unlocks.open(item)
		end,
	})
	local ink = Theme.inkOn("gold")
	Kit.icon(button.face, item.icon, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 62, 0.5, 0),
		Size = UDim2.fromOffset(56, 56),
	})
	Kit.heading(
		button.face,
		if nextId then `CONTINUE {Info.title(StageData.get(nextId) :: StageData.StageDef)}` else "STORY COMPLETE",
		{
			Name = "ModeName",
			Position = UDim2.fromOffset(136, 8),
			Size = UDim2.fromOffset(490, 38),
			TextSize = Theme.HEADING,
			TextColor3 = ink,
			TextXAlignment = Enum.TextXAlignment.Left,
			fit = true,
		}
	)
	Kit.body(button.face, if nextId then item.text else "Play any stage again", {
		Name = "Status",
		Position = UDim2.fromOffset(136, 46),
		Size = UDim2.fromOffset(490, 24),
		TextColor3 = ink,
		fit = true,
	})
	Kit.icon(button.face, "PLAY", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -52, 0.5, 0),
		Size = UDim2.fromOffset(48, 48),
	})
	local news = Unlocks.news()
	if news and news.id == "HARD_MODE" then
		Kit.pill(button.root, {
			Name = "New",
			tone = "pink",
			text = "NEW",
			Position = UDim2.fromOffset(34, -4),
			ZIndex = 6,
		})
	end
	return button
end

-- `opens` is the stage that opens it; nil for one that is open.
local function card(parent: Frame, item: Unlocks.Item, width: number, opens: StageData.StageDef?): GuiObject
	local tone = if opens then "quiet" else item.tone
	local root = Press.button(item.id)
	root.Size = UDim2.fromOffset(width, CARD)
	root.Parent = parent
	local box = Shapes.box(root, { tone = if opens then "panel" else "raised", lip = 3 })
	local sky = Kit.slant(root, {
		tone = tone,
		width = width - 30,
		height = 50,
		lip = 2,
	}, { Name = "Sky", Position = UDim2.fromOffset(15, 8), ZIndex = 1 })
	Kit.icon(sky, if opens then "LOCK" else item.icon, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, -2),
		Size = UDim2.fromOffset(40, 40),
	})
	Kit.heading(root, string.upper(item.name), {
		Name = "ModeName",
		Position = UDim2.fromOffset(10, 58),
		Size = UDim2.new(1, -20, 0, 26),
		fit = true,
		ZIndex = 2,
	})
	Kit.body(root, item.text, {
		Name = "About",
		Position = UDim2.fromOffset(12, 83),
		Size = UDim2.new(1, -24, 0, 34),
		TextSize = Theme.NOTE,
		TextColor3 = Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
		ZIndex = 2,
	})
	Kit.body(root, if opens then `Opens after {Info.title(opens)}` else STATUS[item.id](), {
		Name = "Status",
		Position = UDim2.fromOffset(10, 117),
		Size = UDim2.new(1, -20, 0, 22),
		TextColor3 = if opens then Theme.TEXT else Theme.GOLD,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
		ZIndex = 2,
	})
	local news = Unlocks.news()
	if news and news.id == item.id then
		Kit.pill(root, {
			Name = "New",
			tone = "pink",
			text = "NEW",
			Position = UDim2.fromOffset(-6, -4),
			ZIndex = 6,
		})
	end
	if not opens and ready(item) then
		Kit.dot(root, { Position = UDim2.new(1, -4, 0, 4) })
	end
	Press.bind(root, {
		down = function(on)
			Shapes.setBox(box, { tone = if opens then "panel" else "raised", lip = if on then 1 else 3 })
		end,
		enabled = function()
			return opens == nil
		end,
		denied = function()
			Kit.toast(`Win Stage {(opens :: any).chapter}-{(opens :: any).index} to open it.`, "info")
		end,
		press = function()
			Unlocks.open(item)
		end,
	})
	return root
end

-- A book isn't a mode, so it gets a slim row and no card.
local function codex(parent: Frame, y: number, width: number)
	local item = Unlocks.get("CODEX")
	local opens = Unlocks.opensAt("CODEX")
	local button = Kit.button(parent, {
		Name = "CODEX",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, y),
		Size = UDim2.fromOffset(math.min(width, 456), STRIP),
		enabled = not opens,
		onDenied = function()
			Kit.toast(Screens.lockHint("Codex"), "info")
		end,
		text = if opens
			then `CODEX  •  WIN STAGE {opens.chapter}-{opens.index}`
			else `CODEX  {Codex.found(Store.profile)} OF {CodexData.total} PAGES`,
		icon = if opens then "LOCK" else item.icon,
		kind = "quiet",
		onPress = function()
			Unlocks.open(item)
		end,
	})
	if opens then
		return
	end
	local news = Unlocks.news()
	if news and news.id == item.id then
		Kit.pill(button.root, {
			Name = "New",
			tone = "pink",
			text = "NEW",
			Position = UDim2.fromOffset(-6, -4),
			ZIndex = 6,
		})
	elseif ready(item) then
		Kit.dot(button.root, { Position = UDim2.new(1, -4, 0, 4) })
	end
end

local function build(ctx: Screens.Ctx): Screens.Built
	local root = Kit.group(nil :: any, { Name = "Modes", Size = UDim2.fromScale(1, 1) })
	local function draw()
		root:ClearAllChildren()
		local shown: { { item: Unlocks.Item, opens: StageData.StageDef? } } = {}
		-- Keep each mode in the same place when it unlocks. Disabled modes and
		-- events outside their schedule have no card.
		for _, id in ORDER do
			local opens = Unlocks.opensAt(id)
			if
				id == "EVENTS"
				and not Ftue.unlocked(Store.profile, id)
				and LiveOps.event(Store.now(), Store.session.flags)
			then
				opens = StageData.get(Ftue.opensAt(id) :: string)
			end
			if opens or Unlocks.isOpen(id) then
				table.insert(shown, { item = Unlocks.get(id), opens = opens })
			end
		end
		local columns = math.clamp(math.ceil(#shown / 2), 3, 4)
		local width = (WIDE + GAP) // columns - GAP
		local rows = math.ceil(#shown / columns)
		local book = Unlocks.isOpen("CODEX") or Unlocks.opensAt("CODEX") ~= nil
		local height = BANNER + rows * (CARD + GAP) + (if book then GAP + STRIP else 0)
		local top = math.floor(math.max(6, (ctx.size.Y - height) / 2 - 6))
		local first = banner(root).root
		first.Position = UDim2.fromOffset((ctx.size.X - WIDE) // 2, top)
		Kit.anchor("Home.Stages", first, Vector2.new(400, 12))
		Kit.focus(first)
		top += BANNER + GAP
		for i, it in shown do
			local row = (i - 1) // columns
			local inRow = math.min(columns, #shown - row * columns)
			local left = (ctx.size.X - inRow * (width + GAP) + GAP) // 2
			local tile = card(root, it.item, width, it.opens)
			tile.Position = UDim2.fromOffset(left + (i - 1) % columns * (width + GAP), top + row * (CARD + GAP))
		end
		if book then
			codex(root, top + rows * (CARD + GAP), ctx.size.X)
		end
	end
	ctx.scope:add(Store.watch({
		"story",
		"ftue",
		"waves",
		"trials",
		"heroStories",
		"arena",
		"raid",
		"margins",
		"event",
		"codex",
		"session",
	}, draw))
	return {
		root = root,
		destroy = function()
			root:Destroy()
		end,
	}
end

return {
	title = "PLAY",
	tone = "gold",
	backdrop = "FESTIVAL",
	build = build,
} :: Screens.Screen
