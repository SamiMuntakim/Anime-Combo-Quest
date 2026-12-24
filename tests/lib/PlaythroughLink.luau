--!strict
-- The real client talking to the real server, on one clock that only moves when
-- told to. The client half is tools/ui/preview/World, the server half FakeServer;
-- this carries requests, Sync and plaza messages between them, each a little
-- late, as on the internet. Several players can be on one server.
--
-- `Link.problems` collects what must never happen: errors and warnings of either
-- side, and every request the server refused. A caller may look at `requests`.

local task = require("@lune/task")

local FakeServer = require("./FakeServer")
local Page = require("../../tools/ui/preview/Page")
local Table = require("../../src/shared/Meta/Table")
local World = require("../../tools/ui/preview/World")

local Link = {}
Link.__index = Link

local FRAME = 1 / 30
Link.FRAME = FRAME
Link.LATENCY = 0.06 -- seconds each way

export type Asked = { name: string, args: any, result: any, at: number }
type Timer = { at: number, order: number, run: () -> () }
type Post = { at: number, run: () -> () }

---------------------------------------------------------------------------
-- The server's clock
---------------------------------------------------------------------------

local function newTime(report: (string) -> ()): any
	local timers: { Timer } = {}
	local now, order = 0, 0

	local function resume(thread: thread, ...: any)
		if coroutine.status(thread) ~= "suspended" then
			return
		end
		local ok, err = coroutine.resume(thread, ...)
		if not ok then
			report(`{err}\n{debug.traceback(thread)}`)
		end
	end
	local function toThread(fn: any): thread
		return if type(fn) == "thread" then fn else coroutine.create(fn)
	end

	local time = {}
	function time.clock(): number
		return now
	end
	function time.delay(seconds: number, fn: any, ...: any): thread
		local thread, args = toThread(fn), table.pack(...)
		order += 1
		table.insert(timers, {
			at = now + math.max(seconds, 0),
			order = order,
			run = function()
				resume(thread, table.unpack(args, 1, args.n))
			end,
		})
		return thread
	end
	function time.spawn(fn: any, ...: any): thread
		local thread = toThread(fn)
		resume(thread, ...)
		return thread
	end
	function time.defer(fn: any, ...: any): thread
		return time.delay(0, fn, ...)
	end
	function time.wait(seconds: number?): number
		local from = now
		time.delay(seconds or 0, coroutine.running())
		coroutine.yield()
		return now - from
	end
	function time.advance(seconds: number)
		now += seconds
		local due: { Timer } = {}
		for i = #timers, 1, -1 do
			if timers[i].at <= now then
				table.insert(due, table.remove(timers, i) :: Timer)
			end
		end
		table.sort(due, function(a: Timer, b: Timer)
			return if a.at == b.at then a.order < b.order else a.at < b.at
		end)
		for _, timer in due do
			timer.run()
		end
	end
	function time.waiting(): number
		return #timers
	end
	return time
end

---------------------------------------------------------------------------

export type Options = {
	studio: boolean?, -- all flags on; default true. False is a public server
	now: number, -- UTC seconds
	cloud: any?, -- saves; default none
	overrides: { [string]: boolean }?, -- the live config's flags
	log: ((string) -> ())?,
}

export type Client = {
	player: any, -- the server's Player
	page: any, -- a preview Page: click, find, module, ...
	requests: { Asked },
	seen: { errors: number, warnings: number },
	post: { Post }, -- on the way to this client
	open: number, -- requests without an answer yet
	gone: boolean,
}

