--!strict
-- How The Last Rampart looks in battle: borrowed art for its enemies, where their moves
-- play, and what its stages teach. The giants wear the raid bosses' art, which is drawn
-- 2.3 times as large as everyone else.

local Look = require("./Look")

return {
	standIns = {
		rampart_scout = { sheet = "redwake_marksman", hue = 110, saturation = 0.6, value = 1.05 },
		rampart_gunner = { sheet = "duskveil_trainee", hue = 150, saturation = 0.8, value = 2 },
		rampart_drummer = { sheet = "duskveil_boulder", hue = 130, saturation = 1, value = 1.5 },
		rampart_cook = { sheet = "redwake_surgeon", hue = 200, saturation = 0.8, value = 1 },
		-- No skin on him: he is a wall.
		rampart_brick = { sheet = "redwake_guard", hue = 0, saturation = 0.12, value = 1.3, keepSkin = false },
		rampart_kettle = { sheet = "redwake_tempest", hue = -30, saturation = 0.6, value = 1.5 },
		rampart_stomper = { sheet = "raid_redmoon", hue = -40, saturation = 0.7, value = 1.4 },
		rampart_peeper = { sheet = "raid_wildroot", hue = 240, saturation = 0.8, value = 1.1 },
		rampart_breaker = { sheet = "raid_basalt", hue = 170, saturation = 0.6, value = 1.5 },
		rampart_commander = { sheet = "duskveil_cleaver", hue = -60, saturation = 1.2, value = 1.2 },
	},
	-- What isn't here is staged like the moves of the art's owner.
	staging = {
		rampart_gunner_attack = { effects = { spark = { at = "TARGETS", offset = Look.CHEST, scale = 1.7 } } },
		rampart_cook_attack = { effects = { renew = { at = "AFFECTED", by = "SHIELD" } } },
		-- Comes down like a gate, on everyone.
		rampart_commander_ult = { template = "GROUND_QUAKE" },
	},
	styles = {
		rampart_commander = { main = { 230, 190, 120 }, dark = { 70, 56, 50 } },
		rampart_breaker = { main = { 150, 225, 255 }, dark = { 50, 80, 120 } },
	},
	tips = {
		["s6-01"] = "Swoop hangs on a rope: no launching! Knockdown and Knockback still work.",
		["s6-02"] = "A drum makes everyone hit harder. Tap Tumtum to stop him first.",
		["s6-03"] = "One big hit won't fell a giant. Every chase counts by itself!",
		["s6-04"] = "Ladle gets one friend back up. Tap him to beat him first.",
		["s6-05"] = "A chain of 2 chases costs Doorstep his next turn.",
		["s6-06"] = "Sleep ends at the first hit. Cleanse works, too.",
		["s6-07"] = "Peeka goes after whoever ends your chains. Make it a tough one!",
		["s6-08"] = "Everyone chases twice in one chain here. Four walls, long chains!",
		["s6-09"] = "The big foot only hits the front rows. Heal before round 2, 4 and 6.",
		["s6-10"] = "Hitting his friends hurts Holdfast, too. He gets up once: keep a chain.",
	},
} :: Look.Look
