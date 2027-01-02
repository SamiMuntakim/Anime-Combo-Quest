--!strict
-- Guilds on the server. Each guild is one DataStore record (Lib/GuildBook) that all
-- servers share; what one player did for it is in their own profile (Domains/Guild).
--
--   Who is in a guild is decided by its record. The profile follows: it is compared on
--   joining the game and after every look at the record, so someone who was let in or
--   sent away elsewhere, or whose server crashed halfway, always ends up right.
--   Points and damage go from the profile into the record at most once a minute, and
--   when a player leaves or the server closes.
--
-- The list of guilds and the board of the week are MemoryStore maps: if they fail,
-- only browsing suffers. In Studio without DataStore access all of it stays in memory.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")

local Calendar = require(ReplicatedStorage.Shared.Meta.Calendar)
local Data = require(ReplicatedStorage.Shared.Data.Guilds)
local Guild = require(ReplicatedStorage.Shared.Meta.Domains.Guild)
local Ledger = require(ReplicatedStorage.Shared.Meta.Ledger)
local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)
local Table = require(ReplicatedStorage.Shared.Meta.Table)
local Types = require(ReplicatedStorage.Shared.Meta.Types)

local BattleService = require("./BattleService")
local GuildBook = require("../Lib/GuildBook")
local SessionService = require("./SessionService")

type Result = Types.Result
type Record = GuildBook.Record
type Card = Protocol.GuildCard
type Visitor = {
	session: SessionService.Session,
	sent: Protocol.GuildLive?, -- what the client knows
	work: string, -- what the record knows of them, to notice changes
	lookedAt: number, -- os.clock of the last look at a guild they asked
}
type Open = {
	record: Record,
	name: string, -- as players may see it
	readAt: number, -- os.clock
	dirty: boolean, -- somebody here did something since it was written
	busy: boolean,
}

local IS_STUDIO = RunService:IsStudio()
local PREFIX = if IS_STUDIO then "Studio" else ""
local GUILDS, NAMES = PREFIX .. "Guilds", PREFIX .. "GuildNames"
local ATTEMPTS = 3
local TICK = 2
local WRITE_EVERY = 60 -- seconds
local READ_EVERY = 120 -- while nobody here does anything for it
local LOOK_EVERY = 60 -- at a guild somebody asked
local LIST_FRESH = 45 -- a list is shown this long before it is read again
local LIST_STAYS = 3 * 86400 -- a guild nobody plays in falls off it
local BOARD_STAYS = 15 * 86400
local LIST_SIZE = 50
local NAME_HELD = 600 -- a name without a guild is free again after this: its server crashed

local GuildService = {}

local visitors: { [Player]: Visitor } = {}
local guilds: { [string]: Open } = {} -- those with somebody here
local lists: { [string]: { cards: { Card }, readAt: number } } = {}
local own: { [string]: Card } = {} -- cards written by this server, newer than any list
local writing = 0 -- calls that are on their way

local function err(code: string): Result
	return { ok = false, err = code }
end

local function now(): number
	return math.floor(workspace:GetServerTimeNow())
end

---------------------------------------------------------------------------
-- DataStores
---------------------------------------------------------------------------

local memory: { [string]: { [string]: any } }? = nil -- Studio without access

local function read(store: string, key: string): (boolean, any)
	if memory then
		return true, Table.clone(memory[store][key])
	end
	return pcall(function()
		return (DataStoreService:GetDataStore(store):GetAsync(key)) -- only the value
	end)
end

-- `change` returns the new value, or nil to leave it as it is.
local function update(store: string, key: string, change: (old: any) -> any): boolean
	if memory then
		local new = change(Table.clone(memory[store][key]))
		if new ~= nil then
			memory[store][key] = Table.clone(new)
		end
		return true
	end
	for attempt = 1, ATTEMPTS do
		local ok = pcall(function()
			DataStoreService:GetDataStore(store):UpdateAsync(key, function(old)
				return change(old)
			end)
		end)
		if ok then
			return true
		elseif attempt < ATTEMPTS then
			task.wait(2 ^ (attempt - 1))
		end
	end
	return false
end

