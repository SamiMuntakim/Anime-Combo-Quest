--!strict
-- How Palebell Court looks in battle: borrowed art for its enemies, where their moves
-- play, and what its stages teach.

local Look = require("./Look")

return {
	-- Dark coats for the officers, one bright thing on each to tell them apart.
	standIns = {
		palebell_spirit = { sheet = "duskveil_smoke", hue = -20, saturation = 1.2, value = 1.7 }, -- moon-pale
		palebell_stamper = { sheet = "duskveil_trainee", hue = 90, saturation = 1.2, value = 0.9 }, -- red-ink cap
		palebell_inspector = { sheet = "redwake_viper", hue = -60, saturation = 0.8, value = 1.3 }, -- navy, green scarf
		palebell_officer = { sheet = "redwake_corsair", hue = 20, saturation = 0.4, value = 0.75 }, -- black coat, sword
		palebell_ringer = { sheet = "redwake_brute", hue = 40, saturation = 0.9, value = 1.25 }, -- brass vest, fists like bells
		palebell_porter = { sheet = "redwake_guard", hue = 120, saturation = 0.6, value = 1.1 }, -- green brass
		palebell_archivist = { sheet = "redwake_surgeon", hue = -130, saturation = 0.8, value = 1 }, -- white and blue
		palebell_lamplighter = { sheet = "redwake_tempest", hue = 70, saturation = 0.6, value = 1.1 }, -- violet, silver hair
		palebell_clerk = { sheet = "redwake_headsman", hue = -160, saturation = 0.6, value = 1.2 }, -- blue ink and red ink
		palebell_judge = { sheet = "redwake_captain", hue = -90, saturation = 0.35, value = 1.15 }, -- lavender robe
	},
	-- What isn't here is staged like the moves of the art's owner.
	staging = {
		palebell_officer_release = { dashIn = true, distance = 92, dim = 0.3 },
		-- From behind the desk: the stamps come down on everybody.
		palebell_clerk_overtime = {
			dim = 0.45,
			effects = { fault = { at = "TARGETS" }, ignition = { at = "TARGETS", offset = Look.at(0, -20) } },
		},
		palebell_judge_chase = { dashIn = true, distance = 78 },
		-- The sword goes up and the bell answers: around one, a few, then everyone.
		palebell_judge_skill = {
			dim = 0.3,
			effects = { aegis = { at = "TARGETS", offset = Look.CHEST } },
		},
		palebell_judge_open = {
			dim = 0.45,
			effects = { aegis = { at = "TARGETS", offset = Look.CHEST, scale = 1.25 } },
		},
		palebell_judge_ring = {
			dim = 0.65,
			effects = { aegis = { at = "TARGETS", offset = Look.CHEST, scale = 1.5 } },
		},
	},
	styles = {
		palebell_clerk = { main = { 90, 130, 235 }, dark = { 190, 40, 55 } },
		palebell_judge = { main = { 200, 180, 255 }, dark = { 70, 50, 120 } },
	},
	tips = {
		["s3-01"] = "Beat one, and the rest of the queue heals. Hurt them all, then finish!",
		["s3-02"] = "A stamp is a Mark. Rook looks for it: beat Rook, or Cleanse it off.",
		["s3-03"] = "The bell marks an enemy too. Chase that one for 40% more!",
		["s3-04"] = "Below half HP, Lark's sword wakes up. Finish Lark in one go!",
		["s3-05"] = "Paper is a Shield. Break the pile, then keep hitting Moth.",
		["s3-06"] = "The tea heals both sides. Hit one enemy hard, not all a little.",
		["s3-07"] = "Folio brings one friend back. Tap Folio to get rid of that first.",
		["s3-08"] = "Asleep? Any hit wakes you up again. Glim never thought of that.",
		["s3-09"] = "Two swords. Wake them one at a time!",
		["s3-10"] = "Save your Ults for the last bell, at 30% HP.",
	},
} :: Look.Look
