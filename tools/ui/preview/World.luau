--!strict
-- A small fake Roblox client: the instance tree from default.project.json, the
-- services the client uses, `require`, and time that only moves when told to.
-- Each World is separate, so tests never see each other's state.

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local Api = require("../../roblox_check_lib")
local Instances = require("./Instances")
local Layout = require("./Layout")
local Signal = require("./Signal")
local TextLayout = require("./TextLayout")

type Timer = { at: number, order: number, run: () -> () }

export type Options = {
	device: Layout.Device,
	now: number, -- UTC seconds when the world starts
	-- Answers a RemoteFunction call. May fire Sync through `world.sync`.
	server: (world: any, name: string, args: any) -> any,
	studio: boolean?,
	-- Hears a RemoteEvent the client fires. May answer through `world:plaza`.
	heard: ((world: any, remote: string, ...any) -> ())?,
}

local World = {}
World.__index = World

local START = 100 -- os.clock() at the start; not 0, so "last played at 0" checks behave
-- Big generated data modules that never change: read once for all worlds.
local SHARED = "SpriteData/"
local sharedModules: { [string]: any } = {}
local compiled: { [string]: any } = {}

export type World = typeof(setmetatable(
	{} :: {
		options: Options,
		dirty: boolean,
		clock: number,
		timers: { Timer },
		timerCount: number,
		errors: { string },
		warnings: { string },
		game: any,
		gui: any, -- PlayerGui
		services: { [string]: any },
		modules: { [any]: { value: any } },
		loading: { [any]: boolean },
		environment: { [string]: any },
		sizes: { [any]: string }, -- last AbsoluteSize told to listeners
		layout: () -> (),
		spawn: (fn: any, ...any) -> (),
		syncs: number, -- Sync messages so far
		invoke: (name: string, args: any) -> any,
		heard: (remote: string, ...any) -> (),
	},
	World
))

local function resume(self: World, thread: thread, ...: any)
	local ok, err = coroutine.resume(thread, ...)
	if not ok then
		table.insert(self.errors, `{err}\n{debug.traceback(thread)}`)
	end
end

local function after(self: World, seconds: number, run: () -> ()): Timer
	self.timerCount += 1
	local timer = { at = self.clock + math.max(seconds, 0), order = self.timerCount, run = run }
	table.insert(self.timers, timer)
	return timer
end

local function toThread(fn: any): thread
	return if type(fn) == "thread" then fn else coroutine.create(fn)
end

local function taskLibrary(self: World)
	local cancelled: { [thread]: boolean } = setmetatable({}, { __mode = "k" }) :: any
	local lib = {}
	function lib.spawn(fn: any, ...: any): thread
		local thread = toThread(fn)
		resume(self, thread, ...)
		return thread
	end
	function lib.delay(seconds: number, fn: any, ...: any): thread
		local thread, args = toThread(fn), table.pack(...)
		after(self, seconds, function()
			if not cancelled[thread] then
				resume(self, thread, table.unpack(args, 1, args.n))
			end
		end)
		return thread
	end
	function lib.defer(fn: any, ...: any): thread
		return lib.delay(0, fn, ...)
	end
	function lib.wait(seconds: number?): number
		local thread, from = coroutine.running(), self.clock
		after(self, seconds or 0, function()
			if not cancelled[thread] then
				resume(self, thread, self.clock - from)
			end
		end)
		return coroutine.yield()
	end
	function lib.cancel(thread: thread)
		cancelled[thread] = true
		if coroutine.status(thread) == "suspended" then
			coroutine.close(thread)
		end
	end
	return lib
end

-- Everything is read before the client starts: Lune's file calls yield, and a
-- module may not.
local function prepare(path: string)
	if not compiled[path] then
		compiled[path] = luau.compile(fs.readFile(path), { optimizationLevel = 1, debugLevel = 1 })
	end
end
World.prepare = prepare

