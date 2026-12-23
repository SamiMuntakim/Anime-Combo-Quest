--!strict
-- Every way to play besides the story, on one page: a card for each with what is
-- waiting there, and one for the next that opens. The hub and Stages lead here.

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
local Events = require(ReplicatedStorage.Shared.Meta.Domains.Events)
local HeroStories = require(ReplicatedStorage.Shared.Meta.Domains.HeroStories)
local HeroStoryData = require(ReplicatedStorage.Shared.Data.HeroStories)
local Raids = require(ReplicatedStorage.Shared.Data.Raids)
local StageData = require(ReplicatedStorage.Shared.Data.Stages)
local Stages = require(ReplicatedStorage.Shared.Meta.Domains.Stages)
local TrialData = require(ReplicatedStorage.Shared.Data.Trials)
local Trials = require(ReplicatedStorage.Shared.Meta.Domains.Trials)

local Theme = Kit.Theme

-- An event is over soon, so it comes first; the rest in the order they open.
local ORDER = { "EVENTS", "WAVES", "TRIALS", "HARD_MODE", "HERO_STORIES", "ARENA", "RAIDS" }
local CARD = Vector2.new(222, 224)
local GAP = 12
local COLUMNS = 4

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
	HARD_MODE = function()
		local stars = 0
		for id in StageData.hard do
			stars += Stages.chapterStars(Store.profile, id, true)
		end
		return `{stars} of {#StageData.hard * 30} stars`
	end,
	HERO_STORIES = function()
		return `{HeroStories.finished(Store.profile)} of {#HeroStoryData.order} finished`
	end,
	ARENA = function()
		return `{Text.plural(Arena.ticketsLeft(Store.profile, Store.ctx()), "ticket")} left today`
	end,
	RAIDS = function()
		return `This week: {Raids.boss(Store.now()).name}`
	end,
}

local function ready(item: Unlocks.Item): boolean
	-- On Stages the dot is about star chests, which PLAY leads to.
	return item.screen ~= "Stages" and Ready.check(item.screen)
end

-- `opens` is the stage that opens it; nil for one that is open.
local function card(parent: Frame, item: Unlocks.Item, opens: StageData.StageDef?): GuiObject
	local tone = if opens then "quiet" else item.tone
	local root = Press.button(item.id)
	root.Size = UDim2.fromOffset(CARD.X, CARD.Y)
	root.Parent = parent
	local box = Shapes.box(root, { tone = if opens then "panel" else "raised", lip = 3 })
	local sky = Kit.slant(root, {
		tone = tone,
		width = CARD.X - 30,
		height = 92,
		halftone = true,
		lip = 2,
	}, { Name = "Sky", Position = UDim2.fromOffset(15, 14), ZIndex = 1 })
	Kit.icon(sky, if opens then "LOCK" else item.icon, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, -2),
		Size = UDim2.fromOffset(64, 64),
	})
	Kit.heading(root, string.upper(item.name), {
		Name = "ModeName",
		Position = UDim2.fromOffset(10, 112),
		Size = UDim2.new(1, -20, 0, 26),
		fit = true,
		ZIndex = 2,
	})
	Kit.body(root, item.text, {
		Name = "About",
		Position = UDim2.fromOffset(12, 140),
		Size = UDim2.new(1, -24, 0, 40),
		TextSize = Theme.NOTE,
		TextColor3 = Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
		ZIndex = 2,
	})
	Kit.body(root, if opens then `Opens after {Info.title(opens)}` else STATUS[item.id](), {
		Name = "Status",
		Position = UDim2.fromOffset(10, 184),
		Size = UDim2.new(1, -20, 0, 26),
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

local function build(ctx: Screens.Ctx): Screens.Built
	local root = Kit.group(nil :: any, { Name = "Modes", Size = UDim2.fromScale(1, 1) })
	local function draw()
		root:ClearAllChildren()
		local shown: { { item: Unlocks.Item, opens: StageData.StageDef? } } = {}
		for _, id in ORDER do
			if Unlocks.isOpen(id) then
				table.insert(shown, { item = Unlocks.get(id) })
			end
		end
		-- Only the next one, so there is one thing to look forward to.
		for _, id in ORDER do
			local opens = Unlocks.opensAt(id)
			if opens then
				table.insert(shown, { item = Unlocks.get(id), opens = opens })
				break
			end
		end
		local rows = math.ceil(#shown / COLUMNS)
		local top = math.max(6, (ctx.size.Y - rows * (CARD.Y + GAP) + GAP) / 2 - 6)
		for i, it in shown do
			local row = (i - 1) // COLUMNS
			local inRow = math.min(COLUMNS, #shown - row * COLUMNS)
			local left = (ctx.size.X - inRow * (CARD.X + GAP) + GAP) / 2
			local tile = card(root, it.item, it.opens)
			tile.Position = UDim2.fromOffset(
				math.floor(left) + (i - 1) % COLUMNS * (CARD.X + GAP),
				math.floor(top) + row * (CARD.Y + GAP)
			)
			if i == 1 then
				Kit.focus(tile)
			end
		end
	end
	ctx.scope:add(
		Store.watch({ "story", "ftue", "waves", "trials", "heroStories", "arena", "raid", "event", "session" }, draw)
	)
	return {
		root = root,
		destroy = function()
			root:Destroy()
		end,
	}
end

return {
	title = "MODES",
	tone = "gold",
	backdrop = "FESTIVAL",
	build = build,
} :: Screens.Screen
