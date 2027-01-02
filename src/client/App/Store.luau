--!strict
-- The client's copy of the player's profile and session. Only the server
-- changes it: App/Net feeds every Sync in here and screens draw what they find.
-- Never write to `Store.profile`.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require("./Signal")

local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)
local Types = require(ReplicatedStorage.Shared.Meta.Types)

local Store = {}

Store.profile = nil :: any -- Types.Profile once `ready`
Store.session = nil :: any -- Protocol.Session once `ready`
Store.ready = false
-- The raids of this server: Protocol.RaidLive. Changes with the "raid" section.
Store.raid = { lobbies = {} } :: Protocol.RaidLive

-- The player's guild: Protocol.GuildLive. Changes with "guildLive"; "guild" is the
-- player's own part, in the profile.
Store.guild = {} :: Protocol.GuildLive

local clockOffset = 0 -- server time minus os.clock()
local changed: { [string]: Signal.Signal } = {}
local becameReady = Signal.new()

local function signalFor(section: string): Signal.Signal
	local found = changed[section]
	if not found then
		found = Signal.new()
		changed[section] = found
	end
	return found
end

-- Takes in one Sync message, then tells listeners once everything is in place.
function Store.apply(message: Protocol.Sync)
	local touched: { string } = {}
	if message.sections then
		local profile: { [string]: any } = {}
		if not message.full then
			for name, value in Store.profile or {} do
				profile[name] = value
			end
		end
		for name, value in message.sections do
			profile[name] = value
			table.insert(touched, name)
		end
		Store.profile = profile
	end
	if message.session then
		Store.session = message.session
		clockOffset = message.session.serverNow - os.clock()
		table.insert(touched, "session")
	end
	if message.raid then
		Store.raid = message.raid
		table.insert(touched, "raid")
	end
	if message.guild then
		Store.guild = message.guild
		table.insert(touched, "guildLive")
	end
	local wasReady = Store.ready
	Store.ready = Store.profile ~= nil and Store.session ~= nil

	-- A listener on several sections hears one message once.
	local called: { [(...any) -> ()]: boolean } = {}
	for _, name in touched do
		for _, fn in table.clone(signalFor(name).handlers) do
			if not called[fn] then
				called[fn] = true
				task.spawn(fn)
			end
		end
	end
	if Store.ready and not wasReady then
		becameReady:fire()
	end
end

-- Runs fn when any of these profile sections (or "session") changes. Returns a
-- function that stops it: ctx.scope:add(Store.on({ "wallet", "roster" }, draw)).
function Store.on(sections: { string }, fn: () -> ()): () -> ()
	-- One wrapper per subscription, so `apply` can tell them apart.
	local function handler()
		fn()
	end
	local stops = {}
	for _, name in sections do
		table.insert(stops, signalFor(name):connect(handler))
	end
	return function()
		for _, stop in stops do
			stop()
		end
	end
end

-- The same, and also runs fn right now.
function Store.watch(sections: { string }, fn: () -> ()): () -> ()
	local stop = Store.on(sections, fn)
	fn()
	return stop
end

function Store.waitReady()
	if not Store.ready then
		local thread = coroutine.running()
		local stop: () -> ()
		stop = becameReady:connect(function()
			stop()
			task.spawn(thread)
		end)
		coroutine.yield()
	end
end

-- UTC seconds by the server's clock.
function Store.now(): number
	return os.clock() + clockOffset
end

local function noDice(): any
	error("random and ids belong to the server")
end

-- What Meta's pure functions need, for previews, prices and progress. It can't
-- roll dice or make ids, so nothing on the client can pretend to be a result.
function Store.ctx(): Types.Ctx
	local session: Protocol.Session = Store.session
	return {
		now = math.floor(Store.now()),
		roll = noDice,
		newId = noDice,
		flags = session.flags,
		passes = session.passes,
		trials = session.trials,
		restricted = session.policy.paidRandomRestricted,
		policyPending = not session.policy.ready,
		canTrade = session.policy.paidTrading,
		previewUnits = session.previewUnits,
		serverXpMult = session.serverXpMult,
		findCode = function(): any
			return nil
		end,
		log = {},
	}
end

function Store.flag(id: string): boolean
	return Store.session ~= nil and Store.session.flags[id] == true
end

return Store
