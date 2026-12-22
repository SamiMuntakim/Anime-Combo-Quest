--!strict
-- Which systems are switched on. `live` follows the milestone gates in
-- docs/PRD.md §5: a feature goes live only once its gate is met. Studio has
-- everything on, so all of it can be worked on. A switched-off feature must be
-- invisible in the client and refused by the server.

export type Flag = { live: boolean, studio: boolean, milestone: string, note: string }

local LIST: { [string]: Flag } = {
	SHOP_CORE = { live = true, studio = true, milestone = "M3", note = "The three public-test products" },
	SHOP_EXPANDED = {
		live = false,
		studio = true,
		milestone = "M4",
		note = "VIP, presets, bag, skins, bundles, XP x15",
	},
	DIRECT_UNLOCK = { live = false, studio = true, milestone = "M4", note = "Fixed-price unit unlocks" },
	GIFTS = { live = false, studio = true, milestone = "M4", note = "Cosmetic gifting" },
	SERVER_CELEBRATION = { live = false, studio = true, milestone = "M4", note = "Fireworks and 1.5x XP for a server" },
	EVENTS = { live = false, studio = true, milestone = "M4", note = "Seasonal events and the token shop" },
	ROTATING_SHOP = { live = false, studio = true, milestone = "M4", note = "Needs 30+ cosmetics on sale" },
	FEATURED_BANNER = { live = false, studio = true, milestone = "M4", note = "Needs 16+ units and 2+ Mythics" },
	SEASON_PASS = { live = false, studio = true, milestone = "M5", note = "Needs D7 >= 3%" },
}

local Flags = {}

Flags.list = table.freeze(LIST)

-- `overrides` lets live config open or close a feature without a release.
function Flags.resolve(isStudio: boolean, overrides: { [string]: boolean }?): { [string]: boolean }
	local out = {}
	for id, flag in LIST do
		local value = if isStudio then flag.studio else flag.live
		if overrides and overrides[id] ~= nil then
			value = overrides[id]
		end
		out[id] = value
	end
	return out
end

return table.freeze(Flags)