function Link.new(options: Options)
	local cloud = options.cloud or FakeServer.cloud()
	if options.overrides then
		local store = if options.studio == false then "LiveConfig" else "StudioLiveConfig"
		cloud.stores[store] = { config = { flags = table.clone(options.overrides) } }
	end
	local self = setmetatable({
		options = options,
		cloud = cloud,
		time = nil :: any,
		server = nil :: any,
		sessions = nil :: any,
		clients = {} :: { Client },
		problems = {} :: { string },
		told = {} :: { [string]: boolean },
		warned = 0,
		started = 0, -- the server clock's start, for `now`
		busy = false,
		skimming = false, -- between the first and last frame of a step
		frame = FRAME, -- seconds; longer is quicker to compute
	}, Link)
	self:boot(options.now)
	return self
end

export type Link = typeof(Link.new(nil :: any))

-- Each kind once: a broken thing that is drawn every frame would fill the report.
function Link.problem(self: Link, text: string)
	local key = string.gsub(string.match(text, "^[^\n]*") :: string, "%d+", "#")
	if self.told[key] then
		return
	end
	self.told[key] = true
	table.insert(self.problems, text)
	if self.options.log then
		self.options.log("PROBLEM " .. text)
	end
end

-- A new server on the same saves.
function Link.boot(self: Link, now: number)
	assert(#self.clients == 0, "someone is still playing")
	local time = newTime(function(err)
		self:problem(`server error: {err}`)
	end)
	time.step = function()
		self:step(FRAME)
	end
	self.time, self.started, self.warned = time, now, 0
	local server = FakeServer.new(self.cloud, {
		studio = self.options.studio ~= false,
		startAt = now,
		time = time,
	})
	self.server = server
	-- The real one yields while it reads its config.
	local up = false
	time.spawn(function()
		server.boot()
		up = true
	end)
	for _ = 1, 600 do
		if up then
			break
		end
		self:step(FRAME)
		task.wait() -- Lune loads files on its own scheduler
	end
	assert(up, `the server didn't start: {table.concat(self.problems, "\n")}`)
	self.sessions = server.require("Services/SessionService")
end

function Link.now(self: Link): number
	return self.started + self.time.clock()
end

---------------------------------------------------------------------------
-- Clients
---------------------------------------------------------------------------

local function collect(self: Link, client: Client)
	local at = self.time.clock() + Link.LATENCY
	local world = client.page.world
	for _, message in client.player.messages do
		table.insert(client.post, {
			at = at,
			run = function()
				world:sync(message)
			end,
		})
	end
	table.clear(client.player.messages)
	for _, message in client.player.plaza do
		table.insert(client.post, {
			at = at,
			run = function()
				world:plaza(if type(message) == "buffer" then "PlazaMoves" else "Plaza", message)
			end,
		})
	end
	table.clear(client.player.plaza)
end

-- What only a real network would refuse.
local function checkSendable(value: any, path: string)
	if type(value) == "table" then
		local strings, count = 0, 0
		for key, item in value do
			count += 1
			strings += if type(key) == "string" then 1 else 0
			checkSendable(item, `{path}.{tostring(key)}`)
		end
		assert(strings == count or (strings == 0 and #value == count), `{path} mixes keys or has gaps`)
	else
		assert(type(value) ~= "function" and type(value) ~= "userdata", `{path} is a {type(value)}`)
	end
end

-- Joins and starts the client. Steps until its first screen is up.
function Link.join(self: Link, userId: number, device: string?): Client
	local player = self.server.join(userId)
	local client: Client
	local function handle(_: any, name: string, args: any): any
		checkSendable(args, name)
		local asked: Asked = { name = name, args = Table.clone(args), result = nil, at = self:now() }
		table.insert(client.requests, asked)
		client.open += 1
		self.time.wait(Link.LATENCY)
		local result = self.server.request(player, name, args)
		collect(self, client)
		-- Through the same queue as Sync, which Roblox delivers in order.
		local thread = coroutine.running()
		table.insert(client.post, {
			at = self.time.clock() + Link.LATENCY,
			run = function()
				client.page.world.spawn(thread)
			end,
		})
		coroutine.yield()
		asked.result = result
		client.open -= 1
		return Table.clone(result)
	end
	local world = World.new({
		device = Page.DEVICES[device or "desktop"],
		now = self:now(),
		studio = self.options.studio ~= false,
		server = handle,
		heard = function(_, remote, ...)
			local args = table.pack(...)
			self.time.delay(Link.LATENCY, function()
				if not client.gone then
					self.server.fire(player, remote, table.unpack(args, 1, args.n))
				end
			end)
		end,
	})
	rawset(world.services.Players.LocalPlayer, "UserId", userId)
	client = {
		player = player,
		page = setmetatable({ world = world, device = Page.DEVICES[device or "desktop"] }, Page) :: any,
		requests = {},
		seen = { errors = 0, warnings = 0 },
		post = {},
		open = 0,
		gone = false,
	}
	table.insert(self.clients, client)
	-- Every step of the page moves the whole link.
	local alone = world.step
	rawset(world :: any, "step", function(_: any, seconds: number, frame: number?)
		self:step(seconds, frame)
	end)
	rawset(world :: any, "alone", alone)
	-- Placing everything is most of the work. In the middle of a step only code that
	-- asks for a position needs it.
	local place = world.relayout
	rawset(world :: any, "layout", function()
		place(world)
	end)
	rawset(world :: any, "relayout", function()
		if not self.skimming then
			place(world)
		end
	end)
	world:boot()
	for _ = 1, 40 do
		self:step(0.5)
		local Router = client.page:module("App/Router")
		if Router.current() or #world.errors > 0 then
			break
		end
	end
	return client
end

-- Closes the game: nothing the client still wanted to say arrives.
function Link.leave(self: Link, client: Client)
	client.gone = true
	table.remove(self.clients, table.find(self.clients, client))
	self.server.leave(client.player)
end

-- Until the save of someone who left is written and unlocked.
function Link.saved(self: Link, userId: number)
	local store = if self.options.studio ~= false then "StudioProfiles" else "Profiles"
	for _ = 1, 600 do
		local entry = (self.cloud.stores[store] or {})[tostring(userId)]
		if entry and entry.MetaData and entry.MetaData.ActiveSession == nil then
			return
		end
		self:step(0.1)
	end
	self:problem(`the save of {userId} was never written`)
end

-- The saved profile itself, to look at or change while its player is away.
function Link.save(self: Link, userId: number): any
	local store = if self.options.studio ~= false then "StudioProfiles" else "Profiles"
	local entry = (self.cloud.stores[store] or {})[tostring(userId)]
	return entry and entry.Data
end

-- A copy of all saves, to try something on without going on from it.
function Link.copyCloud(self: Link): any
	local copy = FakeServer.cloud()
	copy.stores = Table.clone(self.cloud.stores)
	return copy
end

-- Moves everyone on.
function Link.step(self: Link, seconds: number, frame: number?)
	if self.busy then
		error("step inside a step")
	end
	self.busy = true
	local dt = frame or self.frame
	local goal = self.time.clock() + seconds
	while self.time.clock() < goal - 1e-9 do
		self.time.advance(dt)
		self.skimming = self.time.clock() < goal - 1e-9
		self.server.pulse()
		for _, client in table.clone(self.clients) do
			collect(self, client)
			local now = self.time.clock()
			while client.post[1] and client.post[1].at <= now do
				(table.remove(client.post, 1) :: Post).run()
			end
			local world = client.page.world
			world:alone(dt, dt)
			for i = client.seen.errors + 1, #world.errors do
				self:problem(`client error: {world.errors[i]}`)
			end
			for i = client.seen.warnings + 1, #world.warnings do
				self:problem(`client warning: {world.warnings[i]}`)
			end
			client.seen.errors, client.seen.warnings = #world.errors, #world.warnings
		end
		for i = self.warned + 1, #self.server.warnings do
			self:problem(`server warning: {self.server.warnings[i]}`)
		end
		self.warned = #self.server.warnings
	end
	self.busy = false
end

return Link
