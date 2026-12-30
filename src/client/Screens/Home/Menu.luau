--!strict
-- Behind the hub's Menu button: everything that isn't needed every time, and the
-- pictures to say.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Emotes = require("./Emotes")
local Kit = require("../../UI")
local Ready = require("../../App/Ready")
local Router = require("../../App/Router")
local Screens = require("../../Screens")
local Store = require("../../App/Store")
local Unlocks = require("../../App/Unlocks")

local PlazaData = require(ReplicatedStorage.Shared.Data.Plaza)

local Theme = Kit.Theme

local Menu = {}

local ITEMS = {
	{ id = "CheckIn", text = "Check-in", icon = "CALENDAR" },
	{ id = "Season", text = "Season", icon = "SEASON" },
	{ id = "Auction", text = "Auction", icon = "AUCTION" },
	{ id = "Leaders", text = "Top Players", icon = "TROPHY" },
	{ id = "Codes", text = "Codes", icon = "CODES" },
}

-- What can change the tiles, or their red dots.
Menu.WATCH = { "auction", "checkIn", "commerce", "counters", "ftue", "hub", "season", "session", "story", "wallet" }

local COLUMNS = 3
local TILE = Vector2.new(132, 92)
local GAP = 10
local SAY = 48

-- Is something in here waiting to be collected? A check-in gift has its own button on
-- the hub for as long as it waits.
function Menu.ready(): boolean
	for _, item in ITEMS do
		if item.id ~= "CheckIn" and Screens.canOpen(item.id) and Ready.check(item.id) then
			return true
		end
	end
	return false
end

-- Is this screen one of those in here?
function Menu.has(screen: string): boolean
	for _, item in ITEMS do
		if item.id == screen and Screens.visible(screen) then
			return true
		end
	end
	return false
end

function Menu.open(say: ((string) -> ())?)
	local shown = {}
	for _, item in ITEMS do
		if Screens.visible(item.id) then
			table.insert(shown, item)
		end
	end
	local wide = COLUMNS * (TILE.X + GAP) - GAP
	local tall = math.ceil(#shown / COLUMNS) * (TILE.Y + GAP) - GAP
	local window = Kit.window({
		title = "MENU",
		size = Vector2.new(wide + 40, tall + 88 + (if say then SAY + 18 else 0)),
	})
	local tiles = Kit.group(
		window.body,
		{ Name = "Menu", Position = UDim2.fromOffset(0, 4), Size = UDim2.fromOffset(wide, tall) }
	)
	local function draw()
		tiles:ClearAllChildren()
		local news = Unlocks.news()
		for i, item in shown do
			local unlocked = Screens.canOpen(item.id)
			local button = Kit.button(tiles, {
				Name = item.id,
				Position = UDim2.fromOffset((i - 1) % COLUMNS * (TILE.X + GAP), (i - 1) // COLUMNS * (TILE.Y + GAP)),
				Size = UDim2.fromOffset(TILE.X, TILE.Y),
				kind = "quiet",
				enabled = unlocked,
				onDenied = function()
					Kit.toast(Screens.lockHint(item.id), "info")
				end,
				ready = unlocked and Ready.check(item.id),
				onPress = function()
					window.close()
					Router.open(item.id)
				end,
			})
			Kit.icon(button.face, item.icon, {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 6),
				Size = UDim2.fromOffset(48, 48),
				ImageTransparency = if unlocked then 0 else 0.45,
			})
			Kit.body(button.face, item.text, {
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -4),
				Size = UDim2.new(1, -8, 0, 22),
				TextColor3 = if unlocked then Theme.TEXT else Theme.MUTED,
				TextXAlignment = Enum.TextXAlignment.Center,
				fit = true,
			})
			if Screens.resting(item.id) then
				Kit.pill(button.root, {
					Name = "Soon",
					tone = "quiet",
					text = "SOON",
					Position = UDim2.fromOffset(-4, -6),
					ZIndex = 9,
				})
			elseif not unlocked then
				Kit.icon(button.face, "LOCK", {
					Position = UDim2.new(1, -30, 0, 4),
					Size = UDim2.fromOffset(24, 24),
				})
			elseif news and news.screen == item.id then
				Kit.pill(button.root, {
					Name = "New",
					tone = "pink",
					text = "NEW",
					Position = UDim2.fromOffset(-4, -6),
					ZIndex = 9,
				})
			end
		end
	end
	window.scope:add(Store.watch(Menu.WATCH, draw))
	if not say then
		return
	end
	local row = Kit.group(window.body, {
		Name = "Emotes",
		Position = UDim2.fromOffset(0, tall + 22),
		Size = UDim2.fromOffset(wide, SAY),
	})
	local pitch = (wide + GAP) / #PlazaData.EMOTES
	for i, id in PlazaData.EMOTES do
		local button = Kit.button(row, {
			Name = id,
			Position = UDim2.fromOffset(math.floor((i - 1) * pitch), 0),
			Size = UDim2.fromOffset(math.floor(pitch) - GAP, SAY),
			kind = "quiet",
			onPress = function()
				window.close()
				say(id)
			end,
		})
		Emotes.show(button.face, id, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
		})
	end
end

return Menu
