--!strict
-- The buttons around the plaza. Below: say something, the three big menus and
-- PLAY. On the left what is waiting for the player, on the right what else there is
-- to do. PLAY opens Story and the other modes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Emotes = require("./Emotes")
local Guide = require("../../App/Guide")
local Kit = require("../../UI")
local Ready = require("../../App/Ready")
local Router = require("../../App/Router")
local Screens = require("../../Screens")
local Store = require("../../App/Store")
local Unlocks = require("../../App/Unlocks")

local PlazaData = require(ReplicatedStorage.Shared.Data.Plaza)

local Theme = Kit.Theme

type Destination = { id: string, text: string, icon: string, tone: string? }

local MAIN: { Destination } = {
	{ id = "Heroes", text = "HEROES", icon = "TEAM", tone = "blue" },
	{ id = "Summon", text = "SUMMON", icon = "SUMMON", tone = "pink" },
	{ id = "Shop", text = "SHOP", icon = "SHOP", tone = "violet" },
}
local LEFT: { Destination } = {
	{ id = "Quests", text = "Quests", icon = "QUESTS" },
	{ id = "CheckIn", text = "Check-in", icon = "CALENDAR" },
	{ id = "Inbox", text = "Inbox", icon = "INBOX" },
	{ id = "Leaders", text = "Best", icon = "TROPHY" },
	{ id = "Settings", text = "Settings", icon = "SETTINGS" },
}
local RIGHT: { Destination } = {
	{ id = "Event", text = "Event", icon = "EVENT" },
	{ id = "Season", text = "Season", icon = "SEASON" },
	{ id = "Raid", text = "Raids", icon = "RAID" },
	{ id = "Pets", text = "Pets", icon = "PETS" },
	{ id = "Auction", text = "Auction", icon = "AUCTION" },
}

-- What can change which buttons there are, or their red dots.
local WATCH = {
	"arena",
	"auction",
	"checkIn",
	"codex",
	"commerce",
	"counters",
	"event",
	"ftue",
	"hub",
	"pets",
	"raid",
	"roster",
	"season",
	"session",
	"story",
	"wallet",
	"waves",
}

local PLAY = { x = 624, y = 440, w = 328, h = 92 }
local BIG = Vector2.new(160, 66)
local BIG_GAP = 10 -- between two slanted buttons, measured level
local TILE = Vector2.new(74, 56)
local TILE_GAP = 6 -- five of them end above PLAY and above the smile
local ROWS = 5 -- tiles above each other before a second column starts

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

