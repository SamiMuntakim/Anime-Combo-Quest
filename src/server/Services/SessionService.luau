--!strict
-- Player saves. Loads and locks each profile with ProfileStore, runs every
-- change through Meta.run and sends the changed sections to that player.
-- Nothing else on the server writes to a profile.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Calendar = require(ReplicatedStorage.Shared.Meta.Calendar)
local Flags = require(ReplicatedStorage.Shared.Meta.Flags)
local Meta = require(ReplicatedStorage.Shared.Meta)
local Profile = require(ReplicatedStorage.Shared.Meta.Profile)
local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)
local Table = require(ReplicatedStorage.Shared.Meta.Table)
local Types = require(ReplicatedStorage.Shared.Meta.Types)

local AnalyticsService = require("./AnalyticsService")
local Codes = require("../DataPrivate/Codes")
local LiveConfig = require("./LiveConfig")
local ProfileStore = require("../Vendor/ProfileStore")
local Remotes = require("../Lib/Remotes")

type Result = Types.Result
export type Policy = { ready: boolean, paidRandomRestricted: boolean, paidTrading: boolean, ads: boolean }
type Celebration = { fromName: string, endsAt: number }
type Notice = { kind: string, text: string }

export type Session = {
	player: Player,
	profile: Types.Profile,
	passes: { [string]: boolean }, -- skuId -> active right now, by Roblox's word
	trials: { [string]: boolean }, -- the ones active only through a free trial
}

type Record = {
	session: Session,
	saved: ProfileStore.Profile<any>,
	policy: Policy,
	passesKnown: boolean, -- Roblox answered for every pass
	greeted: boolean, -- the client said hello and got its full profile
	syncs: number, -- messages sent to the client
}

local IS_STUDIO = RunService:IsStudio()
local STORE = if IS_STUDIO then "StudioProfiles" else "Profiles"
local LOAD_TIMEOUT = 120 -- taking over from a crashed server needs about a minute
local SAVE_ATTEMPTS = 3
local SAVE_WAIT = 10 -- seconds for each attempt

local LOAD_FAILED = "We couldn't load your save, so we stopped here to keep it safe. Please join again in a minute."
local OPENED_ELSEWHERE = "Your save was opened on another server. Please join again."

local SessionService = {}

local store: any = nil
local records: { [Player]: Record } = {}
local loading: { [Player]: boolean } = {}
local messageHandlers: { [string]: (Player, { [string]: any }) -> boolean } = {}
local readyHandlers: { (Player) -> () } = {}
local serverXpMult = 1
local celebration: Celebration? = nil
local random = Random.new()

local function now(): number
	return math.floor(workspace:GetServerTimeNow())
end

local function err(code: string): Result
	return { ok = false, err = code }
end

local function flags(): { [string]: boolean }
	return Flags.resolve(IS_STUDIO, LiveConfig.flags())
end

-- Bought on Roblox, or got as a gift or in a bundle.
local function passesOf(record: Record): { [string]: boolean }
	local out = table.clone(record.session.passes)
	for skuId in record.session.profile.commerce.perks do
		out[skuId] = true
	end
	return out
end

local function trialsOf(record: Record): { [string]: boolean }
	local out = table.clone(record.session.trials)
	for skuId in record.session.profile.commerce.perks do
		out[skuId] = nil
	end
	return out
end

local function context(record: Record): Types.Ctx
	return {
		now = now(),
		roll = function(): number
			return random:NextNumber()
		end,
		newId = function(): string
			return HttpService:GenerateGUID(false)
		end,
		flags = flags(),
		passes = passesOf(record),
		trials = trialsOf(record),
		passesPending = not record.passesKnown,
		restricted = record.policy.paidRandomRestricted,
		policyPending = not record.policy.ready,
		canTrade = record.policy.paidTrading,
		previewUnits = false,
		serverXpMult = serverXpMult,
		findCode = Codes.find,
		log = {},
	}
end

local function sessionInfo(record: Record): Protocol.Session
	return {
		serverNow = workspace:GetServerTimeNow(),
		flags = flags(),
		passes = passesOf(record),
		trials = trialsOf(record),
		previewUnits = false,
		testPurchases = false,
		serverXpMult = serverXpMult,
		disabledArt = LiveConfig.disabledArt(),
		disabledProducts = LiveConfig.disabledProducts(),
		celebration = celebration,
		policy = record.policy,
	}
end

-- Nothing goes out before hello, so the first message is always the full one.
local function send(record: Record, message: Protocol.Sync)
	if record.greeted then
		record.syncs += 1
		message.n = record.syncs
		Remotes.sync:FireClient(record.session.player, message)
	end
end

local function sendSections(record: Record, names: { string })
	if #names == 0 then
		return
	end
	local sections = {}
	for _, name in names do
		sections[name] = (record.session.profile :: any)[name]
	end
	send(record, { sections = sections })
end

