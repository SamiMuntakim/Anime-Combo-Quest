--!strict
-- One running client with a player and a screen size. Tests drive it (click,
-- type, step) and ask what went wrong; render.luau takes its picture.

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local Collisions = require("./Collisions")
local Crowd = require("./Crowd")
local Html = require("./Html")
local Instances = require("./Instances")
local Layout = require("./Layout")
local Server = require("./Server")
local Shoot = require("./Shoot")
local States = require("./States")
local TextLayout = require("./TextLayout")
local World = require("./World")

local Page = {}
Page.__index = Page

Page.DEVICES = {
	desktop = {
		w = 960,
		h = 540,
		inset = { left = 0, top = 0, right = 0, bottom = 0 },
		topbar = { x = 8, y = 8, w = 40, h = 40 },
	},
	-- A notched phone held sideways, in points.
	phone = {
		w = 852,
		h = 393,
		inset = { left = 59, top = 0, right = 59, bottom = 21 },
		topbar = { x = 67, y = 8, w = 40, h = 40 },
	},
	-- A window as wide as on an ultrawide monitor.
	ultrawide = {
		w = 1508,
		h = 540,
		inset = { left = 0, top = 0, right = 0, bottom = 0 },
		topbar = { x = 8, y = 8, w = 68, h = 28 },
	},
	tablet = {
		w = 1024,
		h = 768,
		inset = { left = 0, top = 0, right = 0, bottom = 0 },
		topbar = { x = 8, y = 8, w = 40, h = 40 },
	},
} :: { [string]: Layout.Device }

-- Screens planned but not written yet, so the hub can be judged with every
-- button on it. Only mounted when asked for.
local STUBS = {
	"Arena",
	"Auction",
	"Battle",
	"CheckIn",
	"Codes",
	"Event",
	"Inbox",
	"Leaders",
	"Pets",
	"Quests",
	"Raid",
	"Season",
	"Settings",
	"Shop",
	"Stages",
	"Summon",
	"Team",
	"Units",
}

export type Options = {
	state: string?, -- see States; default midgame
	device: string?, -- default desktop
	now: number?, -- UTC seconds; default is the state's own date
	stubs: boolean?, -- pretend that every planned screen exists
	people: number?, -- others on the plaza; default none
	gallery: boolean?, -- add the kit gallery as a screen
	edit: ((state: States.State) -> ())?, -- change the player before the client starts
	serve: ((server: Server.Server) -> ())?, -- change the server before the client starts
	world: ((world: any) -> ())?, -- change Roblox's side before the client starts
}

export type Page = typeof(setmetatable(
	{} :: { world: World.World, server: Server.Server, device: Layout.Device, crowd: Crowd.Crowd },
	Page
))

local function addScreen(world: World.World, name: string, path: string)
	local folder = world:client():FindFirstChild("Screens")
	local module = Instances.new(world :: any, "ModuleScript", folder)
	module.Name = name
	Instances.state(module).path = path
	World.prepare(path)
end

-- Boots the client and waits until its first screen is up.
function Page.new(options: Options?): Page
	local opts: Options = options or {}
	local state = States.get(opts.state or "midgame", opts.now)
	if opts.edit then
		opts.edit(state)
	end
	local server = Server.new(state)
	if opts.serve then
		opts.serve(server)
	end
	local device = assert(Page.DEVICES[opts.device or "desktop"], `no device "{opts.device}"`)
	local crowd = Crowd.new(state, opts.people or 0)
	local world = World.new({
		device = device,
		now = state.now,
		server = function(from, name, args)
			return server:handle(from, name, args)
		end,
		heard = function(from, remote, ...)
			crowd:heard(from, remote, ...)
		end,
	})
	if opts.stubs then
		for _, name in STUBS do
			if not fs.isFile(`src/client/Screens/{name}.luau`) and not fs.isDir(`src/client/Screens/{name}`) then
				addScreen(world, name, "tools/ui/preview/StubScreen.luau")
			end
		end
	end
	if opts.gallery then
		addScreen(world, "Gallery", "tools/ui/preview/Gallery.luau")
	end
	if opts.world then
		opts.world(world)
	end
	world:boot()
	world:step(0.6)
	if #world.errors > 0 then
		error(`the client failed to start: {world.errors[1]}`, 0)
	end
	return setmetatable({ world = world, server = server, device = device, crowd = crowd }, Page)
end

-- A module of the client, as the running client sees it: page:module("App/Router").
function Page.module(self: Page, path: string): any
	local at = self.world:client()
	for part in string.gmatch(path, "[^/]+") do
		at = at:FindFirstChild(part) or error(`the client has no {path}`)
	end
	return self.world:require(at)
end

-- Runs code the way a client thread would, so it may yield.
function Page.run(self: Page, fn: () -> ())
	self.world.spawn(fn)
	self.world:step(0.1)
end

function Page.open(self: Page, id: string, params: any?): boolean
	local opened = false
	self:run(function()
		opened = self:module("App/Router").open(id, params)
	end)
	self.world:step(0.9)
	return opened
end

function Page.step(self: Page, seconds: number)
	self.world:step(seconds)
