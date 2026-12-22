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

-- Who a gift is for, saved just before the Roblox prompt opens. `count` is how
-- many of them were started and not paid or cancelled yet: a buyer can send the
-- same friend the same thing twice before the first receipt arrives.
export type Intent = { friendId: number, fromName: string, at: number, count: number? }

-- Each step may yield. A failed step returns false (or nil) and is safe to run
-- again.
export type Io = {
	readArchive: () -> (boolean, Record?),
	updateArchive: (change: (old: Record?) -> Record) -> Record?,
	readIntent: () -> (boolean, Intent?),
	clearIntent: () -> (), -- this payment used one, see closeIntent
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
		return "GRANTED", nil
	end

	if purchase.isGift and not known then
		local ok, intent = io.readIntent()
		if not ok then
			return "RETRY", "READ_INTENT"
		end
		if intent and (intent.count or 1) > 0 then
			known = io.updateArchive(function(old)
				local new = record(purchase, "GIFTING", intent.at, old)
				new.friendId = intent.friendId
				new.fromName = intent.fromName
				return new
			end)
			if not known then
				return "RETRY", "WRITE_ARCHIVE"
			elseif known.refunded then
				return "GRANTED", nil
			end
			io.clearIntent()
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

-- One gift checkout at a time for each buyer and product, so a payment can't
-- end up with the wrong friend. One left behind by a crash goes stale.
local INTENT_STALE = 3600

function Receipts.canOpenIntent(old: Intent?, friendId: number, now: number): boolean
	return old == nil or (old.count or 1) <= 0 or old.friendId == friendId or now - old.at >= INTENT_STALE
end

function Receipts.openIntent(old: Intent?, friendId: number, fromName: string, now: number): Intent
	local open = if old and old.friendId == friendId then old.count or 1 else 0
	return { friendId = friendId, fromName = fromName, at = now, count = open + 1 }
end

-- One gift was paid or cancelled. Counting down instead of deleting keeps one
-- that was started in the same moment.
function Receipts.closeIntent(old: Intent?): Intent?
	if not old then
		return nil
	end
	local new = table.clone(old)
	new.count = math.max(0, (old.count or 1) - 1)
	return new
end

-- May someone at `buyer` price level send a gift to `friend`? Otherwise a
-- cheaper region could buy for a more expensive one.
function Receipts.priceLevelsAllow(buyer: number?, friend: number?): boolean
	return buyer ~= nil and friend ~= nil and buyer >= friend
end

return table.freeze(Receipts)
