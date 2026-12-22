--!strict
-- The order of steps that keeps the auction house honest: an item or its Gold is
-- never lost and never there twice, wherever a server stops. Pure: everything
-- that touches Roblox comes in through `Io`, so tests can cut it anywhere.
--
-- What it rests on:
--   * An item leaves the bag for escrow in one profile change, and Gold leaves
--     the wallet for an order in one change. A save has both halves or neither.
--   * The listing's record only hears about them once they are really saved.
--   * The record alone decides the end (Lib/AuctionBook), and asking again gives
--     the same answer.
--   * Escrow and orders empty in the same change that hands over what is owed.
-- So finishing anything half done is always the same: run the step again.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AuctionBook = require("./AuctionBook")
local State = require(ReplicatedStorage.Shared.Meta.State.Auction)
local Types = require(ReplicatedStorage.Shared.Meta.Types)

type Result = Types.Result
type Record = AuctionBook.Record

-- Everything may yield. `false` from `read` and `update` means "don't know": the
-- call may have worked all the same.
export type Io = {
	userId: number,
	name: string,
	now: () -> number,
	auction: () -> State.State?, -- nil once this server has lost the profile
	run: (action: string, args: any) -> Result,
	saved: (check: (State.State) -> boolean) -> boolean, -- waits for a save like that
	read: (listingId: string) -> (boolean, Record?),
	-- Changes the record in one go; the second value is what it is afterwards.
	update: (listingId: string, change: (old: Record?) -> Record?) -> (boolean, Record?),
	mayStart: () -> boolean, -- whether there is budget for one more listing or purchase
	-- Extras. Nothing depends on them.
	shelve: (record: Record) -> (), -- shows it to people browsing
	unshelve: (record: Record) -> (),
	sold: (record: Record) -> (), -- tells the seller and notes the price
	audit: (step: string, record: Record) -> (),
	later: (fn: () -> ()) -> (), -- runs it while the player goes on
}

local AuctionFlow = {}

local function err(code: string): Result
	return { ok = false, err = code }
end

local LOST = err("NOT_READY") -- another server has this profile now, and finishes it

-- Puts what the record says into the profile.
local function mark(io: Io, record: Record)
	local state = if record.state == "ACTIVE" then "LIVE" else record.state
	io.run("Auction.mark", { listingId = record.id, state = state })
end

-- Notes in the record that one side has everything it was owed, once `gone`
-- (escrow or the order) is saved.
local function settleRecord(io: Io, listingId: string, side: "SELLER" | "BUYER", gone: (State.State) -> boolean)
	if not io.saved(gone) then
		return
	end
	local known, record = io.update(listingId, function(old)
		return AuctionBook.settle(old, side, io.now())
	end)
	if known and record then
		io.audit(`SETTLED_{side}`, record)
	end
end

---------------------------------------------------------------------------
-- Selling
---------------------------------------------------------------------------

-- Shows a listing from escrow to everyone, or finds out how it ended.
-- { live } says whether it is known to be in the market.
function AuctionFlow.publish(io: Io, listingId: string): Result
	local auction = io.auction()
	local listing = if auction then auction.escrow[listingId] else nil
	if not listing then
		return LOST
	end
	local inEscrow = function(saved: State.State): boolean
		return saved.escrow[listingId] ~= nil
	end
	if listing.state == "NEW" and not io.saved(inEscrow) then
		return { ok = true, data = { listingId = listingId, live = false } }
	end
	local draft = AuctionBook.draft(listingId, io.userId, io.name, listing)
	local known, record = io.update(listingId, function(old)
		return AuctionBook.publish(old, draft, io.now())
	end)
	if not known or not record then
		return { ok = true, data = { listingId = listingId, live = false } }
	end
	if record.state == "ACTIVE" then
		if listing.state == "NEW" then
			io.audit("LISTED", record)
		end
		io.shelve(record)
	else
		io.audit("ENDED", record)
	end
	mark(io, record)
	return { ok = true, data = { listingId = listingId, live = record.state == "ACTIVE" } }
end

function AuctionFlow.sell(io: Io, uid: string, price: number): Result
	if not io.mayStart() then
		return err("MARKET_BUSY")
	end
	local listed = io.run("Auction.list", { uid = uid, price = price })
	return if listed.ok then AuctionFlow.publish(io, listed.data.listingId) else listed
end

-- Hands over what a finished listing is owed.
function AuctionFlow.collect(io: Io, listingId: string): Result
	local result = io.run("Auction.collect", { listingId = listingId })
	if not result.ok then
		return result
	end
	io.later(function()
		settleRecord(io, listingId, "SELLER", function(saved)
			return saved.escrow[listingId] == nil
		end)
	end)
	return result