local function refresh(record: Record)
	local ok, changed = pcall(Meta.refresh, record.session.profile, context(record))
	if ok then
		sendSections(record, changed)
	else
		warn(`[SessionService] refresh failed: {changed}`)
	end
end

local function execute(player: Player, name: string, args: any, fromClient: boolean): Result
	local record = records[player]
	if not record or not record.saved:IsActive() then
		return err("NOT_READY")
	end
	local profile = record.session.profile
	local ctx = context(record)
	local perks = profile.commerce.perks
	local ok, result, changed = pcall(Meta.run, profile, ctx, name, args, fromClient)
	if not ok then
		warn(`[SessionService] {name} failed: {result}`)
		return err("INTERNAL")
	end
	sendSections(record, changed)
	if not Table.equal(perks, profile.commerce.perks) then
		send(record, { session = sessionInfo(record) })
	end
	AnalyticsService.record(player, {
		action = name,
		args = args,
		ok = result.ok,
		profile = profile,
		log = ctx.log,
	})
	return result
end

local function onMessage(player: Player, message: any, processed: () -> ())
	local handler = messageHandlers[tostring(message.kind)]
	if not handler then
		return -- stays in the save until a server knows this kind
	end
	local ok, handled = pcall(handler, player, message)
	if not ok then
		warn(`[SessionService] message {message.kind} failed: {handled}`)
	elseif handled then
		processed()
	end
end

local function load(player: Player)
	local startedAt = os.clock()
	local ok, saved = pcall(function(): ProfileStore.Profile<any>?
		return store:StartSessionAsync(tostring(player.UserId), {
			Cancel = function(): boolean
				return player.Parent ~= Players or os.clock() - startedAt > LOAD_TIMEOUT
			end,
		})
	end)
	if not ok then
		warn(`[SessionService] loading failed: {saved}`)
	end
	if not ok or not saved then
		player:Kick(LOAD_FAILED)
		return
	end
	if player.Parent ~= Players then
		saved:EndSession()
		return
	end

	-- On a copy: a failed upgrade must not be what gets saved on the way out.
	local upgraded, profile = pcall(function(): Types.Profile
		return Profile.upgrade(Table.clone(saved.Data), now())
	end)
	if not upgraded then
		warn(`[SessionService] upgrading a save failed: {profile}`)
		saved:EndSession()
		player:Kick(LOAD_FAILED)
		return
	end
	saved.Data = profile :: any -- ProfileStore's own JSON type is too narrow for ours
	saved:AddUserId(player.UserId)

	local record: Record = {
		session = { player = player, profile = profile, passes = {}, trials = {} },
		saved = saved,
		policy = { ready = false, paidRandomRestricted = true, paidTrading = false, ads = false }, -- denied until known
		passesKnown = false,
		greeted = false,
		syncs = 0,
	}
	records[player] = record
	saved.OnSessionEnd:Connect(function()
		if records[player] ~= record then
			return -- we ended it ourselves
		end
		records[player] = nil
		if not ProfileStore.IsClosing then
			player:Kick(OPENED_ELSEWHERE)
		end
	end)

	refresh(record)
	AnalyticsService.joined(player, profile)
	saved:MessageHandler(function(message: any, processed: () -> ())
		onMessage(player, message, processed)
	end)
	for _, handler in readyHandlers do
		task.spawn(handler, player)
	end
end

-- PlayerAdded and the first GetPlayers can both name the same player.
local function join(player: Player)
	if loading[player] or records[player] then
		return
	end
	loading[player] = true
	load(player)
	loading[player] = nil
end

local function leave(player: Player)
	AnalyticsService.left(player)
	local record = records[player]
	if record then
		records[player] = nil
		record.saved:EndSession()
	end
end

-- nil until the profile is loaded, and again once the player leaves.
function SessionService.get(player: Player): Session?
	local record = records[player]
	return if record then record.session else nil
end

-- This player's side of every rule, as Meta.run sees it: with gifted passes and
-- what Roblox allows them.
function SessionService.ctx(player: Player): Types.Ctx?
	local record = records[player]
	return if record then context(record) else nil
end

-- The `n` of the last Sync this player was sent.
function SessionService.syncs(player: Player): number
	local record = records[player]
	return if record then record.syncs else 0
end

-- For server code: may call internal actions.
function SessionService.run(player: Player, name: string, args: any): Result
	return execute(player, name, args, false)
end

-- For anything a client asked for.
function SessionService.runFromClient(player: Player, name: string, args: any): Result
	return execute(player, name, args, true)
end

