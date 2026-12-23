--!strict
-- What the awakening tiers do to a unit's passive (tier 1) and Ult (tier 2).
-- Works on copies: the shared move and passive tables never change.

local Economy = require("../Data/Economy")
local Table = require("../Meta/Table")
local Types = require("../BattleSim/Types")

type PassiveDef = Types.PassiveDef

local PASSIVE = 1 + Economy.AWAKEN_PASSIVE
local ULT = 1 + Economy.AWAKEN_ULT

-- Passives with no number to raise get a small extra instead, so that no unit
-- pays shards for nothing.
local EXTRA: { [string]: { text: string, add: any } } = {
	venom_shade_passive = {
		text = "+10% damage to Poisoned enemies.",
		add = { damageVsStatus = { POISON = 0.1 } },
	},
	yellow_flash_passive = {
		text = "+10% damage to Defense Down targets.",
		add = { damageVsStatus = { DEFENSE_DOWN = 0.1 } },
	},
	crimson_crow_passive = {
		text = "+10% damage to Silenced enemies.",
		add = { damageVsStatus = { SILENCE = 0.1 } },
	},
	limitless_frost_passive = {
		text = "Each attempt also gives a small Shield.",
		add = { onComboBlocked = { { op = "SHIELD", scale = "MAX_HP", mult = 0.04, scope = "SELF" } } },
	},
	orange_fox_ninja_passive = {
		text = "Getting back up also heals 10% of max HP.",
		add = { lastStand = { { op = "HEAL", scale = "MAX_HP", mult = 0.1, scope = "SELF" } } },
	},
	tidebreaker_passive = {
		text = "Every chase also gives a small Shield.",
		add = { onChase = { { op = "SHIELD", scale = "MAX_HP", mult = 0.04, scope = "SELF" } } },
	},
}

EXTRA.black_wolf_passive = {
	text = "Surviving also gives a Shield of 15% of max HP.",
	add = { lastStand = { { op = "SHIELD", scale = "MAX_HP", mult = 0.15, scope = "SELF" } } },
}

local NUMBERS = { "maxHpPct", "critRateVsComboState", "healingPct", "overhealShield" }
local TRIGGERS = { "onBattleStart", "onDodge", "onKill", "onEachKill", "onChase", "onComboBlocked", "lastStand" }

local Awakening = {}

local function strengthen(effects: { Types.Effect }, by: number)
	for _, effect in effects do
		if effect.mult then
			effect.mult *= by
		end
	end
end

-- What tier 1 brings, for the player: the extra, or the passive with its new
-- numbers. Every percentage in such a text is one that goes up.
function Awakening.gain(def: PassiveDef): string
	local extra = EXTRA[def.id]
	if extra then
		return extra.text
	end
	return (
		string.gsub(def.text or "", "(%d+)%%", function(number: string)
			local tenths = math.floor((tonumber(number) :: number) * PASSIVE * 10 + 0.5)
			return if tenths % 10 == 0 then `{tenths // 10}%` else string.format("%.1f%%", tenths / 10)
		end)
	)
end

function Awakening.passive(def: PassiveDef): PassiveDef
	local out: any = Table.clone(def)
	for _, key in NUMBERS do
		if out[key] then
			out[key] *= PASSIVE
		end
	end
	for status, bonus in out.damageVsStatus or {} do
		out.damageVsStatus[status] = bonus * PASSIVE
	end
	if out.damageVsLowHp then
		out.damageVsLowHp.bonus *= PASSIVE
	end
	for _, key in TRIGGERS do
		strengthen(out[key] or {}, PASSIVE)
	end
	if out.onInflict then
		strengthen(out.onInflict.effects, PASSIVE)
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
	out.text = if extra then `{def.text} {extra.text}` else Awakening.gain(def)
	return out
end

function Awakening.ult(move: Types.MoveDef): Types.MoveDef
	local out = Table.clone(move)
	strengthen(out.effects, ULT)
	return out
end

return table.freeze(Awakening)
