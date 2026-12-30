--!strict
-- The buttons around the plaza, as few as possible so that the town stays visible.
-- Below the three big menus and PLAY, with Story and the other modes. On the left what
-- is waiting for the player and the pictures to say, on the right Settings and the Menu
-- with everything else.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Emotes = require("./Emotes")
local Guide = require("../../App/Guide")
local Kit = require("../../UI")
local Menu = require("./Menu")
local Ready = require("../../App/Ready")
local Router = require("../../App/Router")
local Screens = require("../../Screens")
local Store = require("../../App/Store")
local Unlocks = require("../../App/Unlocks")

local PlazaData = require(ReplicatedStorage.Shared.Data.Plaza)

local Theme = Kit.Theme

type Label = { id: string, text: string }
type Destination = Label & { icon: string }

local MAIN: { Destination } = {
	{ id = "Heroes", text = "HEROES", icon = "TEAM" },
	{ id = "Summon", text = "SUMMON", icon = "SUMMON" },
	{ id = "Shop", text = "SHOP", icon = "SHOP" },
}
local LEFT: { Destination } = {
	{ id = "Quests", text = "Quests", icon = "QUESTS" },
	{ id = "Inbox", text = "Inbox", icon = "INBOX" },
	{ id = "Auction", text = "Auction", icon = "AUCTION" },
	{ id = "CheckIn", text = "Check-in", icon = "CALENDAR" }, -- only while a gift waits; also in the Menu
}
local HERO_SCREENS = { "Units", "Pets" } -- behind HEROES, with a dot of their own

-- What can change the small buttons, or their red dots.
local WATCH = table.clone(Menu.WATCH)
table.insert(WATCH, "auction")
table.insert(WATCH, "event")

local KEYS = { "One", "Two", "Three", "Four", "Five", "Six" }
local PLAY = { x = 624, y = 440, w = 328, h = 92 }
local BIG = Vector2.new(160, 66)
local BIG_GAP = 10 -- between two slanted buttons, measured level
local TILE = Vector2.new(74, 56)
local TILE_GAP = 8

local Hud = {}

local function openList(list: { Destination }): { Destination }
	local open = {}
	for _, item in list do
		if Screens.visible(if item.id == "Heroes" then Router.heroTab() else item.id) then
			table.insert(open, item)
		end
	end
	return open
end

-- Something new is behind the Menu button, HEROES or Auction, or else behind PLAY.
local function isNew(where: string): boolean
	local news = Unlocks.news()
	return news ~= nil
		and where
			== (if Menu.has(news.screen)
				then "Menu"
				elseif news.screen == "Pets" then "Heroes"
				elseif news.screen == "Auction" then "Auction"
				else "Modes")
end

local function heroesReady(): boolean
	for _, id in HERO_SCREENS do
		if Screens.canOpen(id) and Ready.check(id) then
			return true
		end
	end
	return false
end

local function mainButtons(root: Frame, scope: Kit.Scope)
	local panel = Kit.group(root, { Name = "Main", Size = UDim2.fromScale(1, 1), ZIndex = 6 })
	local function draw()
		panel:ClearAllChildren()
		if Screens.canOpen("Modes") then
			local play = Kit.hero(panel, {
				Name = "Play",
				Position = UDim2.fromOffset(PLAY.x, PLAY.y),
				Size = UDim2.fromOffset(PLAY.w, PLAY.h),
				text = "PLAY",
				textSize = Theme.TITLE,
				icon = "PLAY",
				iconSize = 48,
				kind = "primary",
				ready = Ready.check("Modes"),
				onPress = function()
					Router.open("Modes")
				end,
			})
			if isNew("Modes") then
				Kit.pill(play.root, {
					Name = "New",
					tone = "pink",
					text = "NEW",
					Position = UDim2.fromOffset(42, -10),
					ZIndex = 9,
				})
			end
			Kit.anchor("Home.Stages", play.root)
		end
		-- They lean against PLAY, so every edge follows one slant.
		local open = openList(MAIN)
		local pitch = BIG.X - BIG.Y / 2 + BIG_GAP
		for i, item in open do
			local screen = if item.id == "Heroes" then Router.heroTab() else item.id
			local unlocked = Screens.canOpen(screen)
			local button = Kit.hero(panel, {
				Name = item.id,
				Position = UDim2.fromOffset(PLAY.x - (#open - i + 1) * pitch, PLAY.y + PLAY.h - BIG.Y),
				Size = UDim2.fromOffset(BIG.X, BIG.Y),
				kind = "quiet",
				text = item.text,
				textSize = Theme.SMALL,
				icon = if unlocked then item.icon else "LOCK",
				iconSize = 32,
				enabled = unlocked,
				onDenied = function()
					Kit.toast(Screens.lockHint(screen), "info")
				end,
				ready = if item.id == "Heroes" then heroesReady() else Ready.check(item.id),
				onPress = function()
					if item.id ~= "Heroes" then
						Router.open(item.id)
						return
					end
					local step, news = Guide.step(), Unlocks.news()
					local target = if step then step.target else nil
					if not step and news and isNew("Heroes") then
						Unlocks.open(news) -- straight to what wears the tag
						return
					end
					Router.open(
						if target == "Home.Units"
							then "Units"
							elseif target == "Home.Team" then "Team"
							else Router.heroTab()
					)
				end,
			})
			if item.id == "Heroes" then
				if isNew("Heroes") then
					Kit.pill(button.root, {
						Name = "New",
						tone = "pink",
						text = "NEW",
						Position = UDim2.fromOffset(26, -12),
						ZIndex = 9,
					})
				end
				Kit.anchor("Home.Team", button.root)
				Kit.anchor("Home.Units", button.root)
			else
				Kit.anchor("Home." .. item.id, button.root)
			end
		end
	end
	scope:add(
		Store.watch(
			{ "story", "ftue", "wallet", "roster", "teams", "session", "arena", "codex", "event", "raid", "pets" },
			draw
		)
	)
end

-- A small button with its name under the picture. The caller draws the picture.
local function blankTile(parent: Frame, item: Label, x: number, y: number, props: { [string]: any }): Kit.Button
	props.Name = item.id
	props.Position = UDim2.fromOffset(x, y)
	props.Size = UDim2.fromOffset(TILE.X, TILE.Y)
	props.kind = "quiet"
	local button = Kit.button(parent, props)
	Kit.body(button.face, item.text, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.new(1, -6, 0, 18),
		TextSize = Theme.NOTE,
		TextXAlignment = Enum.TextXAlignment.Center,
		fit = true,
	})
	return button
end

local function tile(parent: Frame, item: Destination, x: number, y: number, props: { [string]: any }): Kit.Button
	local button = blankTile(parent, item, x, y, props)
	Kit.icon(button.face, item.icon, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
	})
	return button
