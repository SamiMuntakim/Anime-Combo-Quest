--!strict
-- How Cloudpeak Tournament looks in battle: borrowed art for its enemies, where their moves
-- play, and what its stages teach.

local Look = require("./Look")

-- The noodle master's borrowed sheet has one effect, and it is a healing one. It fits a
-- warm-up. Under the heroes it would look like a heal, so attacks leave it out.
local NO_HEAL = { renew = { hidden = true } }

return {
	standIns = {
		cloudpeak_charger = { sheet = "redwake_brute", hue = 150, saturation = 0.9, value = 1.15 },
		cloudpeak_pusher = { sheet = "duskveil_boulder", hue = -10, saturation = 1.4, value = 1.3 },
		cloudpeak_ping = { sheet = "redwake_deckhand", hue = 0, saturation = 1.2, value = 1.15 },
		cloudpeak_pong = { sheet = "redwake_deckhand", hue = 200, saturation = 1.2, value = 1.2 },
		cloudpeak_granny = { sheet = "duskveil_sealer", hue = -60, saturation = 0.5, value = 1.4 },
		cloudpeak_mascot = { sheet = "redwake_guard", hue = -30, saturation = 1.3, value = 1.4 },
		cloudpeak_caller = { sheet = "redwake_tempest", hue = 60, saturation = 1.1, value = 1.3 },
		cloudpeak_flick = { sheet = "duskveil_twin", hue = 80, saturation = 2, value = 1.2 },
		cloudpeak_comet = { sheet = "duskveil_umbra", hue = 112, saturation = 1.7, value = 1.3 },
		-- The only old fighter with a white beard and something in one hand. Not an elite's
		-- sheet (docs/worlds/cloudpeaktournament.md): its one clip plays for every slot.
		cloudpeak_master = { sheet = "redwake_surgeon", hue = 25, saturation = 1.5, value = 1.05 },
	},
	-- What isn't here is staged like the moves of the art's owner.
	staging = {
		cloudpeak_caller_attack = {
			effects = { pierce = { at = "AFFECTED", by = "ATTACK_UP", offset = Look.CHEST } },
		},
		cloudpeak_flick_attack2 = { dashIn = true, distance = 80, dim = 0.3 },

		cloudpeak_comet_attack = { dashIn = true, distance = 64 },
		cloudpeak_comet_skill = { dim = 0.35 },
		-- Charges at home, sprints on frame 5, and the fist lands on frame 7.
		cloudpeak_comet_ult = { clip = "SKILL", travel = { 5, 6 }, distance = 70, dim = 0.5 },

		cloudpeak_master_attack = { dashIn = true, distance = 72, effects = NO_HEAL },
		cloudpeak_master_skill = { dim = 0.3 },
		cloudpeak_master_skill2 = { dim = 0.4 },
		cloudpeak_master_skill3 = { dim = 0.5 },
		-- Every beam is thicker than the last.
		cloudpeak_master_ult = { template = "BEAM_WAVE_FINISHER", power = 0.7 },
		cloudpeak_master_ult2 = { template = "BEAM_WAVE_FINISHER", power = 1.2 },
		cloudpeak_master_ult3 = { template = "BEAM_WAVE_FINISHER", power = 2.2 },
	},
	styles = {
		cloudpeak_comet = { main = { 120, 225, 255 }, dark = { 30, 60, 140 } },
		cloudpeak_master = { main = { 255, 220, 110 }, dark = { 190, 90, 30 } },
	},
	tips = {
		["s8-01"] = "Hum shouts on every 3rd turn. Win before that, or Stun Hum to win a round.",
		["s8-02"] = "Bump hits much harder under 40% HP. Heal your weakest fighter first.",
		["s8-03"] = "Hurt both twins evenly, then finish them in the same round.",
		["s8-05"] = "Speech, punch, jabs, and again. Land a chase after the speech to waste it.",
		["s8-06"] = "Big hits sink into Fluffo's suit. Beat Hum first, then use chains.",
		["s8-07"] = "Lou can't be hurt yet, so don't waste your Ults there.",
		["s8-09"] = "Everybody may chase twice here. Order your team for one long chain.",
		["s8-10"] = "Warm-up, blast, tap. Keep your best chain for right after the warm-up.",
	},
} :: Look.Look
