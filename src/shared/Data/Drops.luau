--!strict
-- The luck in unique items (Data/Gear): how often a boss drops its own, and how good it
-- is. The server rolls (`ctx.roll`); the screens show these same numbers. Robux never
-- changes them, and never adds a roll.

local Types = require("../Meta/Types")

export type Odds = { { quality: Types.GearQuality, share: number } } -- the shares make 1

local ODDS: { [string]: Odds } = {
	STORY = {
		{ quality = "RARE", share = 0.7 },
		{ quality = "EPIC", share = 0.24 },
		{ quality = "LEGENDARY", share = 0.055 },
		{ quality = "MYTHIC", share = 0.005 },
	},
	HARD = {
		{ quality = "RARE", share = 0.4 },
		{ quality = "EPIC", share = 0.42 },
		{ quality = "LEGENDARY", share = 0.16 },
		{ quality = "MYTHIC", share = 0.02 },
	},
	-- Raids drop theirs for sure, but only once a day.
	RAID_HARD = {
		{ quality = "EPIC", share = 0.8 },
		{ quality = "LEGENDARY", share = 0.18 },
		{ quality = "MYTHIC", share = 0.02 },
	},
	RAID_EXTREME = {
		{ quality = "EPIC", share = 0.4 },
		{ quality = "LEGENDARY", share = 0.52 },
		{ quality = "MYTHIC", share = 0.08 },
	},
}

local Drops = {
	ODDS = table.freeze(ODDS),
	-- For winning a story boss again. The first win has a fixed item instead.
	CHANCE = 0.15,
	SURE = 12, -- this many wins in a row never go without
}

-- `roll` is from 0 up to 1.
function Drops.quality(odds: Odds, roll: number): Types.GearQuality
	local left = roll
	for _, entry in odds do
		left -= entry.share
		if left < 0 then
			return entry.quality
		end
	end
	return odds[1].quality -- only rounding gets here
end

return table.freeze(Drops)
