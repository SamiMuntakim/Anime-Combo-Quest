--!strict
-- What the awakening tiers do to a unit's passive (tier 1) and Ult (tier 2).
-- Works on copies: the shared move and passive tables never change.

local Economy = require("../Data/Economy")
local Table = require("../Meta/Table")
local Types = require("../BattleSim/Types")

type PassiveDef = Types.PassiveDef

local POTENCY = 1 + Economy.AWAKEN_POTENCY

-- Passives with no number to raise get a small extra instead, so that no unit
-- pays shards for nothing.
local EXTRA: { [string]: { text: string, add: any } } = {
	venom_shade_passive = {
		text = "Awakened: +10% damage to Poisoned enemies.",
		add = { damageVsStatus = { POISON = 0.1 } },
	},
	yellow_flash_passive = {
		text = "Awakened: +10% damage to Defense Down targets.",
		add = { damageVsStatus = { DEFENSE_DOWN = 0.1 } },
	},
	crimson_crow_passive = {
		text = "Awakened: +10% damage to Silenced enemies.",
		add = { damageVsStatus = { SILENCE = 0.1 } },
	},
	limitless_frost_passive = {
		text = "Awakened: each attempt also gives a small Shield.",
		add = { onComboBlocked = { { op = "SHIELD", scale = "MAX_HP", mult = 0.04, scope = "SELF" } } },
	},
	orange_fox_ninja_passive = {
		text = "Awakened: also heals 10% of max HP.",
		add = { lastStand = { { op = "HEAL", scale = "MAX_HP", mult = 0.1, scope = "SELF" } } },
	},
}

local NUMBERS = { "maxHpPct", "critRateVsComboState", "healingPct", "overhealShield" }
local TRIGGERS = { "onBattleStart", "onDodge", "onKill", "onComboBlocked", "lastStand" }

local Awakening = {}

local function strengthen(effects: { Types.Effect })
	for _, effect in effects do
		if effect.mult then
			effect.mult *= POTENCY
		end
	end
end

function Awakening.passive(def: PassiveDef): PassiveDef
	local out: any = Table.clone(def)
	for _, key in NUMBERS do
		if out[key] then
			out[key] *= POTENCY
		end
	end
	for status, bonus in out.damageVsStatus or {} do
		out.damageVsStatus[status] = bonus * POTENCY
	end
	for _, key in TRIGGERS do
		strengthen(out[key] or {})
	end

	local extra = EXTRA[def.id]
	if extra then
		if extra.add.damageVsStatus then
			out.damageVsStatus = Table.clone(extra.add.damageVsStatus)
		end
		for _, key in TRIGGERS do
			for _, effect in extra.add[key] or {} do
				table.insert(out[key], Table.clone(effect))
			end
		end
	end
	out.text = `{def.text} {if extra then extra.text else "Awakened: 10% stronger."}`
	return out
end

function Awakening.ult(move: Types.MoveDef): Types.MoveDef
	local out = Table.clone(move)
	strengthen(out.effects)
	return out
end

return table.freeze(Awakening)
