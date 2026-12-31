--!strict
-- Auction house, the profile side: what may be sold and bought, escrow, orders,
-- payouts and daily limits. The listings other players see are records outside
-- any profile (server Lib/AuctionBook); AuctionService runs these actions in the
-- order that keeps both sides true (Lib/AuctionFlow).

local Calendar = require("../Calendar")
local Counters = require("../Counters")
local Data = require("../../Data/Auction")
local Ftue = require("./Ftue")
local Gear = require("./Gear")
local GearData = require("../../Data/Gear")
local Ledger = require("../Ledger")
local State = require("../State/Auction")
local Table = require("../Table")
local Types = require("../Types")
local Units = require("../../Data/Units")
local Upgrades = require("../Upgrades")

type Profile = Types.Profile
type Ctx = Types.Ctx
type Result = Types.Result
type Goods = State.Goods
type Item = State.Item

-- What a bought item turns into. "GEAR" goes into the bag.
export type Outcome = { kind: "NEW" | "COPY" | "GEAR", useful: boolean? } -- useful: a copy the unit still has room for

local Auction = {}

local function err(code: string): Result
	return { ok = false, err = code }
end

local function count(t: { [string]: any }): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end

-- See ROLLERS in Meta/init.
function Auction.refresh(p: Profile, ctx: Ctx)
	local day = Calendar.day(ctx.now)
	if p.auction.today.day ~= day then
		p.auction.today = { day = day, listed = 0, bought = 0, sellers = {} }
	end
end

---------------------------------------------------------------------------
-- Rules, for the screens too
---------------------------------------------------------------------------

function Auction.itemName(item: Goods): string
	return if item.kind == "COPY" then Units.byId[item.id].name else GearData.byId[item.id].name
end

-- Days this account still has to play before it may trade; 0 when it may.
function Auction.daysLeft(p: Profile): number
	return math.max(0, Data.MIN_DAYS - Counters.get(p, "life", "DAYS_PLAYED"))
end

-- Why new listings and purchases are refused right now. AUCTION_OPEN is the
-- kill switch: with it off, items and Gold can still be collected.
function Auction.closed(p: Profile, ctx: Ctx): string?
	if not ctx.flags.AUCTION then
		return "FEATURE_OFF"
	elseif not Ftue.unlocked(p, "AUCTION") then
		return "AUCTION_LOCKED"
	elseif not ctx.flags.AUCTION_OPEN then
		return "MARKET_CLOSED"
	elseif Auction.daysLeft(p) > 0 then
		return "TRADER_TOO_NEW"
	end
	return nil
end

-- Roblox decides who may trade what Robux paid for.
function Auction.maySell(ctx: Ctx, paid: boolean): boolean
	return not paid or ctx.canTrade
end

function Auction.mayBuy(ctx: Ctx, paid: boolean): boolean
	return not paid or (ctx.canTrade and not ctx.restricted)
end

-- Why this item can't be sold; nil if it can.
function Auction.keeps(p: Profile, ctx: Ctx, uid: string): string?
	local gear, copy = p.gear[uid], p.copies[uid]
	if not gear and not copy then
		return "ITEM_NOT_FOUND"
	elseif gear and gear.bound then
		return "ITEM_BOUND"
	elseif gear and Gear.wearers(p)[uid] then
		return "GEAR_EQUIPPED"
	elseif gear and gear.favorite then
		return "GEAR_FAVORITE"
	elseif copy and not Data.COPY_WORTH[Units.byId[copy.unitId].rarity] then
		return "COPY_NOT_SOLD"
	elseif not Auction.maySell(ctx, if gear then gear.paidDerived else copy.paid) then
		return "TRADE_RESTRICTED"
	end
	return nil
end

-- Everything that can be sold: extra copies first, then gear, most worth first.
function Auction.sellable(p: Profile, ctx: Ctx): { Item }
	local out: { Item } = {}
	for _, bag in { p.copies :: any, p.gear :: any } do
		for uid in bag do
			if not Auction.keeps(p, ctx, uid) then
				table.insert(out, Ledger.item(p, uid) :: Item)
			end
		end
	end
	table.sort(out, function(a: Item, b: Item): boolean
		local worthA, worthB = Data.worth(a), Data.worth(b)
		if a.kind ~= b.kind then
			return a.kind == "COPY"
		elseif worthA ~= worthB then
			return worthA > worthB
		end
		return a.uid < b.uid
	end)
	return out
