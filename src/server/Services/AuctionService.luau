--!strict
-- The auction house on the server: DataStores for the listings, MemoryStore for
-- browsing them, and the budget for both. What happens in which order is in
-- Lib/AuctionFlow, what a listing's record may become in Lib/AuctionBook, and
-- the rules for players in Meta/Domains/Auction.
--
-- In Studio without DataStore access all of it stays in memory.

local DataStoreService = game:GetService("DataStoreService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Auction = require(ReplicatedStorage.Shared.Meta.Domains.Auction)
local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)
local Table = require(ReplicatedStorage.Shared.Meta.Table)
local Types = require(ReplicatedStorage.Shared.Meta.Types)

local AuctionBook = require("../Lib/AuctionBook")
local AuctionFlow = require("../Lib/AuctionFlow")
local AuctionIndex = require("../Lib/AuctionIndex")
local Data = require(ReplicatedStorage.Shared.Data.Auction)
local RateLimiter = require("../Lib/RateLimiter")
local SessionService = require("./SessionService")

type Result = Types.Result
type Record = AuctionBook.Record
type Card = AuctionIndex.Card
type Trader = {
	busy: boolean,
	sweptAt: number,
	open: boolean, -- something is half done
}

local IS_STUDIO = RunService:IsStudio()
local PREFIX = if IS_STUDIO then "Studio" else ""
local LISTINGS, PRICES = PREFIX .. "AuctionListings", PREFIX .. "AuctionPrices"
local ATTEMPTS = 3
local CARDS_FRESH = 30 -- seconds a shelf is shown before it is read again
local CARDS_RETRY = 10 -- after a read that failed
local PRICES_FRESH = 300
local RETRY_EVERY = 60 -- for anything half done
local LOOK_EVERY = 300 -- at a player's listings that are simply up
local SYNC_EVERY = 20 -- when they keep opening the screen
local OWN_STARTS = { rate = 2 / 60, burst = 6 } -- listings and purchases of one player
local PATIENCE = 8 -- seconds
local NEWS = 120 -- a sale this many seconds ago is still news

local AuctionService = {}

local traders: { [Player]: Trader } = {}
local shelves: { [string]: { cards: { Card }?, readAt: number } } = {} -- "<shelf>/CHEAP" or "/DEAR"
local reading: { [string]: boolean } = {}
local usual: { [string]: { percent: number?, readAt: number } } = {} -- by shelf
local budget = RateLimiter.new() -- of the server, and of each user id ("own/1")

local function err(code: string): Result
	return { ok = false, err = code }
end

local function now(): number
	return math.floor(workspace:GetServerTimeNow())
end

---------------------------------------------------------------------------
-- Budget. Roblox allows each server 60 + 40 per player DataStore writes a minute
-- and the whole game 300 + 20 per player, saves included, and the whole game
-- 1,000 + 120 per player MemoryStore units, where every listing read is one.
---------------------------------------------------------------------------

