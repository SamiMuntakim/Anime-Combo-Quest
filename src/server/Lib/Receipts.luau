--!strict
-- The order of steps that makes a Robux purchase safe: give it once, only say
-- "granted" when it is really saved, and survive a crash between any two
-- steps. Pure: everything that touches Roblox comes in through `Io`, so tests
-- can fail each step.
--
-- Every purchase has one archive record that never expires:
--   GIFTING  paid for, on its way to a friend. Written before the friend is
--            told, so a retry always goes to the same friend.
--   GRANTED  done.
--   UNKNOWN  refunded before the purchase itself arrived.

local Receipts = {}

export type Record = {
	state: "GIFTING" | "GRANTED" | "UNKNOWN",
	buyerId: number,
	skuId: string,
	itemSku: string, -- what was handed over; differs from skuId for gifts
	at: number, -- when the buyer's profile got it
	robux: number,
	refunded: boolean,
	friendId: number?,
	fromName: string?,
}

export type Purchase = {
	buyerId: number,
	skuId: string,
	itemSku: string,
	isGift: boolean,
	robux: number,
}

-- One gift somebody started, saved just before the Roblox prompt opens. A buyer
-- can have several of one product at once: a payment may be a day late, and by
-- then the same thing can be on its way to someone else. A receipt doesn't say
-- which gift it is for, so it claims one (`claim`). They cost the same and give
-- the same, so every friend gets theirs in the end, whatever the order.
export type Gift = {
	id: string,
	friendId: number,
	fromName: string,
	at: number,
	paid: boolean, -- Roblox's prompt said so
	claimedBy: string?, -- the purchase it belongs to
}
export type Gifts = { Gift } -- of one buyer and product, oldest first

-- Each step may yield. A failed step returns false (or nil) and is safe to run
-- again.
export type Io = {
	readArchive: () -> (boolean, Record?),
	updateArchive: (change: (old: Record?) -> Record) -> Record?,
	claimGift: () -> (boolean, Gift?), -- see claim
	settleGift: () -> (), -- see settle
	grant: () -> number?, -- into the buyer's profile, once; when it was granted
	recordGift: () -> number?, -- notes in the buyer's profile that they sent it
	confirmSaved: () -> boolean,
	sendGift: (friendId: number, fromName: string) -> boolean,
	refund: (record: Record) -> (), -- it was refunded while we were granting
}

export type Outcome = "GRANTED" | "RETRY"

local function record(purchase: Purchase, state: "GIFTING" | "GRANTED", at: number, old: Record?): Record
	return {
		state = state,
		buyerId = purchase.buyerId,
		skuId = purchase.skuId,
		itemSku = purchase.itemSku,
		at = at,
		robux = purchase.robux,
		refunded = if old then old.refunded else false,
		friendId = if old then old.friendId else nil,
		fromName = if old then old.fromName else nil,
	}
end

-- Returns the outcome and the step that stopped it.
function Receipts.process(purchase: Purchase, io: Io): (Outcome, string?)
	local read, known = io.readArchive()
	if not read then
		return "RETRY", "READ_ARCHIVE"
	end
	if known and (known.refunded or known.state == "GRANTED") then
		if purchase.isGift and known.state == "UNKNOWN" then
			io.claimGift() -- refunded before it arrived: its gift isn't open anymore
			io.settleGift()
		end
		return "GRANTED", nil
	end

	if purchase.isGift then
		if not known then
			local ok, gift = io.claimGift()
			if not ok then
				return "RETRY", "CLAIM_GIFT"
			end
			if gift then
				known = io.updateArchive(function(old)
					local new = record(purchase, "GIFTING", gift.at, old)
					new.friendId = gift.friendId
					new.fromName = gift.fromName
					return new
				end)
				if not known then
					return "RETRY", "WRITE_ARCHIVE"
				end
			end
		end
		if known then
			io.settleGift() -- the archive knows the friend now
			if known.refunded then
				return "GRANTED", nil
			end
		end
	end

	-- A gift with no friend on record is granted to the buyer, as a voucher.
	local friendId = if known then known.friendId else nil
	local at = if friendId then io.recordGift() else io.grant()
	if not at then
		return "RETRY", "GRANT"
	end
	if not io.confirmSaved() then
		return "RETRY", "CONFIRM_SAVED"
	end
	if friendId and not io.sendGift(friendId, (known :: Record).fromName or "a friend") then
		return "RETRY", "SEND_GIFT"
	end
	local final = io.updateArchive(function(old)
		return record(purchase, "GRANTED", at, old)
	end)
	if not final then
		return "RETRY", "WRITE_ARCHIVE"
	end
	if final.refunded then
		io.refund(final)
	end
	return "GRANTED", nil