local function remove(store: string, key: string)
	if memory then
		memory[store][key] = nil
		return
	end
	pcall(function()
		DataStoreService:GetDataStore(store):RemoveAsync(key)
	end)
end

---------------------------------------------------------------------------
-- Lists for browsing
---------------------------------------------------------------------------

local function map(list: string): any
	return MemoryStoreService:GetSortedMap(`{PREFIX}Guilds:{list}`)
end

local function board(): string
	return `week{Calendar.week(now())}`
end

local function show(record: Record)
	local card = GuildBook.card(record, now())
	own[record.id] = card
	if memory then
		return
	end
	pcall(function()
		if card.members == 0 or card.members >= Data.SIZE then
			map("open"):RemoveAsync(record.id)
		else
			map("open"):SetAsync(record.id, card, LIST_STAYS, now())
		end
		if card.members == 0 then
			map(board()):RemoveAsync(record.id)
		elseif card.points > 0 then
			map(board()):SetAsync(record.id, card, BOARD_STAYS, card.points)
		end
	end)
end

local function readList(list: string): { Card }
	local known = lists[list]
	if not memory and (not known or os.clock() - known.readAt > LIST_FRESH) then
		local ok, rows = pcall(function()
			return map(list):GetRangeAsync(Enum.SortDirection.Descending, LIST_SIZE)
		end)
		local cards = if known then known.cards else {}
		if ok then
			cards = {}
			for _, row in rows do
				table.insert(cards, row.value)
			end
		end
		known = { cards = cards, readAt = os.clock() }
		lists[list] = known
	end
	local out, seen = {}, {}
	for _, card in own do
		table.insert(out, card)
		seen[card.id] = true
	end
	for _, card in if known then known.cards else {} do
		if not seen[card.id] then
			table.insert(out, card)
		end
	end
	return out
end

---------------------------------------------------------------------------
-- The record and the profiles
---------------------------------------------------------------------------

local function who(p: Types.Profile, name: string): GuildBook.Who
	local unit = p.roster[p.teams.showcase]
	return { name = name, unit = p.teams.showcase, skin = if unit then unit.skin else nil }
end

-- Puts in what everyone here has done.
local function bring(record: Record)
	for player, visitor in visitors do
		local p = visitor.session.profile
		if p.guild.id == record.id then
			GuildBook.work(record, player.UserId, who(p, player.DisplayName), p.guild.weeks, now())
		end
	end
end

-- A name that was fine when the guild was made may not be today.
local function checkName(id: string)
	local open = guilds[id]
	local ok, shown = pcall(function()
		return TextService:FilterStringAsync(open.record.name, tonumber(open.record.leader) :: number)
			:GetNonChatStringForBroadcastAsync()
	end)
	if ok and shown ~= open.record.name then
		open.name = "Guild"
	end
end

local function keep(record: Record)
	local open = guilds[record.id]
	if open then
		open.record, open.readAt = record, os.clock()
	else
		guilds[record.id] = { record = record, name = record.name, readAt = os.clock(), dirty = false, busy = false }
		task.spawn(checkName, record.id)
	end
end

-- Changes the record, and writes what everyone here has done while at it. Returns an
-- error code and the record as it is now.
local function write(id: string, change: ((record: Record) -> string?)?): (string?, Record?)
	local code: string?, after: Record? = nil, nil
	local open = guilds[id]
	if open then
		open.dirty = false -- what happens from here on is for the next time
	end
	writing += 1
	local ok = update(GUILDS, id, function(record: Record?): Record?
		code, after = nil, nil
		if not record then
			code = "GUILD_GONE"
			return nil
		end
		GuildBook.roll(record, now())
		bring(record)
		code = if change then change(record) else nil
		if code then
			return nil
		end
		after = record
		return record
	end)
	writing -= 1
	if not ok then
		if open then
			open.dirty = true
		end
		return "GUILD_OFFLINE", nil
	elseif not after then
		return code, nil
	end
	local record = after :: Record
	if GuildBook.size(record) == 0 then
		guilds[id] = nil
		remove(GUILDS, id)
		remove(NAMES, string.lower(record.name))
	elseif guilds[id] then
		keep(record)
	end
	task.spawn(show, record)
	return nil, record
end

