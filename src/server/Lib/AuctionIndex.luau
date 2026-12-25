--!strict
-- What people browsing the auction house see. One MemoryStore sorted map for
-- everything that sells alike (a "shelf", Data/Auction.shelf), sorted by price.
-- It is only a copy: a card may be missing or left over, and the listing's
-- record decides. Pure: AuctionService does the MemoryStore calls.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AuctionBook = require("./AuctionBook")
local Data = require(ReplicatedStorage.Shared.Data.Auction)
local Gear = require(ReplicatedStorage.Shared.Data.Gear)
local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)
local Units = require(ReplicatedStorage.Shared.Data.Units)

export type Card = Protocol.MarketCard
-- As small as it can be: MemoryStore gives a game about 1 KB for each player.
-- The key holds the listing's id, the shelf what it is, the sort key the price. `i` is
-- the item, on shelves that hold more than one kind (unique items).
export type Packed = { s: number, n: string, e: number, l: number?, x: string?, p: boolean?, i: string? }

local AuctionIndex = {}

AuctionIndex.DEPTH = 60 -- listings read from one shelf, cheapest or dearest first
AuctionIndex.PAGE = 12

function AuctionIndex.pack(record: AuctionBook.Record): Packed
	local item = record.item
	return {
		s = record.sellerId,
		n = record.sellerName,
		e = record.expiresAt,
		l = item.level,
		x = item.secondary,
		p = if item.paid then true else nil,
		i = if Data.shelf(item) ~= `{item.kind}:{item.id}` then item.id else nil,
	}
end

function AuctionIndex.unpack(shelf: string, id: string, price: number, packed: Packed): Card
	local kind, itemId = string.match(shelf, "^(%u+):(.+)$")
	return {
		id = id,
		sellerId = packed.s,
		sellerName = packed.n,
		price = price,
		expiresAt = packed.e,
		item = {
			kind = kind :: any,
			id = packed.i or itemId :: string,
			paid = packed.p == true,
			level = packed.l,
			secondary = packed.x,
		},
	}
end

-- A newer version of the game may have put a set piece on a shared shelf that this
-- server has never heard of.
function AuctionIndex.known(card: Card): boolean
	return card.item.kind == "COPY" or Gear.byId[card.item.id] ~= nil
end

local function matches(wanted: string, value: string): boolean
	return wanted == "" or wanted == value
end

-- The shelves a filter asks for, in the game's own order. None for a filter
-- that makes no sense.
function AuctionIndex.shelves(filter: Protocol.MarketFilter): { string }
	local out = {}
	if filter.kind == "COPY" then
		for _, unitId in Units.roster do
			local rarity = Units.byId[unitId].rarity
			if Data.COPY_WORTH[rarity] and matches(filter.rarity, rarity) and matches(filter.unit, unitId) then
				table.insert(out, `COPY:{unitId}`)
			end
		end
	elseif filter.kind == "GEAR" then
		for _, defId in Gear.order do
			local def = Gear.byId[defId]
			if matches(filter.slot, def.slot) and matches(filter.quality, def.quality) then
				local shelf = Data.shelf({ kind = "GEAR", id = defId, paid = false })
				if not table.find(out, shelf) then
					table.insert(out, shelf)
				end
			end
		end
	end
	return out
end

-- A cached shelf after we changed the real one. `card` nil takes it off.
function AuctionIndex.patch(cards: { Card }, id: string, card: Card?): { Card }
	local out = {}
	for _, other in cards do
		if other.id ~= id then
			table.insert(out, other)
		end
	end
	if card then
		table.insert(out, card)
	end
	return out
end

-- One page of several shelves put together. `allowed` leaves out what this
-- player may not buy.
function AuctionIndex.page(
	shelves: { { Card } },
	dearest: boolean,
	page: number,
	now: number,
	allowed: (Card) -> boolean
): Protocol.MarketPage
	local all: { Card } = {}
	for _, cards in shelves do
		for _, card in cards do
			if card.expiresAt > now and allowed(card) then
				table.insert(all, card)
			end
		end
	end
	table.sort(all, function(a: Card, b: Card): boolean
		if a.price ~= b.price then
			return if dearest then a.price > b.price else a.price < b.price
		end
		return a.id < b.id
	end)
	local pages = math.max(1, math.ceil(#all / AuctionIndex.PAGE))
	local at = math.clamp(page, 1, pages)
	local first = (at - 1) * AuctionIndex.PAGE + 1
	return {
		cards = table.move(all, first, math.min(#all, first + AuctionIndex.PAGE - 1), 1, {}),
		page = at,
		pages = pages,
		total = #all,
	}
end

---------------------------------------------------------------------------
-- Recent prices
---------------------------------------------------------------------------

export type Sale = { id: string, percent: number } -- listing id, share of the item's worth
export type Sales = { Sale } -- of one shelf, newest first

-- Adds a sale once, however often it is reported.
function AuctionIndex.addSale(old: Sales?, record: AuctionBook.Record): Sales?
	local sales: Sales = old or {}
	for _, sale in sales do
		if sale.id == record.id then
			return nil
		end
	end
	local out: Sales = { { id = record.id, percent = Data.percent(record.item, record.price) } }
	table.move(sales, 1, math.min(#sales, Data.SALES_KEPT - 1), 2, out)
	return out
end

function AuctionIndex.usual(sales: Sales): number?
	local percents = {}
	for _, sale in sales do
		table.insert(percents, sale.percent)
	end
	return Data.middle(percents)
end

return table.freeze(AuctionIndex)
