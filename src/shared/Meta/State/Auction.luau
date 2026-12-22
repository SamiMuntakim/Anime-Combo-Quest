--!strict
-- Auction house: the part of a saved profile it owns. Saved to a DataStore, so the
-- rules at the top of Meta/Types apply. New fields need a default in `new`.

-- What a buyer has to know about something for sale.
export type Goods = {
	kind: "COPY" | "GEAR",
	id: string, -- unit id or gear id
	paid: boolean, -- Robux may have paid for it: IsPaidItemTradingAllowed applies
	level: number?, -- gear only
	secondary: string?,
}

-- One unit copy or piece of gear outside anyone's bag: in escrow, in a listing
-- or in an order. Keeps its uid and everything known about where it came from.
export type Item = Goods & {
	uid: string,
	origin: string, -- ledger source that made it
	createdAt: number,
}

-- NEW: saved here, not surely in the market yet. LIVE: other players can buy it.
-- The other three come from the listing's own record and never change again.
export type ListingState = "NEW" | "LIVE" | "SOLD" | "CANCELLED" | "EXPIRED"

-- Something this player put up for sale. The item is in here until the Gold or
-- the item itself is collected, which removes the listing in the same step.
export type Listing = {
	item: Item,
	price: number,
	payout: number, -- Gold after the tax, as promised when it was listed
	listedAt: number,
	expiresAt: number,
	state: ListingState,
}

-- A purchase on its way. The Gold is in here until the item takes its place or
-- the seller's listing turns out to be gone.
export type Order = {
	id: string,
	listingId: string,
	sellerId: number,
	item: Item,
	price: number,
	at: number,
}

export type State = {
	escrow: { [string]: Listing }, -- by listing id
	order: Order?, -- one at a time
	today: { day: number, listed: number, bought: number, sellers: { [string]: number } },
}

local Auction = {}

function Auction.new(): State
	return {
		escrow = {},
		order = nil,
		today = { day = -1, listed = 0, bought = 0, sellers = {} },
	}
end

return table.freeze(Auction)
