--!strict
-- Which screen is showing. `open` goes forward, `back` closes the top window or
-- returns to the screen before. App/Shell gives it somewhere to draw.

local EarnGuide = require("./EarnGuide")
local Header = require("./Header")
local Kit = require("../UI")
local Overlay = require("../UI/Overlay")
local Props = require("../UI/Props")
local Scope = require("../UI/Scope")
local Screens = require("../Screens")
local Signal = require("./Signal")
local Sprites = require("../Battle/Sprites")
local TitleFont = require("../UI/TitleFont")

local Router = {}

Router.changed = Signal.new() -- fires (id, params) after a screen is up

type Entry = { id: string, params: { [string]: any }, tabs: { [string]: { [string]: any } }? } -- `tabs`: params of the other hero tabs
type Live = { entry: Entry, built: Screens.Built, scope: Scope.Scope, frame: Frame }

local CANVAS = Kit.Theme.CANVAS
local HEADER = 64

local layer: Frame? = nil
local history: { Entry } = {}
local live: Live? = nil
local HERO_TABS: { [string]: boolean } = { Team = true, Units = true, Pets = true } -- one screen to the player
local lastHeroTab = "Team"

function Router.heroTab(): string
	return if Screens.canOpen(lastHeroTab) then lastHeroTab else "Team"
end

function Router.setLayer(frame: Frame)
	layer = frame
	table.clear(history)
	live = nil
	lastHeroTab = "Team"
end

local function close()
	local old = live
	live = nil
	if old then
		Props.call(old.built.onClose)
		old.scope:clean()
		old.built.destroy()
		old.frame:Destroy()
		-- Nothing of the old screen is left and nothing of the next is there yet.
		local gui = (layer :: Frame):FindFirstAncestorWhichIsA("ScreenGui")
		if gui then
			Sprites.sweep(gui)
		end
	end
end

-- Two leaning bars sweep across while the screen changes.
local function wipe(parent: Frame, forward: boolean)
	if Kit.Motion.reduced then
		return
	end
	local root = Kit.group(parent, { Name = "Wipe", Size = UDim2.fromScale(1, 1), ZIndex = 90 })
	for i, tone in { "snow", "blue" } do
		local bar = Instance.new("Frame")
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.BackgroundColor3 = Kit.Theme.tone(tone).base
		bar.BorderSizePixel = 0
		bar.Rotation = 26.6
		bar.Size = UDim2.fromOffset(if i == 1 then 90 else 300, 1100)
		bar.Parent = root
		local lead = if i == 1 then 230 else 0
		Kit.Motion.run(bar, "position", 0.3, "outQuad", function(a)
			local x = -420 + (CANVAS.X + 900) * a + lead
			bar.Position = UDim2.fromOffset(if forward then x else CANVAS.X - x, CANVAS.Y / 2)
			bar.BackgroundTransparency = math.max(0, a * 2 - 1)
		end)
	end
	task.delay(0.32, function()
		root:Destroy()
	end)
end

