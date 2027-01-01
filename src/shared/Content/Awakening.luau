--!strict
-- What the awakening tiers do to a unit's passive (tier 1), Ult (tier 2) and
-- Skill (tier 4). Tiers 3 and 5 are plain stats, see Snapshot.
-- Works on copies: the shared move and passive tables never change.

local Economy = require("../Data/Economy")
local Table = require("../Meta/Table")
local Types = require("../BattleSim/Types")

type PassiveDef = Types.PassiveDef

local PASSIVE = 1 + Economy.AWAKEN_PASSIVE
local ULT = 1 + Economy.AWAKEN_ULT
local SKILL = 1 + Economy.AWAKEN_SKILL
local PLAIN_SHIELD = 0.1 -- for a Skill or Ult without numbers

-- Passives with no number to raise get a small extra instead, so that no unit
-- pays shards for nothing. Whatever numbers they do have stay as their text says.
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
EXTRA.oath_keeper_passive = {
	text = "Starts with a Shield of 10% of max HP.",
	add = { onBattleStart = { { op = "SHIELD", scale = "MAX_HP", mult = 0.1, scope = "SELF" } } },
}
EXTRA.midnight_regent_passive = {
	-- Few enemies ever cleanse, so his own Charm works for him too.
	text = "Once per round, Charming an enemy readies his Ult 1 turn sooner. "
		.. "+15% damage to Charmed and Silenced enemies.",
	add = {
		damageVsStatus = { CHARM = 0.15, SILENCE = 0.15 },
		onInflict = {
			status = "CHARM",
			oncePerRound = true,
			effects = { { op = "ULT_CHARGE", count = 1, scope = "SELF" } },
		},
	},
}
EXTRA.spiky_gold_warrior_passive = {
	text = "Every chase also takes a turn off his Skill cooldown.",
	add = { onChase = { { op = "SKILL_CHARGE", count = 1 } } },
}
EXTRA.drowsy_elf_mage_passive = {
	text = "+15% damage to Silenced enemies.",
	add = { damageVsStatus = { SILENCE = 0.15 } },
}
EXTRA.one_boom_wizard_passive = {
	text = "It also gives her Attack Up for 2 turns.",
	add = { onKill = { { op = "STATUS", status = "ATTACK_UP", scope = "SELF" } } },
}

local NUMBERS = { "maxHpPct", "critRateVsComboState", "healingPct", "overhealShield", "evade" }
local TRIGGERS = { "onBattleStart", "onDodge", "onKill", "onEachKill", "onChase", "onComboBlocked", "lastStand" }

local Awakening = {}

local function percent(share: number): string
	return `{math.floor(share * 100 + 0.5)}%`
end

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
	if out.prey then
		out.prey.bonus *= PASSIVE
	end
	local extra = EXTRA[def.id]
	for _, key in if extra then {} else TRIGGERS do
		strengthen(out[key] or {}, PASSIVE)
	end
	if out.onAllyChase then
		strengthen(out.onAllyChase.effects, PASSIVE)
	end
	if out.onAllyStrike then
		strengthen(out.onAllyStrike.effects, PASSIVE)
	end
	if out.onInflict then
		strengthen(out.onInflict.effects, PASSIVE)
	end

	if extra then
		if extra.add.damageVsStatus then
			out.damageVsStatus = Table.clone(extra.add.damageVsStatus)
		end
		if extra.add.onInflict then
			out.onInflict = Table.clone(extra.add.onInflict)
		end
		for _, key in TRIGGERS do
			for _, effect in extra.add[key] or {} do
				out[key] = out[key] or {}
				table.insert(out[key], Table.clone(effect))
			end
		end
	end
	out.text = if extra then `{def.text} {extra.text}` else Awakening.gain(def)
	return out
end

local function stronger(move: Types.MoveDef, by: number): Types.MoveDef
	local out = Table.clone(move)
	strengthen(out.effects, by)
	return out
end

-- A Skill or Ult with no number to raise gets a small Shield instead.
local function hasNumbers(move: Types.MoveDef): boolean
	for _, effect in move.effects do
		if effect.mult then
			return true
		end
	end
	return false
end

local function raised(move: Types.MoveDef, by: number): Types.MoveDef
	local out = stronger(move, by)
	if not hasNumbers(move) then
		local shield: Types.Effect = { op = "SHIELD", scale = "MAX_HP", mult = PLAIN_SHIELD, scope = "SELF" }
		table.insert(out.effects, shield)
	end
	return out
end

function Awakening.ult(move: Types.MoveDef): Types.MoveDef
	return raised(move, ULT)
end

function Awakening.skill(move: Types.MoveDef): Types.MoveDef
	return raised(move, SKILL)
end

local function gainOf(move: Types.MoveDef, share: number): string
	return if hasNumbers(move)
		then `{move.name} is {percent(share)} stronger.`
		else `{move.name} also gives a Shield of {percent(PLAIN_SHIELD)} of max HP.`
end

-- What tiers 2 and 4 bring, for the player.
function Awakening.ultGain(move: Types.MoveDef): string
	return gainOf(move, Economy.AWAKEN_ULT)
end

function Awakening.skillGain(move: Types.MoveDef): string
	return gainOf(move, Economy.AWAKEN_SKILL)
end

return table.freeze(Awakening)