-- Yields until a save that passes `check` has really been written. False means
-- "not known to be saved": try again later.
function SessionService.confirmSaved(player: Player, check: (profile: Types.Profile) -> boolean): boolean
	local record = records[player]
	if not record then
		return false
	end
	local saved = record.saved
	local function isSaved(): boolean
		local ok, passed = pcall(check, saved.LastSavedData :: any)
		return ok and passed == true
	end
	local wrote = true
	local connection = saved.OnAfterSave:Connect(function()
		wrote = true
	end)
	local confirmed = false
	for _ = 1, SAVE_ATTEMPTS do
		if saved:IsActive() and not isSaved() then
			saved:Save()
		end
		local deadline = os.clock() + SAVE_WAIT
		repeat
			if wrote then
				wrote = false
				confirmed = isSaved()
			end
			if not confirmed then
				task.wait()
			end
		until confirmed or not saved:IsActive() or os.clock() > deadline
		if confirmed or not saved:IsActive() then
			break
		end
	end
	connection:Disconnect()
	return confirmed
end

-- Leaves a message in someone's save, online or not. Yields. It can arrive
-- twice, so give it an id the handler can check.
function SessionService.sendMessage(userId: number, message: { [string]: any }): boolean
	if not store then
		return false
	end
	local ok, sent = pcall(function(): boolean
		return store:MessageAsync(tostring(userId), message)
	end)
	return ok and sent == true
end

-- `handler` returns true once the message is dealt with. It must not yield
-- between changing the profile and returning, so both reach the same save.
-- Register before SessionService.start.
function SessionService.onMessage(kind: string, handler: (Player, { [string]: any }) -> boolean)
	messageHandlers[kind] = handler
end

function SessionService.onReady(handler: (Player) -> ())
	table.insert(readyHandlers, handler)
	for player in records do
		task.spawn(handler, player)
	end
end

function SessionService.setPasses(player: Player, passes: { [string]: boolean }, trials: { [string]: boolean })
	local record = records[player]
	if record then
		record.session.passes, record.session.trials = passes, trials
		send(record, { session = sessionInfo(record) })
	end
end

-- Roblox has answered for every pass at least once.
function SessionService.setPassesKnown(player: Player)
	local record = records[player]
	if record then
		record.passesKnown = true
	end
end

function SessionService.setPolicy(player: Player, policy: Policy)
	local record = records[player]
	if record then
		record.policy = policy
		send(record, { session = sessionInfo(record) })
		refresh(record) -- some mail waits for this
	end
end

function SessionService.setServerXp(mult: number, by: Celebration?)
	serverXpMult = mult
	celebration = by
	for _, record in records do
		send(record, { session = sessionInfo(record) })
	end
end

-- nil player = everyone in this server.
function SessionService.notify(player: Player?, notice: Notice)
	for other, record in records do
		if player == nil or other == player then
			send(record, { notice = notice })
		end
	end
end

-- Raids live on this server and not in a save, so their news comes from
-- RaidService. False while the client isn't ready for it yet.
function SessionService.sendRaid(player: Player, raid: Protocol.RaidLive): boolean
	local record = records[player]
	if not record or not record.greeted then
		return false
	end
	send(record, { raid = raid })
	return true
end

-- The same for guilds, from GuildService.
function SessionService.sendGuild(player: Player, guild: Protocol.GuildLive): boolean
	local record = records[player]
	if not record or not record.greeted then
		return false
	end
	send(record, { guild = guild })
	return true
end

-- The client is ready. Waits for the save, then sends everything.
function SessionService.hello(player: Player): Result
	while not records[player] do
		if player.Parent ~= Players then
			return err("NOT_READY")
		end
		task.wait()
	end
	local record = records[player]
	record.greeted = true
	send(record, { full = true, sections = record.session.profile :: any, session = sessionInfo(record) })
	AnalyticsService.ready(player)
	return { ok = true, data = {} }
end

-- Everyone moves to the new day together, without having to do anything first.
local function watchMidnight()
	while true do
		local today = now()
		task.wait(Calendar.nextDay(today) - today + 1)
		for _, record in records do
			refresh(record)
		end
	end
end

local function openStore(): any
	local profiles = ProfileStore.New(STORE)
	if IS_STUDIO then
		-- Without API access, or in an unpublished place, keep saves in memory.
		local reachable = pcall(function()
			DataStoreService:GetDataStore(STORE):GetAsync("probe")
		end)
		if not reachable then
			return profiles.Mock
		end
	end
	return profiles
end

-- Starts letting players in, so everything that registers handlers goes first.
function SessionService.start()
	store = openStore()

	local function live(): { any }
		return { flags(), LiveConfig.disabledArt(), LiveConfig.disabledProducts() }
	end
	local last = live()
	LiveConfig.onRefresh(function()
		local new = live()
		if Table.equal(new, last) then
			return
		end
		last = new
		for _, record in records do
			send(record, { session = sessionInfo(record) })
			refresh(record)
		end
	end)

	Players.PlayerRemoving:Connect(leave)
	Players.PlayerAdded:Connect(join)
	for _, player in Players:GetPlayers() do
		task.spawn(join, player)
	end
	task.spawn(watchMidnight)
end

return SessionService
