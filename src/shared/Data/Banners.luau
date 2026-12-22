--!strict
-- Summon banners. A banner is only a list of units; the odds and pity rules are
-- in Meta/Domains/Summon. All banners take FREE_GEMS and nothing else.

local Calendar = require("../Meta/Calendar")
local Units = require("./Units")

export type Banner = {
	id: string,
	name: string,
	family: string, -- pity is shared by every banner of a family
	units: { string }, -- every unit it can give
	featured: string?, -- gets half of its rarity's chance
	startsAt: number?, -- UTC seconds, for banners that rotate
	endsAt: number?,
}

local Banners = {}

local FAMILY = "main"
Banners.FEATURED_SHARE = 0.5
Banners.FEATURED_SECONDS = 4 * Calendar.WEEK
Banners.FEATURED_EPOCH = Calendar.utc(2027, 1, 4) -- a Monday

-- Units a player can get. `previewUnits` (Studio only) adds the engine-test
-- units, so tiers without finished art aren't empty.
function Banners.pool(previewUnits: boolean): { string }
	return if previewUnits then Units.order else Units.roster
end

function Banners.obtainable(unitId: string, previewUnits: boolean): boolean
	return table.find(Banners.pool(previewUnits), unitId) ~= nil
end

function Banners.standard(previewUnits: boolean): Banner
	return { id = "standard", name = "Hero Summon", family = FAMILY, units = Banners.pool(previewUnits) }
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
	return {
		id = "featured",
		name = `{Units.byId[featured].name} Summon`,
		family = FAMILY,
		units = Banners.pool(previewUnits),
		featured = featured,
		startsAt = startsAt,
		endsAt = startsAt + Banners.FEATURED_SECONDS,
	}
end

-- Banners open right now, for the summon screen.
function Banners.open(now: number, flags: { [string]: boolean }, previewUnits: boolean): { Banner }
	local out = { Banners.standard(previewUnits) }
	if flags.FEATURED_BANNER then
		table.insert(out, Banners.featured(now, previewUnits))
	end
	return out
end

return table.freeze(Banners)