-- Builds the instance for a file or folder, the way Rojo does.
local function mount(self: World, path: string, name: string, parent: any): any
	if fs.isDir(path) then
		local class, init = "Folder", nil
		for file, kind in { ["init.luau"] = "ModuleScript", ["init.client.luau"] = "LocalScript" } do
			if fs.isFile(`{path}/{file}`) then
				class, init = kind, `{path}/{file}`
			end
		end
		local node = Instances.new(self :: any, class, parent)
		node.Name = name
		Instances.state(node).path = init
		if init then
			prepare(init)
		end
		local entries = fs.readDir(path)
		table.sort(entries)
		for _, entry in entries do
			local full = `{path}/{entry}`
			if fs.isDir(full) then
				mount(self, full, entry, node)
			elseif string.match(entry, "%.luau$") and not string.match(entry, "^init%.") then
				mount(self, full, (string.gsub(entry, "%.luau$", "")), node)
			end
		end
		return node
	end
	local node = Instances.new(self :: any, "ModuleScript", parent)
	node.Name = name
	Instances.state(node).path = path
	prepare(path)
	return node
end

-- "./X", "../X/Y" and "@self/X" from the script that asks.
local function resolve(from: any, path: string): any
	local at = from
	for i, part in string.split(path, "/") do
		if part == "@self" then
			at = from
		elseif part == "." then
			at = at.Parent
		elseif part == ".." then
			at = if i == 1 then at.Parent.Parent else at.Parent
		else
			local found = at:FindFirstChild(part)
			if not found then
				error(`{from:GetFullName()} requires "{path}", but {at:GetFullName()} has no {part}`, 3)
			end
			at = found
		end
	end
	return at
end

local function run(self: World, module: any): any
	local path = Instances.state(module).path
	assert(path, `{module:GetFullName()} has no code`)
	local environment = table.clone(self.environment)
	environment.script = module
	environment.require = function(target: any): any
		return self:require(if type(target) == "string" then resolve(module, target) else target)
	end
	local chunk = luau.load(compiled[path], { debugName = path, environment = environment, injectGlobals = true })
	return (chunk :: any)()
end

function World.require(self: World, module: any): any
	assert(Instances.is(module) and module:IsA("LuaSourceContainer"), "require needs a ModuleScript")
	if self.modules[module] then
		return self.modules[module].value
	end
	local path = Instances.state(module).path or ""
	if sharedModules[path] then
		return sharedModules[path]
	end
	if self.loading[module] then
		error(`{module:GetFullName()} is part of a require loop`, 2)
	end
	self.loading[module] = true
	local ok, result = pcall(run, self, module)
	self.loading[module] = nil
	if not ok then
		error(result, 0)
	end
	if string.find(path, SHARED, 1, true) then
		sharedModules[path] = result
	else
		self.modules[module] = { value = result }
	end
	return result
end

