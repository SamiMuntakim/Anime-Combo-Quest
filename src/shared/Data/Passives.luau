--!strict
-- Passive definitions (declarative modifiers; see BattleSim/Types PassiveDef).

local Types = require("../BattleSim/Types")

type PassiveDef = Types.PassiveDef

local list: { PassiveDef } = {
	{ id = "gale_ronin_passive", name = "Wind Reader", critRateVsComboState = 0.15 },
	{ id = "flame_fist_passive", name = "Kindling", damageVsStatus = { BURN = 0.2 } },
	{ id = "iron_monk_passive", name = "Iron Body", maxHpPct = 0.2 },
	{ id = "venom_shade_passive", name = "Deep Venom", poisonMaxStacks = 4 },
	{ id = "lotus_sage_passive", name = "Lotus Grace", healingPct = 0.15 },
	{ id = "cherry_blossom_medic_passive", name = "Steady Hands", healingPct = 0.2 },
	{ id = "yellow_flash_passive", name = "Faster Than Sight", critRateVsComboState = 0.15 },
	{ id = "lightning_avenger_passive", name = "Finish It", damageVsStatus = { BURN = 0.15, STUN = 0.25 } },
	-- Not part of his written kit: every unit needs a passive, and this one builds on his own debuffs.
	{ id = "crimson_crow_passive", name = "Easy Prey", damageVsStatus = { STUN = 0.2, ATTACK_DOWN = 0.2 } },
	-- Can't be comboed: hits still hurt, but nothing launches him or knocks him down.
	{
		id = "limitless_frost_passive",
		name = "Infinity",
		immuneComboStates = { "HIGH_FLOAT", "LOW_FLOAT", "KNOCKDOWN", "KNOCKBACK" },
	},
	{ id = "orange_fox_ninja_passive", name = "Never Stay Down", maxHpPct = 0.1 },
}

local Passives: { [string]: PassiveDef } = {}
for _, passive in list do
	assert(Passives[passive.id] == nil, `duplicate passive id {passive.id}`)
	Passives[passive.id] = passive
end

return table.freeze(Passives)