local function publish()
	for player, visitor in visitors do
		local ctx = SessionService.ctx(player)
		local p = visitor.session.profile
		if not ctx or Guild.closed(p, ctx) then
			continue
		end
		local open = guilds[p.guild.id]
		if p.guild.id ~= "" and not open then
			continue -- still loading
		end
		if open then
			bring(open.record)
		end
		local live: Protocol.GuildLive = {
			guild = if open then GuildBook.view(open.record, player.UserId, open.name, now()) else nil,
		}
		if not Table.equal(visitor.sent, live) and SessionService.sendGuild(player, live) then
			visitor.sent = live
		end
	end
end

-- The profile follows the record. `record` is nil if the guild is gone.
local function follow(player: Player, id: string, record: Record?)
	local visitor = visitors[player]
	if not visitor or not SessionService.get(player) then
		return
	end
	local guild = visitor.session.profile.guild
	local key = tostring(player.UserId)
	local inside = record ~= nil and record.members[key] ~= nil
	if guild.id == id then
		if inside then
			keep(record :: Record)
			return
		end
		local progress = if record then GuildBook.progress(record) else { weeks = {}, total = 0 }
		SessionService.run(player, "Guild.leave", { progress = progress, sent = true })
		SessionService.notify(
			player,
			{ kind = "GUILD", text = "You are no longer in your guild. Everything you had earned is yours." }
		)
	elseif guild.id == "" and guild.asked == id then
		if record and inside then
			SessionService.run(player, "Guild.join", { guildId = id, weeks = GuildBook.weeksOf(record, player.UserId) })
			keep(record)
			SessionService.notify(player, { kind = "GUILD", text = `Welcome to {guilds[id].name}!` })
		elseif not record or not record.requests[key] then
			SessionService.run(player, "Guild.ask", { guildId = "" })
			SessionService.notify(
				player,
				{ kind = "GUILD", text = "That guild has no place for you now. Try another!" }
			)
		end
	end
end

local function followAll(id: string, record: Record?)
	for player in table.clone(visitors) do
		follow(player, id, record)
	end
end

-- Writes what is new here, or only looks at what is new elsewhere.
local function renew(id: string, writing: boolean)
	local open = guilds[id]
	if open then
		if open.busy then
			return
		end
		open.busy = true
	end
	if writing then
		local code, record = write(id)
		if record or code == "GUILD_GONE" then
			followAll(id, record)
		end
	else
		local ok, record = read(GUILDS, id)
		if ok then
			if record then
				GuildBook.roll(record, now())
			end
			followAll(id, record)
		end
	end
	if open then
		open.busy, open.readAt = false, os.clock()
	end
	publish()
end

---------------------------------------------------------------------------
-- Requests
---------------------------------------------------------------------------

-- The player's visitor and context, or why guilds aren't for them.
local function enter(player: Player): (Visitor?, Types.Ctx?, string?)
	local visitor, ctx = visitors[player], SessionService.ctx(player)
	if not visitor or not ctx then
		return nil, nil, "NOT_READY"
	end
	return visitor, ctx, Guild.closed(visitor.session.profile, ctx)
end

-- Takes back what the player asked another guild.
local function withdraw(player: Player, visitor: Visitor): boolean
	local asked = visitor.session.profile.guild.asked
	if asked == "" then
		return true
	end
	local code = write(asked, function(record)
		return GuildBook.leave(record, player.UserId)
	end)
	if code == "GUILD_OFFLINE" then
		return false
	end
	SessionService.run(player, "Guild.ask", { guildId = "" })
	return true
end

-- -> { joined }: false if they have to wait for an answer.
function GuildService.join(player: Player, guildId: string): Result
	local visitor, ctx, closed = enter(player)
	if not visitor or not ctx or closed then
		return err(closed :: string)
	end
	local p = visitor.session.profile
	local no = Guild.cantJoin(p, ctx)
	if no then
		return err(no)
	elseif p.guild.asked ~= guildId and not withdraw(player, visitor) then
		return err("GUILD_OFFLINE")
	end
	-- First in the profile: if the server stops halfway, `follow` finishes it.
	SessionService.run(player, "Guild.ask", { guildId = guildId })
	local code, record = write(guildId, function(book)
		return GuildBook.join(book, player.UserId, who(p, player.DisplayName), now())
	end)
	if not record then
		if code ~= "GUILD_OFFLINE" then
			SessionService.run(player, "Guild.ask", { guildId = "" })
		end
		return err(code or "GUILD_GONE")
	end
	visitor.lookedAt = os.clock()
	follow(player, guildId, record)
	publish()
	return { ok = true, data = { joined = visitor.session.profile.guild.id == guildId } }
