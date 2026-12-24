--!strict
-- How Eclipse Keep looks in battle: borrowed art for its enemies, where their moves
-- play, and what its stages teach.

local Look = require("./Look")

return {
	standIns = {
		eclipse_squire = { sheet = "redwake_deckhand", hue = -120, saturation = 0.45, value = 0.95 },
		eclipse_bones = { sheet = "duskveil_twin", hue = 140, saturation = 0.7, value = 1.12 }, -- old ivory
		-- No skin tones: nobody is in there.
		eclipse_armor = { sheet = "redwake_guard", hue = 175, saturation = 0.28, value = 1.15, keepSkin = false },
		eclipse_crow = { sheet = "duskveil_smoke", hue = 60, saturation = 1.4, value = 1.25 },
		eclipse_archer = { sheet = "redwake_marksman", hue = -20, saturation = 0.5, value = 1 },
		eclipse_knight = { sheet = "duskveil_boulder", hue = -40, saturation = 1.1, value = 1.05 },
		eclipse_candle = { sheet = "redwake_surgeon", hue = 40, saturation = 1.1, value = 1.1 },
		eclipse_minstrel = { sheet = "redwake_tempest", hue = 120, saturation = 0.55, value = 1 },
		eclipse_rust = { sheet = "duskveil_cleaver", hue = 120, saturation = 1.5, value = 0.95 }, -- green iron, orange rust
		eclipse_king = { sheet = "duskveil_umbra", hue = 130, saturation = 0.9, value = 1.2 }, -- gold on black
	},
	-- What isn't here is staged like the moves of the art's owner.
	staging = {
		eclipse_king_skill = { dashIn = true, distance = 90, dim = 0.35 },
		-- The sun is gone, and black fire comes out of the floor.
		eclipse_king_skill2 = { template = "BLACK_FLAME" },
	},
	styles = {
		eclipse_rust = { main = { 120, 210, 160 }, dark = { 120, 60, 30 } },
		eclipse_king = { main = { 255, 150, 60 }, dark = { 26, 12, 22 } },
	},
	tips = {
		["s9-01"] = "A sad squire is a strong squire. Hurt them all, then finish them.",
		["s9-02"] = "Drafty gets up once. Save a chase for his second try!",
		["s9-03"] = "Mope takes away Shields and boosts. Beat Mope first!",
		["s9-04"] = "Heals are weaker in the dark. Cleanse Burn and use Shields.",
		["s9-05"] = "Without his armor he takes more damage. Keep your Ults for then!",
		["s9-06"] = "Taper brings a friend back. Beat Taper first!",
		["s9-07"] = "Light rounds heal everyone, dark rounds hurt everyone.",
		["s9-09"] = "Don't leave Sir Sulk half beaten. That is when he hits hardest.",
		["s9-10"] = "The King calls back the first knight you beat. Choose well!",
	},
} :: Look.Look