end

-- What buying this would do for the player, to say so before they pay.
function Auction.outcome(p: Profile, item: Goods): Outcome
	if item.kind == "GEAR" then
		return { kind = "GEAR" }
	elseif not p.roster[item.id] then
		return { kind = "NEW" }
	end
	return { kind = "COPY", useful = Upgrades.needsCopy(p, item.id) }
end

-- Is this a price to ask twice about?
function Auction.isBig(p: Profile, price: number): boolean
	return price >= Data.BIG_PRICE or price >= p.wallet.GOLD * Data.BIG_SHARE
end

-- What a listing is now, on a client whose copy may be a little behind.
function Auction.status(listing: State.Listing, now: number): "SELLING" | "SOLD" | "BACK"
	if listing.state == "SOLD" then
		return "SOLD"
	elseif listing.state == "CANCELLED" or listing.state == "EXPIRED" or now >= listing.expiresAt then
		return "BACK"
	end
	return "SELLING"
end

-- The player's listing ids: Gold to collect, items to take back, then the rest.
function Auction.listings(p: Profile, now: number): { string }
	local rank: { [string]: number } = { SOLD = 1, BACK = 2, SELLING = 3 }
	local ids = Table.sortedKeys(p.auction.escrow)
	table.sort(ids, function(a: string, b: string): boolean
		local x, y = p.auction.escrow[a], p.auction.escrow[b]
		local rankA, rankB = rank[Auction.status(x, now)], rank[Auction.status(y, now)]
		if rankA ~= rankB then
			return rankA < rankB
		elseif x.listedAt ~= y.listedAt then
			return x.listedAt > y.listedAt
		end
		return a < b
	end)
	return ids
end

-- Something is waiting to be collected: the red dot.
function Auction.waiting(p: Profile, now: number): boolean
	for _, listing in p.auction.escrow do
		if Auction.status(listing, now) ~= "SELLING" then
			return true
		end
	end
	return false
end

-- Why this item can't be bought right now; nil if it can. `sellerId` and
-- `userId` are Roblox user ids.
function Auction.canBuy(p: Profile, ctx: Ctx, userId: number, sellerId: number, item: Goods, price: number): string?
	local today = p.auction.today
	local closed = Auction.closed(p, ctx)
	if closed then
		return closed
	elseif sellerId == userId then
		return "OWN_LISTING"
	elseif not Auction.mayBuy(ctx, item.paid) then
		return "TRADE_RESTRICTED"
	elseif p.auction.order then
		return "ORDER_PENDING"
	elseif today.bought >= Data.DAY_PURCHASES then
		return "BUY_LIMIT"
	elseif (today.sellers[tostring(sellerId)] or 0) >= Data.DAY_SAME_SELLER then
		return "SELLER_LIMIT"
	elseif item.kind == "GEAR" and Ledger.gearCount(p) >= Ledger.gearCapacity(ctx) then
		return "GEAR_BAG_FULL"
	elseif not Ledger.has(p, "GOLD", price) then
		return "NOT_ENOUGH_GOLD"
	end
	return nil
end

---------------------------------------------------------------------------
-- Actions. All of them are steps of AuctionFlow, so only the server calls them.
---------------------------------------------------------------------------

local function log(ctx: Ctx, name: string, item: Item, price: number)
	table.insert(ctx.log, {
		name = name,
		fields = { kind = item.kind, item = item.id, paid = item.paid, value = price },
	})
end

-- Moves the item from the bag into escrow and takes the fee.
local function list(p: Profile, ctx: Ctx, args: any): Result
	local price: number = args.price
	local refused = Auction.closed(p, ctx) or Auction.keeps(p, ctx, args.uid)
	if refused then
		return err(refused)
	elseif count(p.auction.escrow) >= Data.MAX_LISTINGS then
		return err("LISTINGS_FULL")
	elseif p.auction.today.listed >= Data.DAY_LISTINGS then
		return err("SELL_LIMIT")
	end
	local low, high = Data.range(Ledger.item(p, args.uid) :: Item)
	if price % 1 ~= 0 or price < low or price > high then
		return err("BAD_PRICE")
	elseif not Ledger.spend(p, ctx, { GOLD = Data.fee(price) }, "auction_fee") then
		return err("NOT_ENOUGH_GOLD")
	end
	local listingId = ctx.newId()
	local listing: State.Listing = {
		item = Ledger.takeItem(p, ctx, args.uid, "auction"),
		price = price,
		payout = Data.payout(price),
		listedAt = ctx.now,
		expiresAt = ctx.now + Data.HOURS * Calendar.HOUR,
		state = "NEW",
	}
	p.auction.escrow[listingId] = listing
	p.auction.today.listed += 1
	log(ctx, "auction_listed", listing.item, price)
	return { ok = true, data = { listingId = listingId } }