-- A listing or a purchase is about five writes from start to end, so only the
-- start is ever refused: what has begun is always finished.
-- Each player has a share of their own, so nobody can use it all up.
local function mayStart(userId: number): boolean
	local rate = (6 + 2 * #Players:GetPlayers()) / 60
	return RateLimiter.takeBoth(budget, `own/{userId}`, OWN_STARTS, "start", { rate = rate, burst = 10 }, os.clock())
end

local function mayReadShelf(): boolean
	local rate = (10 + #Players:GetPlayers()) / 60
	return RateLimiter.take(budget, "shelf", { rate = rate, burst = 20 }, os.clock())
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

-- `change` gets the value as it is and returns the new one, or nil to leave it.
-- Answers with the value as it is afterwards.
local function update(store: string, key: string, change: (old: any) -> any, attempts: number): (boolean, any)
	local after: any = nil
	local function transform(old: any): any
		local new = change(old)
		after = if new == nil then old else new
		return new
	end
	if memory then
		local new = transform(Table.clone(memory[store][key]))
		if new ~= nil then
			memory[store][key] = Table.clone(new)
		end
		return true, after
	end
	for attempt = 1, attempts do
		local ok = pcall(function()
			DataStoreService:GetDataStore(store):UpdateAsync(key, function(old)
				return transform(old)
			end)
		end)
		if ok then
			return true, after
		elseif attempt < attempts then
			task.wait(2 ^ (attempt - 1))
		end
	end
	return false, nil
end

---------------------------------------------------------------------------
-- The index
---------------------------------------------------------------------------

local function map(shelf: string): any
	return MemoryStoreService:GetSortedMap(`{PREFIX}Auction:{shelf}`)
end

-- Our own copies of the shelf change at once, so sellers see their listing and
-- nobody here is shown one that is gone.
local function patch(shelf: string, id: string, card: Card?)
	for _, order in { "CHEAP", "DEAR" } do
		local key = `{shelf}/{order}`
		if memory and not shelves[key] then
			shelves[key] = { cards = {}, readAt = 0 } -- then these are the index
		end
		local known = shelves[key]
		if known and known.cards then
			known.cards = AuctionIndex.patch(known.cards, id, card)
		end
	end
end

local function shelve(record: Record)
	local shelf, packed = Data.shelf(record.item), AuctionIndex.pack(record)
	local left = record.expiresAt - now()
	if left <= 0 then
		return
	end
	patch(shelf, record.id, AuctionIndex.unpack(shelf, record.id, record.price, packed))
	if not memory then
		pcall(function()
			map(shelf):SetAsync(record.id, packed, left, record.price)
		end)
	end
end

local function unshelve(record: Record)
	local shelf = Data.shelf(record.item)
	patch(shelf, record.id, nil)
	if not memory then
		pcall(function()
			map(shelf):RemoveAsync(record.id)
		end)
	end
end

local function readShelf(key: string, shelf: string, dearest: boolean)
	local known = shelves[key]
	local cards: { Card }? = if known then known.cards else nil
	if memory or known and os.clock() - known.readAt < CARDS_FRESH then
		return
	elseif reading[key] then
		while reading[key] do
			task.wait()
		end
		return
	elseif not mayReadShelf() then
		return -- the old list is better than none
	end
	reading[key] = true
	local ok, rows = pcall(function()
		return map(shelf):GetRangeAsync(
			if dearest then Enum.SortDirection.Descending else Enum.SortDirection.Ascending,
			AuctionIndex.DEPTH
		)
	end)
	if ok then
		local fresh: { Card } = {}
		for _, row in rows do
			local card = AuctionIndex.unpack(shelf, row.key, row.sortKey, row.value)
			if AuctionIndex.known(card) then
				table.insert(fresh, card)
			end
		end
		cards = fresh
	end
	shelves[key] = {
		cards = cards,
		readAt = if ok then os.clock() else os.clock() - CARDS_FRESH + CARDS_RETRY,
	}
	reading[key] = nil
end

---------------------------------------------------------------------------
-- What the flow does for one player
---------------------------------------------------------------------------

local function audit(step: string, record: Record)
	print(AuctionBook.audit(step, record))
end

-- Called by the buyer's server. If it stops before this, the seller finds out
-- the next time their listings are looked at.
local function sold(record: Record)
	SessionService.sendMessage(record.sellerId, {
		kind = "AUCTION_SOLD",
		listingId = record.id,
		at = record.endedAt,
	})
	update(PRICES, Data.shelf(record.item), function(old)
		return AuctionIndex.addSale(old, record)
	end, 1)
end

local function ioFor(player: Player): AuctionFlow.Io
	return {
		userId = player.UserId,
		name = player.DisplayName,
		now = now,
		auction = function()
			local session = SessionService.get(player)
			return if session then session.profile.auction else nil
		end,
		run = function(action, args)
			return SessionService.run(player, action, args)
		end,
		saved = function(check)
			return SessionService.confirmSaved(player, function(profile)
				return check(profile.auction)
			end)
		end,
		read = function(listingId)
			return read(LISTINGS, listingId)
		end,
		update = function(listingId, change)
			return update(LISTINGS, listingId, change, ATTEMPTS)
		end,
		mayStart = function()
			return mayStart(player.UserId)
		end,
		shelve = shelve,
		unshelve = unshelve,
		sold = sold,
		audit = audit,
		later = function(fn)
			task.spawn(fn)
		end,
	}
end

-- One thing at a time for each player: requests and the sweeper both come here,
-- and a request waits a moment for the sweeper.
local function alone(player: Player, run: (AuctionFlow.Io, Trader) -> Result): Result
	local trader = traders[player]
	if not trader then
		return err("NOT_READY")
	end
	local deadline = os.clock() + PATIENCE
	while trader.busy do
		if os.clock() > deadline then
			return err("BUSY")
		end
		task.wait()
	end
	trader.busy = true
	local ok, result = xpcall(run, debug.traceback, ioFor(player), trader)
	trader.busy = false
	if not ok then
		warn(`[AuctionService] {result}`)
		trader.open = true
		return err("INTERNAL")
	end
	return result
end

local function sweep(player: Player): Result
	return alone(player, function(io, trader)
		trader.sweptAt = os.clock()
		trader.open = not AuctionFlow.sweep(io)
		return { ok = true, data = {} }
	end)
end

local function hasBusiness(player: Player): boolean
	local session = SessionService.get(player)
	local auction = if session then session.profile.auction else nil
	return auction ~= nil and (auction.order ~= nil or next(auction.escrow) ~= nil)
end

---------------------------------------------------------------------------
-- Requests
---------------------------------------------------------------------------

local function contextOf(player: Player): (Types.Profile?, Types.Ctx?)
	local session, ctx = SessionService.get(player), SessionService.ctx(player)
	return if session then session.profile else nil, ctx
end

local function isOn(player: Player): boolean
	local _, ctx = contextOf(player)
	return ctx ~= nil and ctx.flags.AUCTION == true
end

-- One page of what this player may buy, dearest or cheapest first.
function AuctionService.browse(player: Player, filter: Protocol.MarketFilter, dearest: boolean, page: number): Result
	local p, ctx = contextOf(player)
	if not p or not ctx then
		return err("NOT_READY")
	end
	local closed = Auction.closed(p, ctx)
	if closed and closed ~= "TRADER_TOO_NEW" then -- they may look around
		return err(closed)
	end
	local wanted = AuctionIndex.shelves(filter)
	if #wanted == 0 then
		return err("BAD_ARGS")
	end
	local keys: { string } = {}
	local waiting = #wanted
	for i, shelf in wanted do
		keys[i] = `{shelf}/{if dearest then "DEAR" else "CHEAP"}`
		task.spawn(function()
			readShelf(keys[i], shelf, dearest)
			waiting -= 1
		end)
	end
	while waiting > 0 do
		task.wait()
	end
	local found: { { Card } } = {}
	for _, key in keys do
		local known = shelves[key]
		if known and known.cards then
			table.insert(found, known.cards)
		end
	end
	if #found == 0 and not memory then
		return err("MARKET_BUSY")
	end
	local result = AuctionIndex.page(found, dearest, page, now(), function(card)
		return Auction.mayBuy(ctx, card.item.paid)
	end)
	return { ok = true, data = result }
end

-- What recent sales say about a price, for Data/Auction.suggest.
function AuctionService.price(player: Player, kind: string, id: string): Result
	if not isOn(player) then
		return err("FEATURE_OFF")
	end
	local filter = { kind = kind, rarity = "", unit = "", slot = "", quality = "" }
	local shelf = Data.shelf({ kind = kind, id = id, paid = false } :: any) -- a set piece shares one
	if not table.find(AuctionIndex.shelves(filter), shelf) then
		return err("BAD_ARGS")
	end
	local known = usual[shelf]
	if not known or os.clock() - known.readAt > PRICES_FRESH then
		local ok, sales = read(PRICES, shelf)
		known = {
			percent = if ok then AuctionIndex.usual(sales or {}) elseif known then known.percent else nil,
			readAt = os.clock(),
		}
		usual[shelf] = known
	end
	return { ok = true, data = { percent = known.percent } }
end

function AuctionService.sync(player: Player): Result
	local trader = traders[player]
	if not isOn(player) then
		return err("FEATURE_OFF")
	elseif trader and not trader.busy and hasBusiness(player) and os.clock() - trader.sweptAt > SYNC_EVERY then
		return sweep(player)
	end
	return { ok = true, data = {} }
end

function AuctionService.sell(player: Player, uid: string, price: number): Result
	local p, ctx = contextOf(player)
	local refused: string? = if p and ctx then Auction.closed(p, ctx) or Auction.keeps(p, ctx, uid) else "NOT_READY"
	if refused then
		return err(refused)
	end
	return alone(player, function(io, trader)
		local result = AuctionFlow.sell(io, uid, price)
		if result.ok and not result.data.live then
			trader.open = true
		end
		return result
	end)
end

function AuctionService.buy(player: Player, listingId: string): Result
	local p, ctx = contextOf(player)
	local refused: string? = if p and ctx then Auction.closed(p, ctx) else "NOT_READY"
	if refused then
		return err(refused)
	end
	return alone(player, function(io, trader)
		local result = AuctionFlow.buy(io, listingId)
		if result.ok and result.data.pending then
			trader.open = true
		end
		return result
	end)
end

-- These two work with the kill switch on.
function AuctionService.takeBack(player: Player, listingId: string): Result
	if not isOn(player) then
		return err("FEATURE_OFF")
	end
	return alone(player, function(io)
		return AuctionFlow.takeBack(io, listingId)
	end)
end

function AuctionService.collect(player: Player, listingId: string): Result
	if not isOn(player) then
		return err("FEATURE_OFF")
	end
	return alone(player, function(io)
		return AuctionFlow.collect(io, listingId)
	end)
end

---------------------------------------------------------------------------

local function onSold(player: Player, message: { [string]: any }): boolean
	local session = SessionService.get(player)
	local listing = if session then session.profile.auction.escrow[message.listingId] else nil
	local result = SessionService.run(player, "Auction.mark", { listingId = message.listingId, state = "SOLD" })
	if result.ok and listing and now() - (message.at or 0) < NEWS then
		SessionService.notify(player, {
			kind = "AUCTION_SOLD",
			text = `Your {Auction.itemName(listing.item)} sold! Collect your Gold at the auction house.`,
		})
	end
	return result.ok
end

-- Half-done business is finished whether the auction house is open or not.
local function welcome(player: Player)
	if player.Parent ~= Players then
		return
	end
	traders[player] = { busy = false, sweptAt = os.clock(), open = false }
	if hasBusiness(player) then
		sweep(player)
	end
end

local function openStores()
	if not IS_STUDIO then
		return
	end
	local ok = pcall(function()
		DataStoreService:GetDataStore(LISTINGS):GetAsync("probe")
	end)
	if not ok then
		memory = { [LISTINGS] = {}, [PRICES] = {} }
	end
end

-- Call before SessionService.start: messages can arrive as soon as a save loads.
function AuctionService.start()
	openStores()
	SessionService.onMessage("AUCTION_SOLD", onSold)
	SessionService.onReady(welcome)
	Players.PlayerRemoving:Connect(function(player)
		traders[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(RETRY_EVERY)
			for player, trader in table.clone(traders) do
				if
					not trader.busy
					and hasBusiness(player)
					and (trader.open or os.clock() - trader.sweptAt > LOOK_EVERY)
				then
					task.spawn(sweep, player)
				end
			end
		end
	end)
end

return AuctionService
