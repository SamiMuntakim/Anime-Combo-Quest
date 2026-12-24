--!strict
-- Units without their own sprites yet. They borrow a recoloured sheet
-- (client Battle/Manifests), so the shop never sells them or skins for them: a
-- skin wouldn't show, and nobody should pay for a stand-in. Take a unit out here
-- and in Manifests once its art is in; tests/client/cosmetics compares the two.
-- Upcoming units are always on this list, and leave it on their own.

local Units = require("./Units")

local list: { string } = { "iron_monk", "gale_ronin", "venom_shade", "lotus_sage", "cherry_blossom_medic" }
table.move(Units.upcoming, 1, #Units.upcoming, #list + 1, list)

return table.freeze(list)