end

local function waiting(root: Frame, scope: Kit.Scope)
	local panel = Kit.group(root, { Name = "Small", Size = UDim2.fromScale(1, 1), ZIndex = 6 })
	scope:add(Store.watch(WATCH, function()
		panel:ClearAllChildren()
		for i, item in openList(LEFT) do
			local unlocked = Screens.canOpen(item.id)
			if item.id == "CheckIn" and not (unlocked and Ready.check("CheckIn")) then
				continue
			end
			local button = tile(panel, item, 12, 146 + (i - 1) * (TILE.Y + TILE_GAP), {
				enabled = unlocked,
				onDenied = function()
					Kit.toast(Screens.lockHint(item.id), "info")
				end,
				ready = unlocked and Ready.check(item.id),
				onPress = function()
					Router.open(item.id)
				end,
			})
			if not unlocked then
				Kit.icon(
					button.root,
					"LOCK",
					{ Size = UDim2.fromOffset(23, 23), Position = UDim2.new(1, -24, 0, 1), ZIndex = 9 }
				)
			elseif isNew(item.id) then
				Kit.pill(button.root, {
					Name = "New",
					tone = "pink",
					text = "NEW",
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.new(1, -8, 0.5, 0), -- beside it: other buttons are above and below
					ZIndex = 9,
				})
			end
			Kit.anchor("Home." .. item.id, button.root)
		end
	end))
end

-- The pictures to say, in the bottom corner and level with PLAY.
local function emotes(root: Frame, say: (string) -> ())
	local panel = Kit.group(root, { Name = "Say", Size = UDim2.fromScale(1, 1), ZIndex = 6 })
	local button = blankTile(panel, { id = "Emotes", text = "Emotes" }, 12, PLAY.y + PLAY.h - TILE.Y, {
		onPress = function()
			Emotes.open(say)
		end,
	})
	Emotes.show(button.face, "SMILE", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
	})
end

local function menu(root: Frame, scope: Kit.Scope)
	local panel = Kit.group(root, { Name = "Corner", Size = UDim2.fromScale(1, 1), ZIndex = 6 })
	scope:add(Store.watch(WATCH, function()
		panel:ClearAllChildren()
		tile(panel, { id = "Settings", text = "Settings", icon = "SETTINGS" }, 960 - 12 - TILE.X * 2 - TILE_GAP, 68, {
			onPress = function()
				Router.open("Settings")
			end,
		})
		local item = { id = "Menu", text = "Menu", icon = "MODES" }
		local button = tile(panel, item, 960 - 12 - TILE.X, 68, {
			ready = Menu.ready(),
			onPress = Menu.open,
		})
		if isNew("Menu") then
			Kit.pill(button.root, {
				Name = "New",
				tone = "pink",
				text = "NEW",
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 1, -4), -- below it: the currencies are above
				ZIndex = 9,
			})
		end
	end))
end

-- `left` and `right` are as big as the canvas, each at its edge of the screen.
function Hud.build(left: Frame, right: Frame, scope: Kit.Scope, say: (string) -> ())
	waiting(left, scope)
	mainButtons(right, scope)
	menu(right, scope)
	if not Store.flag("HUB") then
		return
	end
	emotes(left, say)
	scope:add(UserInputService.InputBegan:Connect(function(key, processed)
		for i, name in KEYS do
			if not processed and key.KeyCode == (Enum.KeyCode :: any)[name] then
				say(PlazaData.EMOTES[i])
			end
		end
	end))
end

return Hud
