--!strict
-- Which cosmetics a player may use: the ones saved in their profile, plus the
-- ones that come with a pass that is active right now. Pass contents are never
-- saved, so they go away by themselves when a pass or trial ends.

local Products = require("../Data/Products")
local Types = require("./Types")

local Ownership = {}

local fromPass: { [string]: { string } } = {} -- cosmetic id -> passes that include it
for _, skuId in Products.passes do
	for _, cosmeticId in Products.byId[skuId].grants.cosmetics or {} do
		fromPass[cosmeticId] = fromPass[cosmeticId] or {}
		table.insert(fromPass[cosmeticId], skuId)
	end
end

function Ownership.has(p: Types.Profile, passes: { [string]: boolean }, cosmeticId: string): boolean
	if p.cosmetics[cosmeticId] then
		return true
	end
	for _, skuId in fromPass[cosmeticId] or {} do
		if passes[skuId] then
			return true
		end
	end
	return false
end

return table.freeze(Ownership)
