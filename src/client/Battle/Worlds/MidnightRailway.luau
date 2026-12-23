--!strict
-- How Midnight Railway looks in battle: borrowed art for its enemies, where their moves
-- play, and what its stages teach.

local Look = require("./Look")

return {
	standIns = {
		railway_passenger = { sheet = "redwake_deckhand", hue = 210, saturation = 0.7, value = 1.15 },
		railway_waiter = { sheet = "redwake_surgeon", hue = 200, saturation = 1, value = 0.95 },
		railway_hunter = { sheet = "redwake_corsair", hue = 25, saturation = 1, value = 1.2 },
		railway_frost = { sheet = "redwake_tempest", hue = 40, saturation = 0.55, value = 1.5 },
		railway_trunk = { sheet = "redwake_guard", hue = 160, saturation = 0.6, value = 1.1 },
		railway_lamp = { sheet = "redwake_marksman", hue = 30, saturation = 1, value = 1.2 },
		railway_bat = { sheet = "redwake_viper", hue = 60, saturation = 1.1, value = 1.4 },
		railway_lullaby = { sheet = "duskveil_sealer", hue = 40, saturation = 0.9, value = 1.3 },
		railway_stoker = { sheet = "duskveil_cleaver", hue = 125, saturation = 0.55, value = 0.85 },
		railway_conductor = { sheet = "redwake_captain", hue = -100, saturation = 0.9, value = 0.9 },
	},
	-- What isn't here is staged like the moves of the art's owner.
	staging = {
		railway_stoker_steam = {
			travel = { 3, 5 },
			distance = 60,
			dim = 0.5,
			effects = { fault = { at = "TARGETS" } },
		},
		railway_conductor_skill = {
			dim = 0.35,
			effects = { aegis = { at = "AFFECTED", by = "SHIELD", offset = Look.HEAD } },
		},
		-- She stays where she is and raises her blade like a baton; the sheet's emblem shows on her.
		railway_conductor_lullaby = { dim = 0.6 },
		railway_conductor_whistle = { dim = 0.4 },
	},
	styles = {
		railway_stoker = { main = { 255, 130, 50 }, dark = { 70, 30, 24 } },
		railway_conductor = { main = { 170, 140, 255 }, dark = { 48, 30, 96 } },
	},
	tips = {
		["s4-02"] = "Crumpet can bring a friend back once. Tap the waiter so your team goes there first.",
		["s4-03"] = "Leave the sleeping hunters alone! A hit wakes them up. Beat the others first.",
		["s4-04"] = "Frozen heroes lose a turn, and the next hit on them hurts more.",
		["s4-05"] = "Soot gets hotter every turn. A chain of 2 cools him down!",
		["s4-06"] = "Nibs heals with every bite. Burn or Poison stops that.",
		["s4-07"] = "Big moves on everyone wake everyone. Pick them off one by one!",
		["s4-08"] = "Low bridges hurt the back row on both sides, every 2nd round.",
		["s4-09"] = "They are strong at night. Hold out until the sun comes up in round 5!",
		["s4-10"] = "A new carriage means a new Skill. Dawn wakes your team and tires hers.",
	},
} :: Look.Look
