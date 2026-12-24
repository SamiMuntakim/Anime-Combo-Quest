--!strict
-- What each Ult sounds like when it lands. All of them start with the `ult` cue; the blow is one
-- of these four, and Player times it to the last hit. A new Ult needs a line here; a test checks.

local UltSounds = {}

local KINDS: { [string]: { string } } = {
	-- Blades and anything that cuts
	ult_slash = { "gale_ronin_ult", "venom_shade_ult", "yellow_flash_ult", "shrine_tyrant_ult", "raid_redmoon_ult" },
	-- Energy, fire and explosions
	ult_blast = {
		"flame_fist_ult",
		"lightning_avenger_ult",
		"orange_fox_ninja_ult",
		"crimson_crow_ult",
		"limitless_frost_ult",
	},
	-- Fists, feet and broken ground
	ult_smash = { "cherry_blossom_medic_ult", "tidebreaker_ult", "black_wolf_ult" },
	-- Protects instead of hurting
	ult_aura = { "iron_monk_ult", "lotus_sage_ult", "jade_empress_ult" },
}

UltSounds.byMove = {} :: { [string]: string }
for cue, moves in KINDS do
	for _, id in moves do
		UltSounds.byMove[id] = cue
	end
end

return UltSounds
