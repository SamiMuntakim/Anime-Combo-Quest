--!strict
-- Hero Stories: every hero with how far their story is, and a page for each.
-- Params: hero (whose page; without it, the gallery).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../UI")
local Page = require("@self/Page")
local Router = require("../App/Router")
local Screens = require("../Screens")
local Store = require("../App/Store")

local Data = require(ReplicatedStorage.Shared.Data.HeroStories)
local HeroStories = require(ReplicatedStorage.Shared.Meta.Domains.HeroStories)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

local COLUMNS = 8
local CARD = Vector2.new(Kit.UNIT_SIZE.X, Kit.UNIT_SIZE.Y + 48)

local function drawCard(parent: Instance, hero: string): GuiObject
	local p = Store.profile
	local own = p.roster[hero]
	local won = HeroStories.won(p, hero)
	local root = Kit.group(parent, { Name = "Hero_" .. hero, Size = UDim2.fromOffset(CARD.X, CARD.Y) })
	Kit.unitTile(root, {
		Name = "Open",
		unitId = hero,
		level = if own then own.level else nil,
		skin = if own then own.skin else nil,
		onPress = function()
			Router.open("HeroStories", { hero = hero })
		end,
	})
	Kit.body(root, Units.byId[hero].name, {
		Name = "HeroName",
		Position = UDim2.fromOffset(0, Kit.UNIT_SIZE.Y),
		Size = UDim2.fromOffset(CARD.X, 20),
		TextSize = Theme.NOTE,
		TextColor3 = if won >= Data.EPISODES then Theme.GOLD else Theme.TEXT,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	for i = 1, Data.EPISODES do
		Kit.icon(root, if i <= won then "STAR" else "STAR_EMPTY", {
			Name = "Star" .. i,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromOffset(CARD.X / 2 + (i - 2) * 28, Kit.UNIT_SIZE.Y + 20),
			Size = UDim2.fromOffset(24, 24),
		})
	end
	return root
end

local function drawGallery(root: Frame)
	local finished = HeroStories.finished(Store.profile)
	-- The next episode of a hero the player has; one tap starts it.
	local upNext: Data.Episode? = nil
	for _, hero in Data.order do
		local episode = HeroStories.next(Store.profile, hero)
		if episode and (not upNext or Store.profile.roster[hero]) then
			upNext = episode
			if Store.profile.roster[hero] then
				break
			end
		end
	end
	if upNext then
		local episode = upNext
		Kit.button(root, {
			Name = "PlayNext",
			Position = UDim2.fromOffset(16, 0),
			Size = UDim2.fromOffset(300, 42),
			kind = "primary",
			icon = "PLAY",
			iconSize = 24,
			text = `NEXT: {string.upper(Units.byId[episode.hero].name)} {episode.index}`,
			textSize = Theme.SMALL,
			onPress = function()
				Router.open("Battle", { stageId = HeroStories.stageId(episode) })
			end,
		})
	end
	Kit.body(root, "Everyone may play every first episode. Tap a hero!", {
		Name = "Welcome",
		Position = UDim2.fromOffset(330, 4),
		Size = UDim2.fromOffset(320, 32),
		TextSize = Theme.NOTE,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	Kit.bar(root, {
		Name = "Finished",
		Position = UDim2.fromOffset(660, 8),
		Size = UDim2.fromOffset(280, 24),
		value = finished,
		max = #Data.order,
		tone = if finished == #Data.order then "gold" else "green",
		text = `{finished} / {#Data.order} FINISHED`,
	})
	Kit.grid(root, {
		Position = UDim2.fromOffset(0, 40),
		Size = UDim2.new(1, 0, 1, -40),
		cell = CARD,
		gap = 6,
		columns = COLUMNS,
		items = Data.order,
		render = drawCard,
	})
end

local function build(ctx: Screens.Ctx): Screens.Built
	local root = Kit.group(nil :: any, { Name = "HeroStories", Size = UDim2.fromScale(1, 1) })
	local function draw()
		root:ClearAllChildren()
		local hero = ctx.params.hero
		if not Data.byId[hero or ""] then
			drawGallery(root)
			return
		end
		Page.draw(root, hero, function(by)
			local at = table.find(Data.order, hero) :: number
			ctx.params.hero = Data.order[(at - 1 + by) % #Data.order + 1]
			draw()
			Kit.Motion.slide(root, by * 24, 0, 0.12)
		end)
	end
	ctx.scope:add(Store.watch({ "heroStories", "roster", "session" }, draw))
	return {
		root = root,
		destroy = function()
			root:Destroy()
		end,
	}
end

return {
	title = "HERO STORIES",
	tone = "violet",
	backdrop = "STUDY",
	build = build,
} :: Screens.Screen
