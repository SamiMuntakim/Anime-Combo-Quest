--!strict
-- Summon banners. A banner says which units it can give, what a pull costs, how
-- likely each rarity is and what is promised; the rules that turn this into odds
-- are in Meta/Domains/Summon.

local Calendar = require("../Meta/Calendar")
local Economy = require("./Economy")
local Units = require("./Units")

export type Banner = {
	id: string,
	name: string,
	units: { string }, -- every unit it can give
	currency: "FREE_GEMS" | "PAID_GEMS",
	pullCost: number, -- of that currency, for one pull
	counts: { number }, -- how many can be pulled at once
	weights: { [string]: number }, -- rarity -> percent
	family: string, -- pity is shared by every banner of a family
	pity: { [string]: number }, -- that rarity or better within N pulls; none if left out
	points: number, -- summon points per pull
	source: string, -- in the ledger
	featured: string?, -- gets half of its rarity's chance
	startsAt: number?, -- UTC seconds, for banners that rotate
	endsAt: number?,
}

local Banners = {}

Banners.FEATURED_SHARE = 0.5
Banners.FEATURED_SECONDS = 4 * Calendar.WEEK
Banners.FEATURED_EPOCH = Calendar.utc(2027, 1, 4) -- a Monday

-- Units a player can get. `previewUnits` adds fixtures and upcoming units for isolated tests.
function Banners.pool(previewUnits: boolean): { string }
	return if previewUnits then Units.order else Units.roster
end

function Banners.obtainable(unitId: string, previewUnits: boolean): boolean
	return table.find(Banners.pool(previewUnits), unitId) ~= nil
end

function Banners.standard(previewUnits: boolean): Banner
	return {
		id = "standard",
		name = "Hero Summon",
		units = Banners.pool(previewUnits),
		currency = "FREE_GEMS",
		pullCost = Economy.PULL_COST,
		counts = { 1, 10 },
		weights = Economy.RARITY_WEIGHT,
		family = "main",
		pity = Economy.PITY,
		points = Economy.POINTS_PER_PULL,
		source = "summon",
	}
end

-- Legendary and Mythic units take turns, four weeks each, in roster order. New
-- units go to the end of the roster, so adding one never changes a turn that
-- already started in the first lap.
function Banners.featured(now: number, previewUnits: boolean): Banner
	local turns = {}
	for _, id in Units.roster do
		local rarity = Units.byId[id].rarity
		if rarity == "LEGENDARY" or rarity == "MYTHIC" then
			table.insert(turns, id)
		end
	end
	local turn = (now - Banners.FEATURED_EPOCH) // Banners.FEATURED_SECONDS
	local featured = turns[turn % #turns + 1]
	local startsAt = Banners.FEATURED_EPOCH + turn * Banners.FEATURED_SECONDS
	local banner = Banners.standard(previewUnits)
	banner.id = "featured"
	banner.name = `{Units.byId[featured].name} Summon`
	banner.featured = featured
	banner.startsAt = startsAt
	banner.endsAt = startsAt + Banners.FEATURED_SECONDS
	return banner
end

-- The paid 10x summon (PRD D-02). Its pity is its own: neither kind of summon
-- moves the other's counters.
function Banners.paid(previewUnits: boolean): Banner
	local units = {}
	for _, id in Banners.pool(previewUnits) do
		if Economy.PAID_RARITY_WEIGHT[Units.byId[id].rarity] > 0 then
			table.insert(units, id)
		end
	end
	return {
		id = "paid",
		name = "Paid Summon",
		units = units,
		currency = "PAID_GEMS",
		pullCost = Economy.PAID_PULL_COST,
		counts = { 10 },
		weights = Economy.PAID_RARITY_WEIGHT,
		family = "paid",
		pity = Economy.PAID_PITY,
		points = 0,
		source = "paid_summon",
	}
end

-- Banners this player can use right now, for the summon screen. `restricted`
-- players never see the paid one.
function Banners.open(now: number, flags: { [string]: boolean }, previewUnits: boolean, restricted: boolean): { Banner }
	local out = { Banners.standard(previewUnits) }
	if flags.FEATURED_BANNER then
		table.insert(out, Banners.featured(now, previewUnits))
	end
	if flags.PAID_SUMMON and not restricted then
		table.insert(out, Banners.paid(previewUnits))
	end
	return out
end

return table.freeze(Banners)