end

-- The archive record after a refund. Keeps everything known about the purchase.
function Receipts.refunded(old: Record?, buyerId: number, now: number): Record
	if old then
		local new = table.clone(old)
		new.refunded = true
		return new
	end
	return {
		state = "UNKNOWN",
		buyerId = buyerId,
		skuId = "",
		itemSku = "",
		at = now,
		robux = 0,
		refunded = true,
	}
end

export type Refund = { userId: number, skuId: string?, at: number? }

-- Whose profile has to change for a refunded purchase. skuId is only sent for
-- something that was really handed over; without it the profile just remembers
-- to ignore the purchase if it still arrives.
function Receipts.refundTargets(refunded: Record): { Refund }
	if refunded.state ~= "GRANTED" then
		local out: { Refund } = { { userId = refunded.buyerId } }
		if refunded.friendId then
			table.insert(out, { userId = refunded.friendId })
		end
		return out
	end
	if refunded.friendId then
		return {
			{ userId = refunded.buyerId, skuId = refunded.skuId, at = refunded.at },
			{ userId = refunded.friendId, skuId = refunded.itemSku, at = refunded.at },
		}
	end
	return { { userId = refunded.buyerId, skuId = refunded.itemSku, at = refunded.at } }
end

local DAY = 86400
local UNPAID_KEPT, PAID_KEPT = 7 * DAY, 60 * DAY
local MAX_GIFTS = 20

local function find(gifts: Gifts?, key: "id" | "claimedBy", value: string): number?
	for i, gift in gifts or {} do
		if (gift :: any)[key] == value then
			return i
		end
	end
	return nil
end

-- These five return the new list, or nil to leave it as it is. A DataStore may
-- run one twice, so doing it again never changes anything.

function Receipts.open(old: Gifts?, id: string, friendId: number, fromName: string, now: number): Gifts?
	if find(old, "id", id) then
		return nil
	end
	local new: Gifts = {}
	for _, gift in old or {} do
		if now - gift.at < (if gift.paid then PAID_KEPT else UNPAID_KEPT) then
			table.insert(new, gift)
		end
	end
	if #new >= MAX_GIFTS then
		table.remove(new, 1)
	end
	table.insert(new, { id = id, friendId = friendId, fromName = fromName, at = now, paid = false })
	return new
end

function Receipts.cancel(old: Gifts?, id: string): Gifts?
	local at = find(old, "id", id)
	if not at or (old :: Gifts)[at].claimedBy then
		return nil
	end
	local new = table.clone(old :: Gifts)
	table.remove(new, at)
	return new
end

function Receipts.markPaid(old: Gifts?, id: string): Gifts?
	local at = find(old, "id", id)
	if not at or (old :: Gifts)[at].paid then
		return nil
	end
	local new = table.clone(old :: Gifts)
	new[at] = table.clone(new[at])
	new[at].paid = true
	return new
end

-- Gives a purchase its gift: the oldest one known to be paid, else the newest.
-- Also returns that gift, nil if none is open.
function Receipts.claim(old: Gifts?, purchaseId: string): (Gifts?, Gift?)
	local mine = find(old, "claimedBy", purchaseId)
	if mine then
		return nil, (old :: Gifts)[mine]
	end
	local paid: number?, newest: number? = nil, nil
	for i, gift in old or {} do
		if not gift.claimedBy then
			newest = i
			if gift.paid and not paid then
				paid = i
			end
		end
	end
	local at = paid or newest
	if not at then
		return nil, nil
	end
	local new = table.clone(old :: Gifts)
	new[at] = table.clone(new[at])
	new[at].claimedBy = purchaseId
	return new, new[at]
end

-- The purchase's archive record holds the friend, so its gift can go.
function Receipts.settle(old: Gifts?, purchaseId: string): Gifts?
	local at = find(old, "claimedBy", purchaseId)
	if not at then
		return nil
	end
	local new = table.clone(old :: Gifts)
	table.remove(new, at)
	return new
end

-- May someone at `buyer` price level send a gift to `friend`? Otherwise a
-- cheaper region could buy for a more expensive one.
function Receipts.priceLevelsAllow(buyer: number?, friend: number?): boolean
	return buyer ~= nil and friend ~= nil and buyer >= friend
end

return table.freeze(Receipts)