end

function GuildService.cancel(player: Player): Result
	local visitor, _, closed = enter(player)
	if not visitor or closed then
		return err(closed :: string)
	end
	return if withdraw(player, visitor) then { ok = true, data = {} } else err("GUILD_OFFLINE")
end

local function filtered(player: Player, name: string): string?
	local ok, shown = pcall(function()
		return TextService:FilterStringAsync(name, player.UserId):GetNonChatStringForBroadcastAsync()
	end)
	if not ok then
		return "NAME_UNCHECKED"
	end
	return if shown == name then nil else "NAME_REFUSED"
end

-- Only one guild can have a name, whatever its capitals.
local function takeName(name: string, id: string): string?
	local key = string.lower(name)
	local ok, held = read(NAMES, key)
	if not ok then
		return "GUILD_OFFLINE"
	elseif held then
		local found, record = read(GUILDS, held.id)
		if not found or record or now() - held.at < NAME_HELD then
			return "NAME_TAKEN"
		end
	end
	local code: string? = nil
	local saved = update(NAMES, key, function(old)
		local free = old == nil or (held ~= nil and old.id == held.id)
		code = if free then nil else "NAME_TAKEN"
		return if free then { id = id, at = now() } else nil
	end)
	return if saved then code else "GUILD_OFFLINE"
end

function GuildService.create(player: Player, wanted: string, emblem: string, door: string): Result
	local visitor, ctx, closed = enter(player)
	if not visitor or not ctx or closed then
		return err(closed :: string)
	end
	local p = visitor.session.profile
	local name, def = Data.cleanName(wanted), Data.emblems[emblem]
	local no = Guild.cantJoin(p, ctx)
	if no then
		return err(no)
	elseif not name then
		return err("NAME_BAD")
	elseif not def or def.level > 1 or door ~= "OPEN" and door ~= "ASK" then
		return err("BAD_ARGS")
	elseif not Ledger.has(p, "GOLD", Data.COST) then
		return err("NOT_ENOUGH_GOLD")
	end
	local id = HttpService:GenerateGUID(false)
	local bad = filtered(player, name)
		or (if withdraw(player, visitor) then nil else "GUILD_OFFLINE")
		or takeName(name, id)
	if bad then
		return err(bad)
	end
	local record = GuildBook.new(id, name, emblem, door :: any, player.UserId, who(p, player.DisplayName), now())
	if not update(GUILDS, id, function()
		return record
	end) then
		remove(NAMES, string.lower(name))
		return err("GUILD_OFFLINE")
	end
	local result = SessionService.run(player, "Guild.create", { guildId = id })
	if not result.ok then
		remove(GUILDS, id)
		remove(NAMES, string.lower(name))
		return result
	end
	keep(record)
	task.spawn(show, record)
	publish()
	return result
end

-- -> { granted? }: what was reached so far is paid on the way out.
function GuildService.leave(player: Player): Result
	local visitor, _, closed = enter(player)
	if not visitor or closed then
		return err(closed :: string)
	end
	local id = visitor.session.profile.guild.id
	if id == "" then
		return err("NO_GUILD")
	end
	local code, record = write(id, function(book)
		return GuildBook.leave(book, player.UserId)
	end)
	if code and code ~= "GUILD_GONE" then
		return err(code)
	end
	local progress = if record then GuildBook.progress(record) else { weeks = {}, total = 0 }
	local result = SessionService.run(player, "Guild.leave", { progress = progress, sent = false })
	publish()
	return result
end

-- Something only the leader or an officer may do.
local function manage(player: Player, change: (record: Record) -> string?): Result
	local visitor, _, closed = enter(player)
	if not visitor or closed then
		return err(closed :: string)
	end
	local id = visitor.session.profile.guild.id
	if id == "" then
		return err("NO_GUILD")
	end
	local code, record = write(id, change)
	if record then
		followAll(id, record)
	end
	publish()
	return if code then err(code) else { ok = true, data = {} }