end

local function shown(node: any): boolean
	local at = node
	while at and not at:IsA("ScreenGui") do
		if not at.Visible then
			return false
		end
		at = at.Parent
	end
	return at ~= nil
end

-- The words of a label as a player reads them. Those with keywords in them (UI/Explained)
-- have colour tags, and line breaks of their own.
local function wordsOf(node: any): string
	if not node.RichText then
		return node.Text
	end
	local plain = string.gsub(string.gsub(node.Text, "<[^>]+>", ""), "%s+", " ")
	return (string.gsub(string.gsub(string.gsub(plain, "&lt;", "<"), "&gt;", ">"), "&amp;", "&"))
end

-- Everything on screen with this name ("Play"), path end ("Left.Back") or exact text, from the
-- bottom up. The kit shows words in capitals as "Normal Words" (UI/Casing), so ask for those in
-- capitals: "PLAY" is the word, and "Play" the button with that name.
local function isHeading(node: any): boolean
	local font = TextLayout.fontOf(node)
	return font == "Oswald" or font == "Silkscreen"
end

local function matches(self: Page, query: string): { any }
	local found = {}
	local words = string.gsub(query, "%s+", " ")
	local shouted = not string.find(query, "%l")
	local isName = string.find(query, "^%u%l+$") ~= nil
	for _, node in self.world.gui:GetDescendants() do
		if node:IsA("GuiObject") and shown(node) then
			local path = "." .. Instances.path(node)
			local byText = false
			if Layout.TEXT[node.ClassName] then
				local text = string.gsub(wordsOf(node), "%s+", " ")
				byText = if shouted
					then string.upper(text) == words
					elseif isName then text == words and not isHeading(node)
					else string.lower(text) == string.lower(words)
			end
			if byText or string.sub(path, -#query - 1) == "." .. query then
				table.insert(found, node)
			end
		end
	end
	return found
end

-- The topmost match, or nil.
function Page.find(self: Page, query: string): any
	local found = matches(self, query)
	return found[#found]
end

function Page.has(self: Page, query: string): boolean
	return self:find(query) ~= nil
end

-- Every line of text on screen, for tests that check wording.
function Page.texts(self: Page): { string }
	local out = {}
	for _, node in self.world.gui:GetDescendants() do
		if Layout.TEXT[node.ClassName] and shown(node) and node.Text ~= "" then
			table.insert(out, wordsOf(node))
		end
	end
	return out
end

local function centerOf(node: any): (number, number)
	local at, size = node.AbsolutePosition, node.AbsoluteSize
	return at.X + size.X / 2, at.Y + size.Y / 2
end

local function contains(node: any, x: number, y: number): boolean
	local at, size = node.AbsolutePosition, node.AbsoluteSize
	return x >= at.X and y >= at.Y and x < at.X + size.X and y < at.Y + size.Y
end

-- What a finger at this point would touch: the topmost button, or an Active
-- object that blocks it.
function Page.touch(self: Page, x: number, y: number): any
	local hit = nil
	local function walk(node: any)
		if node:IsA("GuiObject") then
			if not node.Visible then
				return
			end
			local inside = contains(node, x, y)
			if not inside and (node.ClipsDescendants or node:IsA("ScrollingFrame")) then
				return
			end
			if inside and (node:IsA("GuiButton") or node:IsA("TextBox") or node.Active) then
				hit = node
			end
		end
		local children = {}
		for i, child in node:GetChildren() do
			if child:IsA("GuiObject") then
				table.insert(children, { node = child, z = child.ZIndex, index = i })
			end
		end
		table.sort(children, function(a, b)
			return if a.z == b.z then a.index < b.index else a.z < b.z
		end)
		for _, entry in children do
			walk(entry.node)
		end
	end
	for _, gui in self.world.gui:GetChildren() do
		walk(gui)
	end
	return hit
end

local function input(x: number, y: number): any
	return {
		UserInputType = Instances.Enum.UserInputType.MouseButton1,
		KeyCode = "Unknown", -- never equal to a real key
		Position = roblox.Vector3.new(x, y, 0),
	}
end

-- Taps the middle of something, as a player would: if another button covers it,
-- that is an error. Text and icons stand for the button they are on. Of several
-- matches the topmost on a button counts: a title may say the same.
function Page.click(self: Page, query: string)
	local target = nil
	for _, node in matches(self, query) do
		local button = if node:IsA("GuiButton") then node else node:FindFirstAncestorWhichIsA("GuiButton")
		target = button or target or node
	end
	if not target then
		error(`nothing on screen called "{query}"`, 2)
	end
	local x, y = centerOf(target)
	local hit = self:touch(x, y)
	if not hit then
		error(`"{query}" is not a button, nor on one`, 2)
	elseif hit ~= target and not hit:IsDescendantOf(target) then
		error(`"{query}" is covered by {Instances.path(hit)}`, 2)
	end
	local press = input(x, y)
	local InputService = self.world.services.UserInputService
	Instances.fire(hit, "MouseEnter", x, y)
	Instances.fire(hit, "InputBegan", press)
	self.world:step(0.07)
	Instances.fire(hit, "InputEnded", press)
	InputService.InputEnded:Fire(press, true)
	if hit.Parent then
		Instances.fire(hit, "Activated", press, 1)
		Instances.fire(hit, "MouseLeave", x, y)
	end
	self.world:step(0.6)
end

-- Types into a text box and presses Enter.
function Page.type(self: Page, query: string, text: string)
	local box = self:find(query) or error(`nothing on screen called "{query}"`, 2)
	assert(box:IsA("TextBox"), `{query} is not a text box`)
	Instances.fire(box, "Focused")
	box.Text = text
	Instances.fire(box, "FocusLost", true)
	self.world:step(0.4)
end

-- Everything wrong with what is on screen now: errors, text that doesn't fit,
-- buttons off the canvas or too small to tap.
function Page.problems(self: Page): { string }
	local out = {}
	for _, err in self.world.errors do
		table.insert(out, `error: {err}`)
	end
	for _, warning in self.world.warnings do
		table.insert(out, `warning: {warning}`)
	end
	self.world:relayout()
	local canvas = self:find("App.Canvas")
	if not canvas then
		table.insert(out, "the app has no canvas")
		return out
	end
	local at, size = canvas.AbsolutePosition, canvas.AbsoluteSize
	local scale = size.X / 960
	-- The battle hangs its HUD from the edges of the screen instead of the canvas, and so do
	-- the hub and the bar at the top of the other screens.
	local safe = self.world.gui:FindFirstChild("AppSafeArea")
	local safeAt = (safe.AbsolutePosition - at) / scale
	local safeEnd = safeAt + safe.AbsoluteSize / scale
	for _, node in canvas:GetDescendants() do
		if not node:IsA("GuiObject") or not shown(node) then
			continue
		end
		local name = Instances.path(node)
		name = string.gsub(name, "^.*Canvas%.", "")
		local box = Instances.state(node).box :: Instances.Box
		if Layout.TEXT[node.ClassName] and Layout.textOf(node) ~= "" and node.TextTransparency < 1 then
			if (box.textW or 0) > box.w + 1.5 or (box.textH or 0) > box.h + 1.5 then
				table.insert(
					out,
					string.format(
						'text spills: %s "%s" needs %.0fx%.0f, has %.0fx%.0f',
						name,
						node.Text,
						(box.textW or 0) / scale,
						(box.textH or 0) / scale,
						box.w / scale,
						box.h / scale
					)
				)
			elseif (box.textSize or 0) / scale < 11.5 then
				table.insert(out, `text too small: {name} "{node.Text}" at {math.floor((box.textSize or 0) / scale)}`)
			end
		end
		if node:IsA("GuiButton") and node.Selectable then
			local inScroll = node:FindFirstAncestorWhichIsA("ScrollingFrame")
			local x, y = (box.x - at.X) / scale, (box.y - at.Y) / scale
			local w, h = box.w / scale, box.h / scale
			if w < 39.5 or h < 39.5 then
				table.insert(out, string.format("button too small: %s is %.0fx%.0f", name, w, h))
			end
			local left, top, right, bottom = 0, 0, 960, 540
			if node:FindFirstAncestor("Hud") then
				-- Its art pixels are rounded, which can cost a pixel or two.
				left, top, right, bottom = safeAt.X - 2, safeAt.Y - 2, safeEnd.X + 2, safeEnd.Y + 2
			elseif
				node:FindFirstAncestor("LeftEdge")
				or node:FindFirstAncestor("RightEdge")
				or node:FindFirstAncestor("Header")
				or node:FindFirstAncestor("Player")
				or node:FindFirstAncestor("GuideLayer") -- beside what it points at
			then
				left, right = safeAt.X, safeEnd.X
			end
			local wide = x < left - 0.5 or x + w > right + 0.5
			-- Tap areas on the fighters follow them, partly off the screen at times.
			local onFighter = node:FindFirstAncestor("Targets") ~= nil
			if not onFighter and (wide or (not inScroll and (y < top - 0.5 or y + h > bottom + 0.5))) then
				table.insert(
					out,
					string.format("button off the canvas: %s at %.0f,%.0f size %.0fx%.0f", name, x, y, w, h)
				)
			end
		end
	end
	return out
end

-- Buttons that touch and words that lie over each other; see Collisions.
function Page.collisions(self: Page): { string }
	self.world:relayout()
	local canvas = self:find("App.Canvas")
	return if canvas then Collisions.find(canvas) else { "the app has no canvas" }
end

function Page.html(self: Page): string
	self.world:relayout()
	return Html.page(self.world.gui, self.device)
end

-- Holds on to what is on screen now; call the result to write it as a PNG, which
-- yields. `density` 2 doubles the pixels.
function Page.capture(self: Page, path: string, density: number?): () -> ()
	local html = self:html()
	return function()
		Shoot(html, path .. ".html", path, self.device.w, self.device.h, density or 1)
		fs.removeFile(path .. ".html")
	end
end

function Page.shoot(self: Page, path: string, density: number?)
	self:capture(path, density)()
end

return Page
