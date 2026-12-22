--!strict
-- One listing as everyone sees it: a record in a DataStore, one key each, which
-- is the only truth about who gets what. Pure. Every function here is the inside
-- of an UpdateAsync: it gets the record as it is and returns the new one, or nil
-- to leave it alone. All of them may run any number of times.
--
--   (nothing) ─► ACTIVE ─┬─► SOLD ──────┐
--         └──────┐       ├─► CANCELLED ─┼─► settled (both sides are saved)
--                └───────┴─► EXPIRED ───┘
--
-- Nothing ever goes back to ACTIVE and no record is deleted, so a call that
-- arrives late can't bring a listing back to life.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local State = require(ReplicatedStorage.Shared.Meta.State.Auction)

export type Record = {
	id: string,
	sellerId: number,
	sellerName: string,
	item: State.Item,
	price: number,
	listedAt: number,
	expiresAt: number,
	state: "ACTIVE" | "SOLD" | "CANCELLED" | "EXPIRED",
	endedAt: number?,
	buyerId: number?,
	orderId: string?, -- the one purchase that got it
	sellerDone: number?, -- when the seller's save had the Gold, or the item again
	buyerDone: number?, -- when the buyer's save had the item
}

local AuctionBook = {}

-- A record for something in the seller's escrow.
function AuctionBook.draft(listingId: string, sellerId: number, sellerName: string, listing: State.Listing): Record
	return {
		id = listingId,
		sellerId = sellerId,
		sellerName = sellerName,
		item = listing.item,
		price = listing.price,
		listedAt = listing.listedAt,
		expiresAt = listing.expiresAt,
		state = "ACTIVE",
	}
end

local function ended(record: Record, state: "SOLD" | "CANCELLED" | "EXPIRED", now: number): Record
	local new = table.clone(record)
	new.state, new.endedAt = state, now
	return new
end

-- Brings the record up to date with the clock, and makes it if it isn't there.
function AuctionBook.publish(old: Record?, draft: Record, now: number): Record?
	local record = old or draft
	if record.state == "ACTIVE" and now >= record.expiresAt then
		return ended(record, "EXPIRED", now)
	end
	return if old then nil else draft
end

-- The seller wants the item back. Without a record this leaves one behind, so a
-- publish still on its way finds the listing closed.
function AuctionBook.cancel(old: Record?, draft: Record, now: number): Record?
	local record = old or draft
	if record.state ~= "ACTIVE" then
		return nil
	end
	return ended(record, if now >= record.expiresAt then "EXPIRED" else "CANCELLED", now)
end

-- Sells it to this order, if it is still for sale. Whatever comes out, the order
-- is decided: either it has the listing, or it never will. (A buyer has read the
-- record before ordering, so it is always there.)
function AuctionBook.claim(old: Record?, buyerId: number, order: State.Order, now: number): Record?
	if not old or old.state ~= "ACTIVE" then
		return nil
	elseif now >= old.expiresAt then
		return ended(old, "EXPIRED", now)
	elseif old.price ~= order.price or old.sellerId == buyerId then
		return nil
	end
	local sold = ended(old, "SOLD", now)
	sold.buyerId, sold.orderId = buyerId, order.id
	return sold
end

function AuctionBook.wonBy(record: Record?, orderId: string): boolean
	return record ~= nil and record.state == "SOLD" and record.orderId == orderId
end

function AuctionBook.settle(old: Record?, side: "SELLER" | "BUYER", now: number): Record?
	local key = if side == "SELLER" then "sellerDone" else "buyerDone"
	if not old or old.state == "ACTIVE" or (old :: any)[key] then
		return nil
	end
	local new: any = table.clone(old)
	new[key] = now
	return new
end

-- One line for the server log, the same for every step so they can be searched.
function AuctionBook.audit(step: string, record: Record): string
	local item = record.item
	return `[Auction] {step} listing={record.id} state={record.state} item={item.kind}:{item.id}:{item.uid}`
		.. ` price={record.price} seller={record.sellerId} buyer={record.buyerId or "-"}`
		.. ` order={record.orderId or "-"} paid={item.paid} origin={item.origin}`
end

return table.freeze(AuctionBook)