local function buildServices(self: World)
	local host = self :: any
	local game = Instances.new(host, "DataModel")
	self.game = game
	local function service(name: string, methods: { [string]: any }?): any
		local node = Instances.new(host, name)
		node.Name = name
		node.Parent = game
		for key, value in methods or {} do
			local problem = Api.problem(name, key)
			assert(not problem, problem) -- the fake may not offer more than Roblox does
			rawset(node, key, value)
		end
		self.services[name] = node
		return node
	end

	local replicated = service("ReplicatedStorage")
	mount(self, "src/shared", "Shared", replicated)
	local net = Instances.new(host, "Folder", replicated)
	net.Name = "Net"
	Instances.new(host, "RemoteFunction", net).Name = "Request"
	Instances.new(host, "RemoteEvent", net).Name = "Sync"
	Instances.new(host, "RemoteEvent", net).Name = "Plaza"
	Instances.new(host, "UnreliableRemoteEvent", net).Name = "PlazaMoves"

	service("RunService", {
		IsStudio = function()
			return self.options.studio ~= false
		end,
		RenderStepped = Signal.new(self.spawn),
		PreRender = Signal.new(self.spawn),
		Heartbeat = Signal.new(self.spawn),
	})
	service("SoundService")
	service("AssetService", {
		CreateEditableImage = function(_, options: any): any
			local size, most = options.Size, Api.LIMITS.image
			assert(math.min(size.X, size.Y) >= 1 and math.max(size.X, size.Y) <= most, `an image of {size} is too big`)
			assert(size.X % 1 == 0 and size.Y % 1 == 0, `an image of {size}`)
			local image = Instances.new(host, "EditableImage")
			Instances.state(image).pixels = {
				width = options.Size.X,
				height = options.Size.Y,
				data = buffer.create(options.Size.X * options.Size.Y * 4),
			}
			return image
		end,
	})
	service("UserInputService", {
		TouchEnabled = self.options.device.inset.left > 0,
		KeyboardEnabled = self.options.device.inset.left == 0,
		GamepadEnabled = false,
		MouseEnabled = self.options.device.inset.left == 0,
		PreferredInput = Instances.Enum.PreferredInput[if self.options.device.inset.left > 0
			then "Touch"
			else "KeyboardAndMouse"],
		InputBegan = Signal.new(self.spawn),
		InputEnded = Signal.new(self.spawn),
		InputChanged = Signal.new(self.spawn),
		LastInputTypeChanged = Signal.new(self.spawn),
		GetMouseLocation = function()
			return roblox.Vector2.new(0, 0)
		end,
		GetLastInputType = function()
			return Instances.Enum.UserInputType.MouseButton1
		end,
	})
	local bar = self.options.device.topbar
	service("GuiService", {
		TopbarInset = roblox.Rect.new(bar.x + bar.w, bar.y, self.options.device.w, bar.y + bar.h),
		GetGuiInset = function()
			return roblox.Vector2.new(0, bar.y + bar.h), roblox.Vector2.new(0, 0)
		end,
	})
	-- Products have no Roblox ids yet, so nothing asks for these unless a test does.
	service("MarketplaceService", {
		GetProductInfoAsync = function(): any
			error("no such product")
		end,
		PromptGamePassPurchaseFinished = Signal.new(self.spawn),
		PromptProductPurchaseFinished = Signal.new(self.spawn),
	})
	service("StarterGui", {
		SetCoreGuiEnabled = function() end,
		SetCore = function() end,
	})
	service("TextService", {
		GetTextSize = function(_, text: string, size: number, font: any): any
			local laid = TextLayout.lay(text, TextLayout.fontName(font), size, nil, false)
			return roblox.Vector2.new(laid.width, laid.height)
		end,
	})
	service("TextChatService", {
		WaitForChild = function(): any
			return Instances.new(host, "ChatWindowConfiguration")
		end,
	})
	service("HttpService", {
		GenerateGUID = function(): string
			self.timerCount += 1
			return `guid{self.timerCount}`
		end,
	})

	local players = service("Players")
	local player = Instances.new(host, "Player", players)
	player.Name = "PixelHero"
	rawset(player, "UserId", 1)
	rawset(player, "DisplayName", "PixelHero")
	rawset(players, "LocalPlayer", player)
	self.gui = Instances.new(host, "PlayerGui", player)
	local scripts = Instances.new(host, "PlayerScripts", player)
	mount(self, "src/client", "Client", scripts)

	rawset(game, "GetService", function(_, name: string): any
		return self.services[name] or error(`the preview has no {name} service; add it to World.luau`, 2)
	end)
	return game
end

function World.new(options: Options): World
	local self: World
	self = setmetatable({
		options = options,
		dirty = true,
		clock = START,
		timers = {},
		timerCount = 0,
		errors = {},
		warnings = {},
		game = nil :: any,
		gui = nil :: any,
		services = {},
		modules = {},
		loading = {},
		environment = {},
		sizes = {},
		syncs = 0,
		layout = function()
			self:relayout()
		end,
		spawn = function(fn: any, ...: any)
			resume(self, toThread(fn), ...)
		end,
		invoke = function(name: string, args: any): any
			local answer = options.server(self, name, args)
			Api.checkPlain(answer, name)
			return answer, self.syncs
		end,
		heard = function(remote: string, ...: any)
			if options.heard then
				options.heard(self, remote, ...)
			end
		end,
	}, World) :: any

	local game = buildServices(self)
	self.environment = {
		game = game,
		workspace = Instances.new(self :: any, "Workspace"),
		task = taskLibrary(self),
		Enum = Instances.Enum,
		Instance = {
			new = function(class: string, parent: any): any
				local known = Api.class(class)
				if not known or not known.creatable then
					error(`Unable to create an Instance of type "{class}"`, 2)
				end
				return Instances.new(self :: any, class, parent)
			end,
		},
		Content = {
			fromObject = function(object: any): any
				return { object = object, Object = object }
			end,
			fromUri = function(uri: string): any
				return { uri = uri }
			end,
			none = { uri = "" },
		},
		typeof = function(value: any): string
			return if Instances.is(value) then "Instance" else typeof(value)
		end,
		warn = function(...: any)
			local parts = {}
			for _, part in { ... } :: { any } do
				table.insert(parts, tostring(part))
			end
			table.insert(self.warnings, table.concat(parts, " "))
		end,
		os = {
			clock = function(): number
				return self.clock
			end,
			time = function(): number
				return math.floor(self:now())
			end,
			date = os.date,
		},
		-- Always the same seed, so pictures repeat.
		Random = {
			new = function(seed: number?): any
				local state = (seed or 1) % 2147483647
				local function roll(): number
					state = (state * 48271 + 11) % 2147483647
					return state / 2147483647
				end
				return {
					NextNumber = function(_: any, low: number?, high: number?): number
						return (low or 0) + roll() * ((high or 1) - (low or 0))
					end,
					NextInteger = function(_: any, low: number, high: number): number
						return low + math.floor(roll() * (high - low + 1))
					end,
				}
			end,
		},
		time = function(): number
			return self.clock
		end,
		tick = function(): number
			return self:now()
		end,
	}
	for _, name in
		{
			"Color3",
			"ColorSequence",
			"ColorSequenceKeypoint",
			"NumberRange",
			"NumberSequence",
			"NumberSequenceKeypoint",
			"Rect",
			"UDim",
			"UDim2",
			"Vector2",
			"Vector3",
			"CFrame",
			"Font",
		}
	do
		self.environment[name] = (roblox :: any)[name]
	end
	for _, name in { "ColorSequence", "NumberSequence" } do
		local real = (roblox :: any)[name]
		self.environment[name] = {
			new = function(first: any, ...: any): any
				if type(first) == "table" then
					local count = #first
					assert(count >= 2 and count <= 20, `{name} takes 2 to 20 keypoints, not {count}`)
					assert(first[1].Time == 0 and first[count].Time == 1, `{name} must run from 0 to 1`)
					for i = 2, count do
						assert(first[i].Time >= first[i - 1].Time, `{name} keypoints are out of order`)
					end
				end
				return real.new(first, ...)
			end,
		}
	end
	return self