end

function GuildService.answer(player: Player, userId: number, yes: boolean): Result
	return manage(player, function(record)
		return GuildBook.answer(record, player.UserId, userId, yes, now())
	end)
end

function GuildService.remove(player: Player, userId: number): Result
	return manage(player, function(record)
		return GuildBook.remove(record, player.UserId, userId)
	end)
end

function GuildService.officer(player: Player, userId: number): Result
	return manage(player, function(record)
		return GuildBook.officer(record, player.UserId, userId)
	end)
end

function GuildService.lead(player: Player, userId: number): Result
	return manage(player, function(record)
		return GuildBook.lead(record, player.UserId, userId)
	end)
end

function GuildService.edit(player: Player, emblem: string, door: string): Result
	return manage(player, function(record)
		return GuildBook.edit(record, player.UserId, emblem, door)
	end)
end

-- -> { granted }
function GuildService.collect(player: Player): Result
	local visitor, _, closed = enter(player)
	if not visitor or closed then
		return err(closed :: string)
	end
	local open = guilds[visitor.session.profile.guild.id]
	if not open then
		return err(if visitor.session.profile.guild.id == "" then "NO_GUILD" else "GUILD_OFFLINE")
	end
	bring(open.record)
	return SessionService.run(player, "Guild.collect", { progress = GuildBook.progress(open.record) })
end

-- The player opened the screen: have a fresh look.
function GuildService.sync(player: Player): Result
	local visitor, _, closed = enter(player)
	if not visitor or closed then
		return err(closed :: string)
	end
	local guild = visitor.session.profile.guild
	local id = if guild.id ~= "" then guild.id else guild.asked
	if id ~= "" then
		renew(id, guilds[id] ~= nil and guilds[id].dirty)
	end
	return { ok = true, data = {} }
end

-- -> { cards }: guilds with room, or the one with exactly this name.
function GuildService.browse(player: Player, query: string): Result
	local _, _, closed = enter(player)
	if closed then
		return err(closed)
	end
	local cards: { Card } = {}
	local name = Data.cleanName(query)
	if name then
		local ok, held = read(NAMES, string.lower(name))
		local found, record = ok, nil
		if ok and held then
			found, record = read(GUILDS, held.id)
		end
		if not found then
			return err("GUILD_OFFLINE")
		elseif record then
			cards = { GuildBook.card(record, now()) }
		end
	elseif query == "" then
		for _, card in readList("open") do
			if card.members > 0 and card.members < Data.SIZE then
				table.insert(cards, card)
			end
		end
	end
	return { ok = true, data = { cards = cards } }
end

