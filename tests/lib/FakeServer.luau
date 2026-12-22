--!strict
-- Just enough Roblox to run src/server under Lune: players, remotes, DataStores
-- and MessagingService. Servers made from the same cloud share saves, so tests
-- can move a player between two of them. Time runs faster than real time.

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local task = require("@lune/task")

local Table = require("../../src/shared/Meta/Table")

local ROOT = "src/server"

local FakeServer = {}

export type Cloud = {
	stores: { [string]: { [string]: any } },
	topics: { [string]: { (any) -> () } },
	failing: boolean, -- every DataStore call errors
	writes: number,
	maps: { [string]: { [string]: any } }, -- MemoryStore sorted maps; they never expire here
	mapsFailing: boolean,
}

function FakeServer.cloud(): Cloud
	return { stores = {}, topics = {}, failing = false, writes = 0, maps = {}, mapsFailing = false }
end

-- What DataStores and remotes both refuse: mixed or odd keys, gaps, NaN, functions.
local function checkPlain(value: any, path: string)
	local kind = type(value)
	if kind == "table" then
		local count, strings = 0, 0
		for key, item in value do
			count += 1
			strings += if type(key) == "string" then 1 else 0
			checkPlain(item, `{path}.{tostring(key)}`)
		end
		assert(strings == count or (strings == 0 and #value == count), `{path} mixes keys or has gaps`)
	elseif kind == "number" then
		assert(value == value and math.abs(value) < math.huge, `{path} is not a finite number`)
	else
		assert(kind == "string" or kind == "boolean" or kind == "nil", `{path} is a {kind}`)
	end
end

local function signal(): any
	local listeners: { [any]: boolean } = {}
	return {
		Connect = function(_, fn)
			listeners[fn] = true
			return {
				Disconnect = function()
					listeners[fn] = nil
				end,
			}
		end,
		Fire = function(_, ...)
			for fn in table.clone(listeners) do
				task.spawn(fn, ...)
			end
		end,
	}
end

local function resolve(from: string, target: string): string
	local parts = string.split(from, "/")
	table.remove(parts) -- the file itself
	for _, part in string.split(target, "/") do
		if part == ".." then
			table.remove(parts)
		elseif part ~= "." then
			table.insert(parts, part)
		end
	end
	return table.concat(parts, "/")
end

export type Options = {
	studio: boolean?,
	startAt: number?, -- unix time at boot; default now
	apiAccess: boolean?, -- Studio's DataStore setting; default true
	speed: number?, -- how much faster time runs; default 60
	modules: { [string]: any }?, -- stand-ins, e.g. ["Services/CommerceService"]
	shared: { [string]: any }?, -- the same for src/shared, e.g. ["Data/Products"]
}

function FakeServer.new(cloud: Cloud, options: Options?): any
	local opts: Options = options or {}
	local server: any = {
		warnings = {} :: { string },
		analytics = {} :: { any },
		passes = {} :: { [number]: any }, -- what Roblox says about each pass id
		policies = {} :: { [number]: any }, -- and about each user id; "FAIL" for no answer
		skew = 0, -- seconds added to the clock
	}
	local speed = opts.speed or 60
	local stopped = false
	local born = os.clock()
	local started = opts.startAt or os.time()

	local function clock(): number
		return (os.clock() - born) * speed + server.skew
	end
	local function wait(seconds: number?): number
		task.wait((seconds or 0) / speed)
		if stopped then
			coroutine.yield() -- a closed server never runs again
		end
		return seconds or 0
	end

	-- DataStores ------------------------------------------------------------
	local function getStore(_: any, name: string): any
		assert(opts.apiAccess ~= false, "403: Cannot write to DataStore from studio if API access is not enabled")
		local data = cloud.stores[name] or {}
		cloud.stores[name] = data
		local function call()
			wait(0.1)
			assert(not cloud.failing, "502: API Services rejected request")
		end
		local function check(key: string)
			assert(#key <= 50, `102: Key name exceeds the 50 character limit: {key}`)
		end
		local info = {}
		return {
			GetAsync = function(_, key: string)
				check(key)
				call()
				return Table.clone(data[key]), info
			end,
			SetAsync = function(_, key: string, value: any)
				check(key)
				call()
				checkPlain(value, key)
				data[key] = Table.clone(value)
			end,
			RemoveAsync = function(_, key: string)
				check(key)
				call()
				data[key] = nil
			end,
			UpdateAsync = function(_, key: string, transform: (any, any) -> any)
				check(key)
				call()
				local value = transform(Table.clone(data[key]), info)
				if value == nil then
					return nil
				end
				checkPlain(value, key)
				data[key] = Table.clone(value)
				cloud.writes += 1
				return Table.clone(value), info
			end,
		}
	end

	-- The part of OrderedDataStores we use. Saved with the others.
	local function getOrdered(_: any, name: string): any
		local ordered = getStore(nil, name)
		function ordered.GetSortedAsync(_, ascending: boolean, size: number): any
			ordered:GetAsync("") -- waits, and fails with the rest
			local rows = {}
			for key, value in cloud.stores[name] do
				table.insert(rows, { key = key, value = value })
			end
			table.sort(rows, function(a, b)
				return if ascending then a.value < b.value else a.value > b.value
			end)
			return {
				GetCurrentPage = function()
					return table.move(rows, 1, math.min(size, #rows), 1, {})
				end,
			}
		end
		return ordered
	end

	local function getSortedMap(_: any, name: string): any
		local data = cloud.maps[name] or {}
		cloud.maps[name] = data
		local function call()
			wait(0.05)
			assert(not cloud.mapsFailing, "InternalError")
		end
		return {
			SetAsync = function(_, key: string, value: any, expiration: number, sortKey: number?)
				call()
				assert(expiration > 0 and expiration <= 3888000, "expiration is out of range")
				checkPlain(value, key)
				data[key] = { key = key, value = Table.clone(value), sortKey = sortKey }
			end,
			RemoveAsync = function(_, key: string)
				call()
				data[key] = nil
			end,
			GetRangeAsync = function(_, direction: any, count: number)
				call()
				assert(count <= 200, "count is out of range")
				local rows = {}
				for _, row in data do
					table.insert(rows, Table.clone(row))
				end
				local up = direction.Name == "Ascending"
				table.sort(rows, function(a, b)
					if a.sortKey ~= b.sortKey then
						return (a.sortKey < b.sortKey) == up
					end
					return (a.key < b.key) == up
				end)
				return table.move(rows, 1, math.min(count, #rows), 1, {})
			end,
		}
	end

	-- Services --------------------------------------------------------------
	local Players: any = { PlayerAdded = signal(), PlayerRemoving = signal() }
	local present: { any } = {}
	function Players.GetPlayers(_)
		return table.clone(present)
	end

	function Players.GetPlayerByUserId(_, userId: number): any
		for _, player in present do
			if player.UserId == userId then
				return player
			end
		end
		return nil
	end

	local ReplicatedStorage: any = {}
	local closing: { () -> () } = {}
	local heartbeat = signal()
	local function logged(kind: string)
		return function(_, player: any, ...)
			table.insert(server.analytics, { kind = kind, player = player, ... })
		end
	end
	local services: { [string]: any } = {
		Players = Players,
		ReplicatedStorage = ReplicatedStorage,
		DataStoreService = { GetDataStore = getStore, GetOrderedDataStore = getOrdered },
		MemoryStoreService = { GetSortedMap = getSortedMap },
		UserService = {
			GetUserInfosByUserIdsAsync = function(_, userIds: { number })
				local out = {}
				for i, userId in userIds do
					out[i] = { Id = userId, DisplayName = `Player {userId}`, Username = `player{userId}` }
				end
				return out
			end,
		},
		RunService = {
			Heartbeat = heartbeat,
			IsStudio = function()
				return opts.studio == true
			end,
		},
		HttpService = {
			GenerateGUID = function()
				return string.format("%08x-%08x", math.random(0, 2 ^ 31 - 1), math.random(0, 2 ^ 31 - 1))
			end,
		},
		MessagingService = {
			SubscribeAsync = function(_, topic: string, fn: (any) -> ())
				local listeners = cloud.topics[topic] or {}
				cloud.topics[topic] = listeners
				table.insert(listeners, fn)
				return {
					Disconnect = function()
						table.remove(listeners, table.find(listeners, fn))
					end,
				}
			end,
			PublishAsync = function(_, topic: string, data: any)
				for _, fn in cloud.topics[topic] or {} do
					task.spawn(fn, { Data = data })
				end
			end,
		},
		MarketplaceService = {
			GetPassOwnershipAsync = function(_, _, passId: number)
				return server.passes[passId] or { Active = false, Owned = false }
			end,
			GetProductInfoAsync = function()
				return { PriceInRobux = 49, IsForSale = true }
			end,
			GetUsersPriceLevelsAsync = function(_, userIds: { number })
				local out = {}
				for _, userId in userIds do
					table.insert(out, { UserId = userId, PriceLevel = 1000 })
				end
				return out
			end,
			PromptProductPurchase = function() end,
			PromptGamePassPurchase = function() end,
			PromptGamePassPurchaseFinished = signal(),
			PromptProductPurchaseFinished = signal(),
		},
		PolicyService = {
			GetPolicyInfoForPlayerAsync = function(_, player: any)
				local policy = server.policies[player.UserId]
				assert(policy ~= "FAIL", "502: API Services rejected request")
				return policy or { ArePaidRandomItemsRestricted = false, AreAdsAllowed = true }
			end,
		},
		AnalyticsService = {
			LogEconomyEvent = logged("economy"),
			LogOnboardingFunnelStepEvent = logged("funnel"),
			LogCustomEvent = logged("custom"),
		},
	}
	local game = {
		PlaceId = 1,
		JobId = `job{math.random(0, 2 ^ 31 - 1)}`,
		GetService = function(_, name: string)
			return services[name] or error(`no fake for {name}`)
		end,
		BindToClose = function(_, fn: () -> ())
			table.insert(closing, fn)
		end,
	}

	-- Modules ---------------------------------------------------------------
	local loaded: { [string]: any } = {}
	for name, module in opts.modules or {} do
		loaded[`{ROOT}/{name}`] = module
	end
	for name, module in opts.shared or {} do
		loaded[`src/shared/{name}`] = module
	end
	local load: (path: string) -> any

	-- Stands for a folder or ModuleScript: indexing walks down the files.
	local function node(path: string): any
		return setmetatable({ path = path, Name = string.match(path, "[^/]+$") }, {
			__index = function(_, name: string)
				return node(`{path}/{name}`)
			end,
		})
	end
	ReplicatedStorage.Shared = node("src/shared")

	local function environment(path: string): any
		return {
			game = game,
			script = node(path),
			workspace = {
				GetServerTimeNow = function()
					return started + clock()
				end,
			},
			Enum = roblox.Enum,
			Random = {
				new = function()
					return {
						NextNumber = function(_, low: number?, high: number?)
							return (low or 0) + math.random() * ((high or 1) - (low or 0))
						end,
						NextInteger = function(_, low: number, high: number)
							return math.random(low, high)
						end,
					}
				end,
			},
			Instance = {
				new = function(class: string)
					local instance: any = { ClassName = class, SetExperimentalFeatures = function() end }
					if class == "RemoteEvent" or class == "UnreliableRemoteEvent" then
						instance.OnServerEvent = signal()
						function instance.FireClient(_, player: any, message: any)
							if type(message) == "buffer" then
								assert(buffer.len(message) <= 1000, "too big for an unreliable message")
							else
								checkPlain(message, "message")
							end
							local list = if instance.Name == "Sync" then player.messages else player.plaza
							table.insert(list, if type(message) == "buffer" then message else Table.clone(message))
						end
					end
					return setmetatable({}, {
						__index = instance,
						__newindex = function(self, key, value)
							instance[key] = value
							if key == "Parent" then
								value[instance.Name] = self
							end
						end,
					})
				end,
			},
			os = {
				clock = clock,
				time = function()
					return math.floor(started + clock())
				end,
			},
			task = {
				wait = wait,
				spawn = task.spawn,
				defer = task.defer,
				delay = function(seconds: number, fn: (...any) -> (), ...)
					return task.delay(seconds / speed, fn, ...)
				end,
			},
			print = function() end,
			warn = function(message: any)
				table.insert(server.warnings, tostring(message))
			end,
			require = function(target: any)
				if type(target) == "table" then
					return load(target.path)
				end
				return load(resolve(path, target))
			end,
		}
	end

	function load(path: string): any
		if loaded[path] == nil and string.sub(path, 1, 11) == "src/shared/" then
			return (require :: any)(`../../{path}`) -- pure, so every server shares it
		end
		if loaded[path] == nil then
			local bytecode = fs.readFile(`{path}.luau`)
			loaded[path] = luau.load(bytecode, { debugName = path, environment = environment(path) })()
		end
		return loaded[path]
	end

	-- Driving it ------------------------------------------------------------
	server.market = services.MarketplaceService
	function server.require(name: string): any
		return load(`{ROOT}/{name}`)
	end

	-- Runs init.server.luau.
	function server.boot()
		local source = fs.readFile(`{ROOT}/init.server.luau`)
		luau.load(source, { debugName = "init.server", environment = environment(ROOT) })()
	end

	function server.join(userId: number): any
		local player: any = {
			UserId = userId,
			Name = `player{userId}`,
			DisplayName = `Player {userId}`,
			Parent = Players,
			messages = {} :: { any }, -- what Sync sent
			plaza = {} :: { any }, -- what the two plaza events sent
			kicked = nil :: string?,
		}
		function player.Kick(self, message: string)
			player.kicked = message
			server.leave(self)
		end
		table.insert(present, player)
		Players.PlayerAdded:Fire(player)
		return player
	end

	function server.leave(player: any)
		local index = table.find(present, player)
		if index then
			Players.PlayerRemoving:Fire(player)
			table.remove(present, index)
			player.Parent = nil
		end
	end

	-- What the client's Request:InvokeServer would return.
	function server.request(player: any, name: any, args: any): any
		local result = ReplicatedStorage.Net.Request.OnServerInvoke(player, name, Table.clone(args))
		checkPlain(result, "result")
		return result
	end

	-- What the client's Plaza or PlazaMoves:FireServer would do.
	function server.fire(player: any, remote: string, ...: any)
		ReplicatedStorage.Net[remote].OnServerEvent:Fire(player, ...)
	end

	function server.waitFor(what: string, check: () -> any): any
		local deadline = os.clock() + 5
		while os.clock() < deadline do
			local value = check()
			if value then
				return value
			end
			task.wait()
		end
		error(`timed out waiting for {what}; warnings: {table.concat(server.warnings, " / ")}`)
	end

	-- Runs the BindToClose callbacks, then freezes the server.
	function server.close()
		local left = #closing
		for _, fn in closing do
			task.spawn(function()
				fn()
				left -= 1
			end)
		end
		server.waitFor("shutdown", function()
			return left == 0
		end)
		server.crash()
	end

	-- Stops without saving anything.
	function server.crash()
		stopped = true
	end

	task.spawn(function()
		while not stopped do
			heartbeat:Fire()
			task.wait()
		end
	end)
	return server
end

return FakeServer
