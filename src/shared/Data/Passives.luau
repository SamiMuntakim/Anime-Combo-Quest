--!strict
-- Passive definitions (declarative modifiers; see BattleSim/Types PassiveDef).

local Types = require("../BattleSim/Types")

type PassiveDef = Types.PassiveDef

local list: { PassiveDef } = {
	{
		id = "gale_ronin_passive",
		name = "Wind Reader",
		text = "+15% crit chance against targets in a combo state.",
		critRateVsComboState = 0.15,
	},
	{
		id = "flame_fist_passive",
		name = "Kindling",
		text = "+20% damage to Burning enemies.",
		damageVsStatus = { BURN = 0.2 },
	},
	{ id = "iron_monk_passive", name = "Iron Body", text = "+20% max HP.", maxHpPct = 0.2 },
	{
		id = "venom_shade_passive",
		name = "Deep Venom",
		text = "Poison stacks up to 4 instead of 3.",
		poisonMaxStacks = 4,
	},
	{ id = "lotus_sage_passive", name = "Lotus Grace", text = "+15% healing.", healingPct = 0.15 },

	-- Playable roster. Each one reacts to something, and feeds the unit's own kit.

	-- Healing is never wasted: what goes past full HP turns into a Shield.
	{
		id = "cherry_blossom_medic_passive",
		name = "Overflowing Bloom",
		text = "50% of the healing past full HP becomes a Shield.",
		overhealShield = 0.5,
	},
	-- He can teleport to anyone he has marked (Defense Down), as often as he likes, so he
	-- picks up chains others drop. His chase marks too.
	{
		id = "yellow_flash_passive",
		name = "Already There",
		text = "Can chase Defense Down targets again and again, off any launch except Knockdown, when nobody else can.",
		chaseVsStatus = { status = "DEFENSE_DOWN", triggers = { "HIGH_FLOAT", "LOW_FLOAT", "KNOCKBACK" } },
	},
	-- Every kill sets up the next one.
	{
		id = "lightning_avenger_passive",
		name = "Who's Next",
		text = "+20% damage to Burning enemies. A kill readies his Skill and gives Attack Up.",
		damageVsStatus = { BURN = 0.2 },
		onKill = {
			{ op = "SKILL_CHARGE", count = 99 },
			{ op = "STATUS", status = "ATTACK_UP", scope = "SELF" },
		},
	},
	-- The unit you hit was only crows. Silence lasts 2 so that it covers the attacker's next turn.
	{
		id = "crimson_crow_passive",
		name = "Never There",
		text = "Starts with Dodge ready. Dodging Silences the attacker for its next turn.",
		onBattleStart = { { op = "STATUS", status = "DODGE", scope = "SELF" } },
		onDodge = { { op = "STATUS", status = "SILENCE", duration = 2 } },
	},
	-- Can't be comboed: hits still hurt, but nothing launches him, and trying speeds him up.
	{
		id = "limitless_frost_passive",
		name = "Infinity",
		text = "Can't be launched or knocked down. Each attempt takes a turn off his Skill cooldown.",
		immuneComboStates = { "HIGH_FLOAT", "LOW_FLOAT", "KNOCKDOWN", "KNOCKBACK" },
		onComboBlocked = { { op = "SKILL_CHARGE", count = 1 } },
	},
	-- Gets back up once, angrier. His Ult hits harder the lower he is.
	{
		id = "orange_fox_ninja_passive",
		name = "Never Stay Down",
		text = "Once per battle: survives a lethal turn at 1 HP, sheds debuffs, gains Regen and Attack Up.",
		lastStand = {
			{ op = "CLEANSE", count = 99, scope = "SELF" },
			{ op = "STATUS", status = "REGEN", scope = "SELF" },
			{ op = "STATUS", status = "ATTACK_UP", scope = "SELF" },
		},
	},
	-- An executioner: weak enemies fall faster, and every one that falls feeds him.
	{
		id = "shrine_tyrant_passive",
		name = "Know Your Place",
		text = "+20% damage to enemies below half HP. Heals 15% of max HP for each enemy he defeats.",
		damageVsLowHp = { below = 0.5, bonus = 0.2 },
		onEachKill = { { op = "HEAL", scale = "MAX_HP", mult = 0.15, scope = "SELF" } },
	},
	-- The more he joins the team's combos, the sooner the giant fist comes out.
	{
		id = "tidebreaker_passive",
		name = "Rising Tide",
		text = "Every chase takes a turn off his Ult cooldown.",
		onChase = { { op = "ULT_CHARGE", count = 1 } },
	},
	-- Every admirer strengthens her court.
	{
		id = "jade_empress_passive",
		name = "Royal Favor",
		text = "Once per round, Charming an enemy heals the weakest ally for 6% of her max HP.",
		onInflict = {
			status = "CHARM",
			effects = { { op = "HEAL", scale = "CASTER_MAX_HP", mult = 0.06, scope = "LOWEST_HP_ALLY" } },
			oncePerRound = true,
		},
	},
	-- The closer to death, the harder he swings. Counts for both of his forms.
	{
		id = "black_wolf_passive",
		name = "Struggler",
		text = "Once per battle: survives a lethal turn at 1 HP. +5% damage for every 15% of max HP missing, up to 30%.",
		damagePerMissingHp = { step = 0.15, bonus = 0.05, max = 0.3 },
		lastStand = {},
	},
}

local Passives: { [string]: PassiveDef } = {}
for _, passive in list do
	assert(Passives[passive.id] == nil, `duplicate passive id {passive.id}`)
	Passives[passive.id] = passive
end

return table.freeze(Passives)
