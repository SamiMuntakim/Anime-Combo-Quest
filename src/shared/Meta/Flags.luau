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
		note = "Passes, skins, bundles, XP x15",
	},
	PAID_SUMMON = {
		live = false,
		studio = true,
		milestone = "M4",
		note = "Paid Gems and the paid 10x summon. Never for restricted players",
	},
	DIRECT_UNLOCK = {
		live = false,
		studio = true,
		milestone = "M4",
		note = "Fixed-price units for everyone; restricted players always have them",
	},
	GIFTS = { live = false, studio = true, milestone = "M4", note = "A gift version of everything sold for Robux" },
	SERVER_CELEBRATION = { live = false, studio = true, milestone = "M4", note = "Fireworks and 1.5x XP for a server" },
	EVENTS = { live = false, studio = true, milestone = "M4", note = "Seasonal events and the token shop" },
	ROTATING_SHOP = { live = false, studio = true, milestone = "M4", note = "Needs 30+ cosmetics on sale" },
	FEATURED_BANNER = { live = false, studio = true, milestone = "M4", note = "Needs 16+ units and 2+ Mythics" },
	HUB = { live = true, studio = true, milestone = "M3", note = "The plaza with other players in it" },
	TOWN = { live = true, studio = true, milestone = "M3", note = "Townsfolk on the plaza and their errands" },
	HARD_MODE = { live = true, studio = true, milestone = "M3", note = "Harder story stages after a chapter" },
	COMBO_TRIALS = { live = true, studio = true, milestone = "M3", note = "Puzzle fights with borrowed units" },
	HERO_STORIES = { live = true, studio = true, milestone = "M3", note = "A small story for every unit" },
	CODEX = { live = true, studio = true, milestone = "M3", note = "The book of everybody the player has met" },
	MARGINS = { live = true, studio = true, milestone = "M3", note = "Runs of fights and boons, new every time" },
	ARENA = { live = false, studio = true, milestone = "M4", note = "Async PvP with weekly seasons" },
	PETS = { live = false, studio = true, milestone = "M4", note = "Update 1" },
	RAIDS = { live = true, studio = true, milestone = "M3", note = "Co-op bosses, alone or with up to three others" },
	AUCTION = {
		live = false,
		studio = true,
		milestone = "M6",
		note = "Built last on purpose: only after months of clean saves",
	},
	AUCTION_OPEN = {
		live = true,
		studio = true,
		milestone = "M6",
		note = "Off: no new listings or purchases, but items and Gold can still be collected",
	},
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
