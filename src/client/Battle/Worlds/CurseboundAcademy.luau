--!strict
-- How Cursebound Academy looks in battle: borrowed art for its enemies, where their moves
-- play, and what its stages teach.

local Look = require("./Look")

return {
	standIns = {
		cursebound_pupil = { sheet = "duskveil_trainee", hue = -65, saturation = 1.1, value = 1.5 },
		cursebound_smudge = { sheet = "duskveil_smoke", hue = 50, saturation = 1.9, value = 1.7 },
		cursebound_locker = { sheet = "redwake_viper", hue = -60, saturation = 0.6, value = 1.8 },
		cursebound_note = { sheet = "duskveil_sealer", hue = 20, saturation = 0.9, value = 1.5 },
		cursebound_copycat = { sheet = "duskveil_twin", hue = 60, saturation = 1.3, value = 1.1 },
		cursebound_vending = { sheet = "redwake_guard", hue = -45, saturation = 1.1, value = 1.2 },
		cursebound_janitor = { sheet = "redwake_deckhand", hue = 50, saturation = 0.85, value = 1.2 },
		cursebound_coach = { sheet = "redwake_brute", hue = 225, saturation = 0.8, value = 1.2 },
		cursebound_prefect = { sheet = "redwake_captain", hue = 200, saturation = 0.35, value = 1.3 },
		cursebound_headmaster = { sheet = "duskveil_umbra", hue = -90, saturation = 1.6, value = 1.2 },
	},
	-- What isn't here is staged like the moves of the art's owner.
	staging = {
		-- The raised blade of the sheet's Skill points out who broke a rule.
		cursebound_prefect_skill = {
			dim = 0.35,
			effects = { aegis = { at = "TARGETS", offset = Look.HEAD } },
		},
		cursebound_prefect_skill2 = {
			dim = 0.55,
			effects = { aegis = { at = "TARGETS", offset = Look.HEAD, scale = 1.25 } },
		},
		-- Never leaves the desk: ink gathers in one hand and bursts under everyone.
		cursebound_headmaster_skill = {
			dim = 0.4,
			effects = { discharge = { at = "TARGETS", offset = Look.CHEST, scale = 1.2 } },
		},
		cursebound_headmaster_skill2 = {
			dim = 0.5,
			effects = { discharge = { at = "TARGETS", offset = Look.CHEST, scale = 1.2 } },
		},
		cursebound_headmaster_skill3 = {
			dim = 0.6,
			effects = { discharge = { at = "TARGETS", offset = Look.CHEST, scale = 1.5 } },
		},
		cursebound_headmaster_ult = { template = "BLACK_FLAME" },
	},
	styles = {
		cursebound_prefect = { main = { 120, 190, 255 }, dark = { 30, 50, 100 } },
		cursebound_headmaster = { main = { 180, 100, 240 }, dark = { 24, 14, 34 } },
	},
	tips = {
		["s5-01"] = "Sleeping heroes can't chase. Beat Nodd early!",
		["s5-02"] = "Smudge's Poison jumps to a second hero. Beat Smudge first, or clean it off.",
		["s5-03"] = "Hits on Rattle do nothing while a friend stands. Save your Ult for later!",
		["s5-04"] = "Ults open in round 3. Until then, make chains: from the 2nd chase on they hit harder.",
		["s5-05"] = "Whoever ends a chain of 2 on Nix gets Silence. Let a hero finish who only needs Attacks!",
		["s5-06"] = "One hit can't do much to Clunk, but every chase counts by itself. Chain it!",
		["s5-07"] = "Coach Huff gets up once at 1 HP. A small hit is enough after that.",
		["s5-08"] = "In round 3 everybody gets a Mark. Chase into it for a big hit!",
		["s5-09"] = "Mop helps a fallen friend back up once. Beat or Stun Mop first.",
		["s5-10"] = "Half of what hits a Smudge also hits Blot. Moves on everyone hurt Blot twice!",
	},
} :: Look.Look
