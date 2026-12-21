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
}

local Passives: { [string]: PassiveDef } = {}
for _, passive in list do
	assert(Passives[passive.id] == nil, `duplicate passive id {passive.id}`)
	Passives[passive.id] = passive
end

return table.freeze(Passives)