-- -> { cards }: the guilds with the most points this week, best first.
function GuildService.top(player: Player): Result
	local _, _, closed = enter(player)
	if closed then
		return err(closed)
	end
	local cards: { Card } = {}
	for _, card in readList(board()) do
		if card.points > 0 and card.members > 0 then
			table.insert(cards, card)
		end
	end
	table.sort(cards, function(a: Card, b: Card): boolean
		return if a.points ~= b.points then a.points > b.points else a.id < b.id
	end)
	return { ok = true, data = { cards = table.move(cards, 1, math.min(#cards, LIST_SIZE), 1, {}) } }
end

-- What stands over the player in town.
function GuildService.tag(player: Player): { name: string, emblem: string }?
	local visitor = visitors[player]
	local open = if visitor then guilds[visitor.session.profile.guild.id] else nil
	return if open then { name = open.name, emblem = open.record.emblem } else nil
end

---------------------------------------------------------------------------
-- The boss: a BattleService mode, "guild-boss"
---------------------------------------------------------------------------

local function begin(player: Player, _stageId: string, battleId: string, seed: number): Result
	local visitor, _, closed = enter(player)
	if not visitor or closed then
		return err(closed :: string)
	end
	local result = SessionService.run(player, "Guild.begin", { battleId = battleId, seed = seed })
	if not result.ok and result.err == "GUILD_SPENT" then
		SessionService.run(player, "Guild.giveUp", {})
	end
	return result
end

local function damageOf(id: string, week: number): number
	local open = guilds[id]
	if open then
		bring(open.record)
		for _, of in GuildBook.progress(open.record).weeks do
			if of.week == week then
				return of.damage
			end
		end
	end
	return 0
end

local function settle(player: Player, ticket: any, outcome: any): Result
	local visitor = visitors[player]
	if not visitor then
		return err("NOT_READY")
	end
	local result = SessionService.run(player, "Guild.settle", {
		battleId = ticket.battleId,
		damage = math.floor(outcome.damage),
		maxCombo = outcome.maxCombo,
		chases = outcome.chases,
	})
	if result.ok then
		local after = damageOf(visitor.session.profile.guild.id, result.data.week)
		result.data.stageId = ticket.stageId
		result.data.before, result.data.after = math.max(0, after - result.data.damage), after
		publish()
	end
	return result
end

local function leaveBattle(player: Player, ticket: any)
	SessionService.run(player, "Guild.giveUp", { battleId = ticket.battleId })
end

---------------------------------------------------------------------------

local function workOf(visitor: Visitor): string
	local parts = {}
	for week, work in visitor.session.profile.guild.weeks do
		table.insert(parts, `{week}:{work.points}:{work.damage}:{work.attacks}`)
	end
	table.sort(parts)
	return table.concat(parts, " ")
end

local function welcome(player: Player)
	local session = SessionService.get(player)
	if not session then
		return
	end
	local visitor: Visitor = { session = session, sent = nil, work = "", lookedAt = os.clock() }
	visitors[player] = visitor
	local guild = session.profile.guild
	visitor.work = workOf(visitor)
	local id = if guild.id ~= "" then guild.id else guild.asked
	if id ~= "" then
		renew(id, guild.id ~= "")
	end
end

local function goodbye(player: Player)
	local visitor = visitors[player]
	if not visitor then
		return
	end
	local id = visitor.session.profile.guild.id
	local open = guilds[id]
	if open and (open.dirty or workOf(visitor) ~= visitor.work) then
		write(id)
	end
	visitors[player] = nil
end

local function needed(id: string): boolean
	for _, visitor in visitors do
		if visitor.session.profile.guild.id == id then
			return true
		end
	end
	return false
end

local function tick()
	local clock = os.clock()
	for _, visitor in table.clone(visitors) do
		local guild = visitor.session.profile.guild
		local open = guilds[guild.id]
		local work = workOf(visitor)
		if open and work ~= visitor.work then
			visitor.work, open.dirty = work, true
		elseif guild.id == "" and guild.asked ~= "" and clock - visitor.lookedAt > LOOK_EVERY then
			visitor.lookedAt = clock
			task.spawn(renew, guild.asked, false)
		elseif guild.id ~= "" and not open and clock - visitor.lookedAt > LOOK_EVERY then
			visitor.lookedAt = clock -- the DataStore didn't answer on joining
			task.spawn(renew, guild.id, true)
		end
	end
	for id, open in table.clone(guilds) do
		local age = clock - open.readAt
		if not needed(id) then
			guilds[id] = nil
		elseif open.dirty and age > WRITE_EVERY or age > READ_EVERY then
			task.spawn(renew, id, open.dirty)
		end
	end
	publish()
end

-- The server is closing: nothing anyone did here may be lost.
function GuildService.flush()
	for id, open in table.clone(guilds) do
		if open.dirty then
			task.spawn(write, id, nil)
		end
	end
	while writing > 0 do -- also those of players who are just leaving
		task.wait()
	end
end

function GuildService.start()
	if IS_STUDIO then
		local reachable = pcall(function()
			DataStoreService:GetDataStore(GUILDS):GetAsync("probe")
		end)
		if not reachable then
			memory = { [GUILDS] = {}, [NAMES] = {} }
		end
	end
	BattleService.addMode("guild", { begin = begin, settle = settle, leave = leaveBattle })
	SessionService.onReady(welcome)
	Players.PlayerRemoving:Connect(goodbye)
	task.spawn(function()
		while true do
			task.wait(TICK)
			tick()
		end
	end)
end

return GuildService