local function show(entry: Entry, forward: boolean, switchingTab: boolean?)
	local parent = assert(layer, "Router.setLayer has not been called") :: Frame
	Overlay.closeAll()
	local hadScreen = live ~= nil
	close()
	local screen = Screens.get(entry.id)
	TitleFont.on = entry.id ~= "Battle" -- fights keep the slim font
	local scope = Scope.new()
	local frame = Kit.group(parent, { Name = entry.id, Size = UDim2.fromScale(1, 1) })
	if screen.backdrop ~= "NONE" then
		Kit.backdrop(frame, screen.backdrop or "QUIET")
	end
	local top = 0
	if screen.header ~= false then
		top = HEADER
		if HERO_TABS[entry.id] then
			if entry.id ~= "Pets" then -- the hub has a button of its own for them
				lastHeroTab = entry.id
			end
			-- Keep the existing routes for deep links and guide events. A tab
			-- switch shares one history entry, with independent filters and selection.
			Header.new(frame, screen, scope, Router.back, entry.id, function(id)
				if not Screens.canOpen(id) then
					return
				end
				local kept = entry.tabs or {}
				kept[entry.id] = entry.params
				entry.tabs = kept
				entry.id, entry.params = id, kept[id] or {}
				show(entry, true, true)
			end)
		else
			Header.new(frame, screen, scope, Router.back)
		end
	end
	local size = Vector2.new(CANVAS.X, CANVAS.Y - top)
	local built = screen.build({ id = entry.id, params = entry.params, scope = scope, size = size })
	local body = Kit.group(frame, {
		Name = "Body",
		Position = UDim2.fromOffset(0, top),
		Size = UDim2.fromOffset(size.X, size.Y),
		ZIndex = 2,
	})
	built.root.Parent = body
	live = { entry = entry, built = built, scope = scope, frame = frame }
	if hadScreen and not switchingTab then
		wipe(parent, forward)
		Kit.Motion.slide(body, if forward then 60 else -60, 0, 0.26)
	end
	if built.onOpen then
		task.spawn(built.onOpen)
	end
	Router.changed:fire(entry.id, entry.params)
end

-- Goes to a screen. False (and nothing happens) if the player can't go there.
function Router.open(id: string, params: { [string]: any }?): boolean
	if not Screens.canOpen(id) then
		return false
	end
	if id == "Home" then
		table.clear(history) -- nothing to go back to from the hub
	end
	local entry: Entry = { id = id, params = params or {} }
	table.insert(history, entry)
	show(entry, true)
	return true
end

-- Like open, but back() skips the screen being left (a battle, a result).
function Router.replace(id: string, params: { [string]: any }?): boolean
	if not Screens.canOpen(id) then
		return false
	end
	table.remove(history)
	-- Stages, a battle, and on to Stages: back must not show the same screen twice.
	while #history > 0 and history[#history].id == id do
		table.remove(history)
	end
	return Router.open(id, params)
end

-- Like replace, and back() then leads to `under`, wherever the player came from.
function Router.replaceOver(
	id: string,
	params: { [string]: any }?,
	under: string,
	underParams: { [string]: any }?
): boolean
	if not Screens.canOpen(id) or not Screens.canOpen(under) then
		return Router.replace(id, params)
	end
	table.remove(history)
	-- It may be there already: not twice, or going round would make the way back longer.
	for i = #history, 1, -1 do
		if history[i].id == under then
			for _ = i, #history do
				table.remove(history)
			end
			break
		end
	end
	table.insert(history, { id = under, params = underParams or {} })
	return Router.open(id, params)
end

-- Closes the top window if there is one, else goes one screen back.
function Router.back()
	if Overlay.back() then
		return
	end
	if #history <= 1 then
		if live and live.entry.id ~= "Home" then
			Router.open("Home")
		end
		return
	end
	table.remove(history)
	-- What was open may have closed since: an event can end while you look.
	while #history > 0 and not Screens.canOpen(history[#history].id) do
		table.remove(history)
	end
	if #history == 0 then
		Router.open("Home")
	else
		show(history[#history], false)
	end
end

function Router.home()
	Router.open("Home")
end

function Router.current(): (string?, { [string]: any }?)
	if live then
		return live.entry.id, live.entry.params
	end
	return nil, nil
end

EarnGuide.router = Router

-- Opens a screen module as a window over the current one, `size` big. Going
-- back or tapping outside closes it.
function Router.modal(id: string, params: { [string]: any }?, size: Vector2?): boolean
	if not Screens.canOpen(id) then
		return false
	end
	local screen = Screens.get(id)
	local built = nil :: Screens.Built?
	local window = Kit.window({
		title = screen.title,
		size = size or Vector2.new(720, 460),
		onClose = function()
			local done = built
			if done then
				Props.call(done.onClose)
				done.destroy()
			end
		end,
	})
	local made = screen.build({ id = id, params = params or {}, scope = window.scope, size = window.size })
	made.root.Parent = window.body
	built = made
	if made.onOpen then
		task.spawn(made.onOpen)
	end
	return true
end

return Router