end

function World.now(self: World): number
	return self.options.now + self.clock - START
end

function World.client(self: World): any
	return self.services.Players.LocalPlayer.PlayerScripts.Client
end

-- Runs the client's own entry script.
function World.boot(self: World)
	self.spawn(function()
		run(self, self:client())
	end)
	Signal.flush()
end

function World.sync(self: World, message: any)
	Api.checkPlain(message, "Sync")
	self.syncs += 1
	message.n = self.syncs
	Instances.fire(self.services.ReplicatedStorage.Net.Sync, "OnClientEvent", message)
end

-- A message on one of the two plaza events.
function World.plaza(self: World, remote: string, message: any)
	if type(message) ~= "buffer" then
		Api.checkPlain(message, remote)
	end
	Instances.fire(self.services.ReplicatedStorage.Net[remote], "OnClientEvent", message)
end

function World.relayout(self: World)
	self.dirty = false
	for _, gui in self.gui:GetChildren() do
		if gui:IsA("ScreenGui") then
			Layout.screen(gui, self.options.device)
		end
	end
	self.dirty = false
end

-- Tells listeners about sizes that changed since the last frame.
local function announceSizes(self: World)
	for _, node in self.gui:GetDescendants() do
		local s = Instances.state(node)
		if next(s.changed) and s.box then
			local b = s.box
			local key = `{b.x},{b.y},{b.w},{b.h},{b.contentW},{b.contentH},{b.textW}`
			if self.sizes[node] ~= key then
				self.sizes[node] = key
				for name in table.clone(s.changed) do
					if string.sub(name, 1, 8) == "Absolute" or name == "TextBounds" then
						Instances.fireChanged(node, name)
					end
				end
			end
		end
	end
end

-- Moves time forward one frame at a time.
function World.step(self: World, seconds: number, frame: number?)
	local dt = frame or 1 / 30
	local goal = self.clock + seconds
	Signal.flush() -- what the test did since the last step
	while self.clock < goal - 1e-9 do
		self.clock += dt
		table.sort(self.timers, function(a, b)
			return if a.at == b.at then a.order < b.order else a.at < b.at
		end)
		local due = {}
		while self.timers[1] and self.timers[1].at <= self.clock do
			table.insert(due, table.remove(self.timers, 1) :: Timer)
		end
		for _, timer in due do
			timer.run()
			Signal.flush()
		end
		for _, name in { "PreRender", "RenderStepped", "Heartbeat" } do
			rawget(self.services.RunService, name):Fire(dt)
			Signal.flush()
		end
		if self.dirty then
			self:relayout()
			announceSizes(self)
			Signal.flush()
		end
	end
end

return World
