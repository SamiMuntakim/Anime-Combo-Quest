--!strict
-- Shared defaults for all servers. Live config can still turn individual systems off.
export type Flag = { enabled: boolean, milestone: string, note: string }

local LIST: { [string]: Flag } = {
	SHOP_CORE = { enabled = true, milestone = "M3", note = "The three public-test products" },
	SHOP_EXPANDED = {
		enabled = true,
		milestone = "M4",
		note = "Passes, skins, bundles, XP x15",
	},
	PAID_SUMMON = {
		enabled = true,
		milestone = "M4",
		note = "Paid Gems and the paid 10x summon. Never for restricted players",
	},
	DIRECT_UNLOCK = {
		enabled = true,
		milestone = "M4",
		note = "Fixed-price units for everyone; restricted players always have them",
	},
	GIFTS = { enabled = true, milestone = "M4", note = "A gift version of everything sold for Robux" },
	SERVER_CELEBRATION = { enabled = true, milestone = "M4", note = "Fireworks and 1.5x XP for a server" },
	EVENTS = { enabled = true, milestone = "M4", note = "Seasonal events and the token shop" },
	ROTATING_SHOP = { enabled = true, milestone = "M4", note = "Needs 30+ cosmetics on sale" },
	FEATURED_BANNER = { enabled = true, milestone = "M4", note = "Needs 16+ units and 2+ Mythics" },
	HUB = { enabled = true, milestone = "M3", note = "The plaza with other players in it" },
	TOWN = { enabled = true, milestone = "M3", note = "Townsfolk on the plaza and their errands" },
	HARD_MODE = { enabled = true, milestone = "M3", note = "Harder story stages after a chapter" },
	COMBO_TRIALS = { enabled = true, milestone = "M3", note = "Puzzle fights with borrowed units" },
	HERO_STORIES = { enabled = true, milestone = "M3", note = "A small story for every unit" },
	CODEX = { enabled = true, milestone = "M3", note = "The book of everybody the player has met" },
	MARGINS = { enabled = true, milestone = "M3", note = "Runs of fights and boons, new every time" },
	ARENA = { enabled = true, milestone = "M4", note = "Async PvP with weekly seasons" },
	PETS = { enabled = true, milestone = "M4", note = "Update 1" },
	RAIDS = { enabled = true, milestone = "M3", note = "Co-op bosses, alone or with up to three others" },
	GUILDS = { enabled = true, milestone = "M4", note = "Groups of up to 20 with a weekly chest" },
	GUILD_BOSS = { enabled = true, milestone = "M4", note = "The weekly boss of a guild; needs GUILDS" },
	AUCTION = {
		enabled = true,
		milestone = "M6",
		note = "Built last on purpose: only after months of clean saves",
	},
	AUCTION_OPEN = {
		enabled = true,
		milestone = "M6",
		note = "Off: no new listings or purchases, but items and Gold can still be collected",
	},
	SEASON_PASS = { enabled = true, milestone = "M5", note = "Needs D7 >= 3%" },
}

local Flags = {}

Flags.list = table.freeze(LIST)

-- `overrides` lets live config open or close a feature without a release.
function Flags.resolve(_isStudio: boolean, overrides: { [string]: boolean }?): { [string]: boolean }
	local out = {}
	for id, flag in LIST do
		local value = flag.enabled
		if overrides and overrides[id] ~= nil then
			value = overrides[id]
		end
		out[id] = value
	end
	return out
end

return table.freeze(Flags)
