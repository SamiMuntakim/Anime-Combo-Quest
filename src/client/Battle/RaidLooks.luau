--!strict
-- Raid bosses without sheets of their own, and what stands beside them, wear those of the
-- first three in other colours. Take a line out once its own folder is in SpriteData.

local Look = require("./Worlds/Look")

return {
	-- A mountain of ice, and one with golden gloves.
	raid_brrr = { sheet = "raid_basalt", hue = 170, saturation = 0.5, value = 1.6, keepSkin = false },
	raid_fairshare = { sheet = "raid_basalt", hue = 25, saturation = 1, value = 1.4, keepSkin = false },
	raid_lullaby = { sheet = "raid_wildroot", hue = 220, saturation = 0.8, value = 1.2, keepSkin = false },
	raid_boomerang = { sheet = "raid_redmoon", hue = 150, saturation = 0.8, value = 1.4, keepSkin = false },
	raid_lullaby_echo = { sheet = "redwake_tempest", hue = 90, saturation = 0.8, value = 1.2 },
} :: { [string]: Look.Borrowed }
