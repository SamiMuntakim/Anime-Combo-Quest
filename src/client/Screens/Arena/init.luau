--!strict
-- The Arena: your rank on the left, and rivals, your defence, past battles,
-- season rewards and the ranking on the right.
-- Params: tab.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Defence = require("@self/Defence")
local Grounds = require("@self/Grounds")
local Header = require("../App/Header")
local History = require("@self/History")
local Kit = require("../UI")
local Net = require("../App/Net")
local Path = require("@self/Path")
local Rank = require("@self/Rank")
local Ranking = require("@self/Ranking")
local Rivals = require("@self/Rivals")
local Router = require("../App/Router")
local Rules = require("@self/Rules")
local Scenes = require("../UI/Scenes")
local Screens = require("../Screens")
local Store = require("../App/Store")
local Text = require("../App/Text")

local Data = require(ReplicatedStorage.Shared.Data.Arena)

local LEFT = 12
local RIGHT = LEFT + Rank.WIDTH + 12
local WIDE = 672

local function seasonPlate(root: Frame, season: Data.SeasonDef, tone: string)
	local plate = Kit.plate(root, {
		Name = "SeasonName",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -72, 0, 8),
		width = 390,
		height = 48,
		tone = tone,
		text = "",
		ZIndex = 5,
	})
	Kit.heading(plate, string.upper(season.name), {
		Name = "Name",
		Position = UDim2.fromOffset(30, 3),
		Size = UDim2.new(1, -60, 0, 24),
		fit = true,
	})
	Kit.countdown(plate, {
		Name = "Ends",
		Position = UDim2.fromOffset(30, 26),
		Size = UDim2.new(1, -60, 0, 16),
		endsAt = season.endsAt,
		now = Store.now,
		prefix = "Rewards in ",
		onDone = Router.home,
		fit = true,
	})
end

local function build(ctx: Screens.Ctx): Screens.Built
	local root = Kit.group(nil :: any, { Name = "Arena", Size = UDim2.fromScale(1, 1) })
	local season = Data.season(Store.now())
	Grounds.new(root, season.tint, ctx.scope)
	Header.new(root, { title = "ARENA", tone = "red", wallet = {} }, ctx.scope, Router.back)
	seasonPlate(root, season, Scenes.tone(season.tint))
	Kit.iconButton(root, "INFO", {
		Name = "Rules",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 8),
		ZIndex = 5,
		onPress = Rules.open,
	})

	local rank = Kit.group(root, {
		Name = "Mine",
		Position = UDim2.fromOffset(LEFT, 72),
		Size = UDim2.fromOffset(Rank.WIDTH, 456),
		ZIndex = 3,
	})
	local page = Kit.group(root, {
		Name = "Page",
		Position = UDim2.fromOffset(RIGHT, 122),
		Size = UDim2.fromOffset(WIDE, 408),
		ZIndex = 3,
	})

	local params = ctx.params
	params.tab = params.tab or "rivals"
	local tabs: Kit.Tabs
	local seen: any = nil -- the rivals that were on screen last
	local drawn = "" -- the tab on the page
	local finding, trouble = false, nil :: string?
	local draw: () -> ()

	-- Asks for three rivals when there are none.
	local function find()
		if finding then
			return
		end
		finding, trouble = true, nil
		local result = Net.request("Arena.find")
		finding = false
		if not result.ok then
			trouble = result.err
			if not ctx.scope.closed and params.tab == "rivals" then
				draw()
			end
		end
	end

	local function rivals()
		local arena = Store.profile.arena
		if arena.battle or #arena.opponents > 0 then
			local key = if arena.opponents[1] then arena.opponents[1].name .. arena.opponents[2].name else nil
			Rivals.draw(page, key ~= seen)
			seen = key
			return
		end
		local wait = Kit.panel(page, { Name = "Finding", Size = UDim2.fromOffset(WIDE, 406) })
		if trouble then
			Kit.empty(wait, {
				icon = "ARENA",
				title = "NO RIVALS RIGHT NOW",
				text = Text.error(trouble),
				button = "TRY AGAIN",
				onPress = function()
					trouble = nil
					draw()
				end,
			})
			return
		end
		Kit.loading(wait, { text = "FINDING RIVALS" })
		task.spawn(find)
	end

	local function show(tab: string)
		params.tab = tab
		tabs.select(tab)
		draw()
	end

	function draw()
		local tab = params.tab
		local arena = Store.profile.arena
		tabs.setReady("history", arena.unseen > 0 and tab ~= "history")
		Rank.draw(rank, function()
			task.defer(draw)
		end)
		if tab == "ranking" and drawn == tab then
			return -- nothing on it changes with the profile
		end
		drawn = tab
		page:ClearAllChildren()
		if tab == "rivals" then
			rivals()
		elseif tab == "defence" then
			Defence.draw(page)
		elseif tab == "history" then
			History.draw(page, function()
				show("rivals")
			end)
			if arena.unseen > 0 then
				task.spawn(Net.request, "Arena.seen", {})
			end
		elseif tab == "rewards" then
			Path.draw(page)
		else
			Ranking.draw(page)
		end
	end

	tabs = Kit.tabs(root, {
		Position = UDim2.fromOffset(RIGHT, 74),
		tabWidth = 146,
		height = 40,
		ZIndex = 3,
		selected = params.tab,
		tabs = {
			{ id = "rivals", text = "RIVALS" },
			{ id = "defence", text = "DEFENCE" },
			{ id = "history", text = "HISTORY" },
			{ id = "rewards", text = "REWARDS" },
			{ id = "ranking", text = "RANKING" },
		},
		onSelect = show,
	})
	ctx.scope:add(Store.watch({ "arena", "teams", "roster", "counters", "session" }, draw))
	return {
		root = root,
		destroy = function()
			root:Destroy()
		end,
	}
end

return {
	title = "ARENA",
	tone = "red",
	backdrop = "FESTIVAL",
	header = false, -- it shows the season there instead of a wallet
	build = build,
} :: Screens.Screen