end

-- Notes what the listing's record says. An end state is final.
local function mark(p: Profile, _ctx: Ctx, args: any): Result
	local listing = p.auction.escrow[args.listingId]
	if listing and (listing.state == "NEW" or listing.state == "LIVE") then
		listing.state = args.state
	end
	return { ok = true, data = {} }
end

-- Ends a finished listing: Gold for a sold item, otherwise the item itself.
local function collect(p: Profile, ctx: Ctx, args: any): Result
	local listing = p.auction.escrow[args.listingId]
	if not listing then
		return err("ALREADY_CLAIMED")
	elseif listing.state == "NEW" or listing.state == "LIVE" then
		return err("NOT_FINISHED")
	end
	p.auction.escrow[args.listingId] = nil
	if listing.state == "SOLD" then
		log(ctx, "auction_paid", listing.item, listing.price)
		Ledger.grant(p, ctx, { resources = { GOLD = listing.payout } }, "auction_sale")
		return { ok = true, data = { gold = listing.payout, item = listing.item } }
	end
	log(ctx, "auction_returned", listing.item, listing.price)
	Ledger.putItem(p, ctx, listing.item, "auction_return", true)
	return { ok = true, data = { item = listing.item } }
end

-- Sets the Gold for a purchase aside.
local function reserve(p: Profile, ctx: Ctx, args: any): Result
	local item: Item = args.item
	local refused = Auction.canBuy(p, ctx, args.userId, args.sellerId, item, args.price)
	if refused then
		return err(refused)
	end
	Ledger.hold(p, ctx, args.price, "auction_buy")
	local order: State.Order = {
		id = ctx.newId(),
		listingId = args.listingId,
		sellerId = args.sellerId,
		item = item,
		price = args.price,
		at = ctx.now,
	}
	local today, seller = p.auction.today, tostring(args.sellerId)
	p.auction.order = order
	today.bought += 1
	today.sellers[seller] = (today.sellers[seller] or 0) + 1
	return { ok = true, data = { orderId = order.id } }
end

-- The listing is ours: the item takes the place of the Gold.
local function deliver(p: Profile, ctx: Ctx, args: any): Result
	local order = p.auction.order
	if not order or order.id ~= args.orderId then
		return err("ALREADY_CLAIMED")
	end
	p.auction.order = nil
	log(ctx, "auction_bought", order.item, order.price)
	local added = Ledger.putItem(p, ctx, order.item, "auction", false)
	return { ok = true, data = { item = order.item, price = order.price, added = added } }
end

-- Someone else was faster, or the listing ended: the Gold comes back.
local function release(p: Profile, ctx: Ctx, args: any): Result
	local order = p.auction.order
	if not order or order.id ~= args.orderId then
		return err("ALREADY_CLAIMED")
	end
	p.auction.order = nil
	local today, seller = p.auction.today, tostring(order.sellerId)
	if today.day == Calendar.day(order.at) then
		today.bought -= 1
		today.sellers[seller] -= 1
	end
	log(ctx, "auction_missed", order.item, order.price)
	Ledger.grant(p, ctx, { resources = { GOLD = order.price } }, "auction_refund")
	return { ok = true, data = { gold = order.price } }
end

Auction.actions = {
	list = { internal = true, args = { uid = "string", price = "number" }, run = list },
	mark = { internal = true, args = { listingId = "string", state = "string" }, run = mark },
	collect = { internal = true, args = { listingId = "string" }, run = collect },
	reserve = {
		internal = true,
		args = { userId = "data", listingId = "string", sellerId = "data", item = "data", price = "number" },
		run = reserve,
	},
	deliver = { internal = true, args = { orderId = "string" }, run = deliver },
	release = { internal = true, args = { orderId = "string" }, run = release },
} :: { [string]: Types.Action }

return Auction
