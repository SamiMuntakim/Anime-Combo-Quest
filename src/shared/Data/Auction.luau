--!strict
-- The auction house's numbers: what an item is roughly worth, the prices a
-- seller may ask, fees and limits. Source:
-- docs/04-economy-and-liveops/auction-house-and-trading.md.

local Economy = require("./Economy")
local Gear = require("./Gear")
local State = require("../Meta/State/Auction")
local Units = require("./Units")

type Goods = State.Goods

local Auction = {
	HOURS = 24, -- how long a listing stays up
	MAX_LISTINGS = 5, -- at once, with those still waiting to be collected

	FEE = 2, -- percent of the price, paid when listing and never given back
	FEE_MIN = 10,
	TAX = 8, -- percent of the price, taken from the seller's Gold

	-- Who may trade, and how much in a day. The limits are there so that spare
	-- accounts can't pour Gold into one.
	MIN_DAYS = 5, -- days played
	DAY_LISTINGS = 10,
	DAY_PURCHASES = 10,
	DAY_SAME_SELLER = 2,

	-- What a buyer is asked to confirm twice: this much, or this share of their Gold.
	BIG_PRICE = 20000,
	BIG_SHARE = 0.5,

	-- Rough worth in Gold. A free player earns about 4,000 a day.
	COPY_WORTH = { LEGENDARY = 10000, MYTHIC = 40000 } :: { [string]: number },
	GEAR_WORTH = { COMMON = 150, RARE = 500, EPIC = 1500, LEGENDARY = 5000, MYTHIC = 20000 } :: { [string]: number },
	ORE_WORTH = 5, -- for each ore in an upgrade; Gold counts in full

	-- The price range, in percent of that worth.
	FLOOR = 50,
	CEILING = 300,

	ITEM_SHELF = "item_",

	SALES_KEPT = 20, -- recent sales the suggested price comes from
	SALES_NEEDED = 3, -- with fewer, it is just the worth
}

-- What sells alike: every copy of one unit, every item of one kind. Unique items of one
-- slot and quality share a shelf: looking at all gear reads every shelf, and those reads
-- are rationed.
function Auction.shelf(item: Goods): string
	local gear = if item.kind == "GEAR" then Gear.byId[item.id] else nil
	if gear and gear.item then
		return `GEAR:{Auction.ITEM_SHELF}{gear.slot}_{gear.quality}`
	end
	return `{item.kind}:{item.id}`
end

function Auction.worth(item: Goods): number
	if item.kind == "COPY" then
		return Auction.COPY_WORTH[Units.byId[item.id].rarity]
	end
	local quality = Gear.byId[item.id].quality
	local worth, times = Auction.GEAR_WORTH[quality], Gear.QUALITY[quality].upgrade or 1
	for level = 1, item.level or 0 do
		local step = Economy.GEAR_UPGRADE[level]
		worth += (step.gold + step.ore * Auction.ORE_WORTH) * times
	end
	return worth
end

-- The lowest and highest price a seller may ask.
function Auction.range(item: Goods): (number, number)
	local worth = Auction.worth(item)
	return worth * Auction.FLOOR // 100, worth * Auction.CEILING // 100
end

-- What to suggest. `percent` is the middle of recent sales, see `middle`.
function Auction.suggest(item: Goods, percent: number?): number
	local low, high = Auction.range(item)
	return math.clamp(Auction.worth(item) * (percent or 100) // 100, low, high)
end

-- A sale as a percentage of the item's worth, so that a +8 blade says something
-- about the price of a +2 one.
function Auction.percent(item: Goods, price: number): number
	return math.round(price * 100 / Auction.worth(item))
end

-- The middle one, which a few odd sales can't move. nil with too few sales.
function Auction.middle(percents: { number }): number?
	if #percents < Auction.SALES_NEEDED then
		return nil
	end
	local sorted = table.clone(percents)
	table.sort(sorted)
	return sorted[(#sorted + 1) // 2]
end

function Auction.fee(price: number): number
	return math.max(Auction.FEE_MIN, price * Auction.FEE // 100)
end

function Auction.payout(price: number): number
	return price - price * Auction.TAX // 100
end

return table.freeze(Auction)