-- Put the NEW tag on the shortcut if there is one, otherwise on PLAY.
local function isNew(screen: string): boolean
	local news = Unlocks.news()
	if not news then
		return false
	end
	for _, item in RIGHT do
		if item.id == news.screen then
			return screen == item.id
		end
	end
	return screen == "Modes"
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
				note = "Story & game modes",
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
			local button = Kit.hero(panel, {
				Name = item.id,
				Position = UDim2.fromOffset(PLAY.x - (#open - i + 1) * pitch, PLAY.y + PLAY.h - BIG.Y),
				Size = UDim2.fromOffset(BIG.X, BIG.Y),
				tone = item.tone,
				text = item.text,
				textSize = Theme.SMALL,
				icon = item.icon,
				iconSize = 32,
				ready = Ready.check(if item.id == "Heroes" then "Units" else item.id),
				onPress = function()
					if item.id ~= "Heroes" then
						Router.open(item.id)
						return
					end
					local step = Guide.step()
					local target = if step then step.target else nil
					Router.open(
						if target == "Home.Units"
							then "Units"
							elseif target == "Home.Team" then "Team"
							else Router.heroTab()
					)
				end,
			})
			if item.id == "Heroes" then
				Kit.anchor("Home.Team", button.root)
				Kit.anchor("Home.Units", button.root)
			else
				Kit.anchor("Home." .. item.id, button.root)
			end
		end
	end
	scope:add(
		Store.watch(
			{ "story", "ftue", "wallet", "roster", "teams", "session", "arena", "codex", "event", "raid" },
			draw
		)
	)
end

-- A column of small buttons at one edge; what doesn't fit starts another.
local function tiles(root: Frame, scope: Kit.Scope, name: string, list: { Destination }, x: number, y: number)
	local panel = Kit.group(root, { Name = name, Size = UDim2.fromScale(1, 1), ZIndex = 6 })
	local inwards = if x < 480 then 1 else -1
	local function draw()
		panel:ClearAllChildren()
		for i, item in openList(list) do
			local unlocked = Screens.canOpen(item.id)
			local column, row = (i - 1) // ROWS, (i - 1) % ROWS
			local button = Kit.button(panel, {
				Name = item.id,
				Position = UDim2.fromOffset(x + column * inwards * (TILE.X + TILE_GAP), y + row * (TILE.Y + TILE_GAP)),
				Size = UDim2.fromOffset(TILE.X, TILE.Y),
				kind = "quiet",
				enabled = unlocked,
				onDenied = function()
					Kit.toast(Screens.lockHint(item.id), "info")
				end,
				ready = unlocked and Ready.check(item.id),
				onPress = function()
					Router.open(item.id)
				end,
			})
			Kit.icon(button.face, item.icon, {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0),
				ImageTransparency = if unlocked then 0 else 0.45,
			})
			Kit.body(button.face, item.text, {
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.fromScale(0.5, 1),
				Size = UDim2.new(1, -6, 0, 18),
				TextSize = Theme.NOTE,
				TextColor3 = if unlocked then Theme.TEXT else Theme.MUTED,
				TextXAlignment = Enum.TextXAlignment.Center,
				fit = true,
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
					AnchorPoint = Vector2.new(0.5, 0),
					Position = UDim2.new(0.5, 0, 0, -18), -- above the picture
					ZIndex = 9,
				})
			end
			Kit.anchor("Home." .. item.id, button.root)
		end
	end
	scope:add(Store.watch(WATCH, draw))
end

-- A smile that opens the pictures to say. Also keys 1 to 6.
local function emotes(root: Frame, scope: Kit.Scope, say: (string) -> ())
	local tray = Kit.panel(root, {
		Name = "Emotes",
		Position = UDim2.fromOffset(12 + TILE.X + 8, 400), -- beside the column, above the big menus
		Size = UDim2.fromOffset(#PlazaData.EMOTES * 54 + 14, 60),
		ZIndex = 8,
	})
	tray.Visible = false
	for i, id in PlazaData.EMOTES do
		local button = Kit.button(tray, {
			Name = id,
			Position = UDim2.fromOffset(8 + (i - 1) * 54, 6),
			Size = UDim2.fromOffset(50, 48),
			kind = "quiet",
			onPress = function()
				tray.Visible = false
				say(id)
			end,
		})
		Emotes.show(button.face, id, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
		})
	end
	Kit.iconButton(root, "SMILE", {
		Name = "Say",
		Position = UDim2.fromOffset(12, 474),
		Size = UDim2.fromOffset(56, 58),
		ZIndex = 8,
		onPress = function()
			tray.Visible = not tray.Visible
		end,
	})
	local input = game:GetService("UserInputService")
	local keys = { "One", "Two", "Three", "Four", "Five", "Six" }
	scope:add(input.InputBegan:Connect(function(key, processed)
		for i, name in keys do
			if not processed and key.KeyCode == (Enum.KeyCode :: any)[name] then
				say(PlazaData.EMOTES[i])
			end
		end
	end))
end

-- `left` and `right` are as big as the canvas, each at its edge of the screen.
function Hud.build(left: Frame, right: Frame, scope: Kit.Scope, say: (string) -> ())
	tiles(left, scope, "Small", LEFT, 12, 146)
	tiles(right, scope, "Modes", RIGHT, 960 - 12 - TILE.X, 122)
	mainButtons(right, scope)
	if Store.flag("HUB") then
		emotes(left, scope, say)
	end
end

return Hud