end

-- Ends a listing and gives the item back, unless it was sold a moment before.
function AuctionFlow.takeBack(io: Io, listingId: string): Result
	local auction = io.auction()
	local listing = if auction then auction.escrow[listingId] else nil
	if not listing then
		return err("ALREADY_CLAIMED")
	end
	if listing.state == "NEW" or listing.state == "LIVE" then
		local draft = AuctionBook.draft(listingId, io.userId, io.name, listing)
		local known, record = io.update(listingId, function(old)
			return AuctionBook.cancel(old, draft, io.now())
		end)
		if not known or not record then
			return err("TRY_AGAIN")
		end
		io.audit("ENDED", record)
		mark(io, record)
		if record.state ~= "SOLD" then
			io.unshelve(record)
		end
	end
	auction = io.auction()
	listing = if auction then auction.escrow[listingId] else nil
	if listing and listing.state == "SOLD" then
		return err("JUST_SOLD")
	end
	return AuctionFlow.collect(io, listingId)
end

---------------------------------------------------------------------------
-- Buying
---------------------------------------------------------------------------

-- Finishes the open order: the item, or the Gold back with LISTING_GONE. An
-- answer of { pending } means neither is known yet, and it stays open.
function AuctionFlow.settle(io: Io): Result
	local auction = io.auction()
	local order = if auction then auction.order else nil
	if not order then
		return LOST
	end
	local pending: Result = { ok = true, data = { pending = true } }
	local isSaved = io.saved(function(saved)
		return saved.order ~= nil and saved.order.id == order.id
	end)
	if not isSaved then
		return pending
	end
	-- Claiming, and not just looking: an earlier claim may still be on its way,
	-- and after this one it can't change anything.
	local known, record = io.update(order.listingId, function(old)
		return AuctionBook.claim(old, io.userId, order, io.now())
	end)
	if not known then
		return pending
	end
	if not AuctionBook.wonBy(record, order.id) then
		local released = io.run("Auction.release", { orderId = order.id })
		if record then
			io.audit("MISSED", record)
			io.unshelve(record)
		end
		return if released.ok then err("LISTING_GONE") else released
	end
	local sold = record :: Record
	io.audit("SOLD", sold)
	io.unshelve(sold)
	local delivered = io.run("Auction.deliver", { orderId = order.id })
	io.later(function()
		io.sold(sold)
		if delivered.ok then
			settleRecord(io, sold.id, "BUYER", function(saved)
				return saved.order == nil or saved.order.id ~= order.id
			end)
		end
	end)
	return delivered
end

function AuctionFlow.buy(io: Io, listingId: string): Result
	local known, record = io.read(listingId)
	if not known then
		return err("TRY_AGAIN")
	elseif not record then
		return err("LISTING_GONE")
	elseif record.state ~= "ACTIVE" or io.now() >= record.expiresAt then
		io.unshelve(record)
		return err("LISTING_GONE")
	elseif not io.mayStart() then -- after looking, so made-up ids cost nobody a turn
		return err("MARKET_BUSY")
	end
	local reserved = io.run("Auction.reserve", {
		userId = io.userId,
		listingId = listingId,
		sellerId = record.sellerId,
		item = record.item,
		price = record.price,
	})
	if not reserved.ok then
		return reserved
	end
	io.audit("ORDERED", record)
	return AuctionFlow.settle(io)
end

---------------------------------------------------------------------------
-- Picking up where it stopped
---------------------------------------------------------------------------

-- Finishes everything half done and finds out what happened to the listings.
-- Run on joining, on opening the screen and now and then. False if something is
-- still open and another try soon makes sense.
function AuctionFlow.sweep(io: Io): boolean
	local auction = io.auction()
	if not auction then
		return true
	end
	local done = true
	if auction.order then
		local result = AuctionFlow.settle(io)
		done = not (result.ok and result.data.pending)
	end
	for listingId in table.clone(auction.escrow) do
		local current = io.auction()
		local listing = if current then current.escrow[listingId] else nil
		if not listing then
			continue
		elseif listing.state == "NEW" then
			AuctionFlow.publish(io, listingId)
			current = io.auction()
			listing = if current then current.escrow[listingId] else nil
			done = done and (listing == nil or listing.state ~= "NEW")
		elseif listing.state == "LIVE" then
			local known, record = io.read(listingId)
			if not known then
				done = false
			elseif not record or (record.state == "ACTIVE" and io.now() >= record.expiresAt) then
				AuctionFlow.publish(io, listingId)
			elseif record.state == "ACTIVE" then
				io.shelve(record) -- in case the index lost it
			else
				mark(io, record)
			end
		end
	end
	return done
end

return table.freeze(AuctionFlow)
