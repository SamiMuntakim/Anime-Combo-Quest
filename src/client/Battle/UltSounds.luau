--!strict
-- What each Ult sounds like when it lands. All of them start with the `ult` cue; the blow is one
-- of these four, and Player times it to the last hit. A new Ult needs a line here; a test checks.

local UltSounds = {}

local KINDS: { [string]: { string } } = {
	-- Blades and anything that cuts
	ult_slash = {
		"gale_ronin_ult",
		"light_hawk_ult",
		"oath_keeper_ult",
		"venom_shade_ult",
		"yellow_flash_ult",
		"shrine_tyrant_ult",
		"raid_light_hawk_ult",
		"butterfly_physician_ult",
		"blank_redpen_ult",
		"blank_editor_ult",
	},
	-- Energy, fire and explosions
	ult_blast = {
		"flame_fist_ult",
		"venom_sage_ult",
		"blazing_fist_ult",
		"lightning_avenger_ult",
		"orange_fox_ninja_ult",
		"crimson_crow_ult",
		"limitless_frost_ult",
		"raid_limitless_frost_ult",
		"spiky_gold_warrior_ult",
		"shield_only_hero_ult",
		"drowsy_elf_mage_ult",
		"copy_eye_sensei_ult",
		"one_boom_wizard_ult",
		"bamboo_muzzle_demon_ult",
		"cloudpeak_master_ult",
		"cloudpeak_master_ult2",
		"cloudpeak_master_ult3",
		"cursebound_headmaster_ult",
		"blank_editor_ult2",
	},
	-- Fists, feet and broken ground
	ult_smash = {
		"cherry_blossom_medic_ult",
		"tidebreaker_ult",
		"black_wolf_ult",
		"raid_black_wolf_ult",
		"azure_slime_king_ult",
		"sand_gourd_guardian_ult",
		"bargain_day_hero_ult",
		"cloudpeak_comet_ult",
		"capeline_first_ult",
		"rampart_commander_ult",
	},
	-- Protects instead of hurting
	ult_aura = {
		"iron_monk_ult",
		"lotus_sage_ult",
		"jade_empress_ult",
		"midnight_regent_ult",
		"tide_surgeon_ult",
		"gentle_tin_giant_ult",
		"hairpin_healer_ult",
	},
}

UltSounds.byMove = {} :: { [string]: string }
for cue, moves in KINDS do
	for _, id in moves do
		UltSounds.byMove[id] = cue
	end
end

return UltSounds
