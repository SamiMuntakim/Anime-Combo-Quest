--!strict
-- Passive definitions (declarative modifiers; see BattleSim/Types PassiveDef).

local Types = require("../BattleSim/Types")

type PassiveDef = Types.PassiveDef

local list: { PassiveDef } = {
	{
		id = "gale_ronin_passive",
		name = "Wind Reader",
		text = "+25% crit chance against targets in a combo state.",
		critRateVsComboState = 0.25,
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
	-- The one they beat was a clone. The Dodge buys him the turn he needs: his Ult is ready,
	-- and it hits harder the lower he is.
	{
		id = "orange_fox_ninja_passive",
		name = "Never Stay Down",
		text = "Once per battle: survives a lethal turn at 1 HP, sheds debuffs, readies his Ult and dodges the next move.",
		lastStand = {
			{ op = "CLEANSE", count = 99, scope = "SELF" },
			{ op = "STATUS", status = "DODGE", scope = "SELF" },
			{ op = "ULT_CHARGE", count = 99 },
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
	-- The closer to death, the harder he swings, in both of his forms. What should have killed
	-- him wakes the wolf, and the wolf feeds on whoever falls.
	{
		id = "black_wolf_passive",
		name = "Struggler",
		text = "Once per battle: survives a lethal turn, becomes the wolf and heals 25% of max HP. Heals 20% for each enemy he defeats. +5% damage for every 15% of max HP missing, up to 30%.",
		damagePerMissingHp = { step = 0.15, bonus = 0.05, max = 0.3 },
		onEachKill = { { op = "HEAL", scale = "MAX_HP", mult = 0.2, scope = "SELF" } },
		lastStand = {
			-- On an enemy's turn, so 2 more turns after his next one: 3 as a wolf, like his Ult.
			{ op = "TRANSFORM", duration = 2, note = "Becomes the wolf for 3 turns" },
			{ op = "HEAL", scale = "MAX_HP", mult = 0.25, scope = "SELF" },
		},
	},
	-- Picks one enemy and doesn't let go. Counts for both of his forms.
	{
		id = "light_hawk_passive",
		name = "Chosen Prey",
		text = "Every hit on the same enemy adds 8% to his damage against it, up to 40%. If it falls, the next enemy he hits inherits the bonus.",
		prey = { bonus = 0.08, max = 5 },
	},
	-- The team's combos do the healing: his Skill only hands out the thread.
	{
		id = "tide_surgeon_passive",
		name = "Stitch in Time",
		text = "During Operating Tide, every chase of your team uses one stitch to heal the weakest ally for 120% of his ATK.",
		onAllyChase = {
			spends = "TIDE",
			effects = { { op = "HEAL", mult = 1.2, scope = "LOWEST_HP_ALLY" } },
		},
	},
	-- His blade answers itself, and every wound calls the Bride a little sooner.
	{
		id = "oath_keeper_passive",
		name = "Echo Bell",
		text = "Every 3rd action adds a free Attack. Every 20% of max HP lost readies his Ult 1 turn sooner, unless the Bride is out.",
		echo = 3,
		ultPerHpLost = 0.2,
	},
	-- He planned for that, too.
	{
		id = "midnight_regent_passive",
		name = "Contingency",
		text = "Once per round, when an enemy removes his Charm or Silence with a cleanse, his Ult is ready 1 turn sooner.",
		onCleansed = {
			statuses = { "CHARM", "SILENCE" },
			effects = { { op = "ULT_CHARGE", count = 1, scope = "SELF" } },
		},
	},
	-- There is nobody there to hit, only fire.
	{
		id = "blazing_fist_passive",
		name = "Fire Body",
		text = "20% chance to turn to flame and let an enemy move pass right through him.",
		evade = 0.2,
	},

	-- Everyone on his side feeds on the enemies he has weakened.
	{
		id = "venom_sage_passive",
		name = "Venom Feast",
		text = "Allies who hit an enemy with Attack Down heal for 30% of his ATK, once a turn each.",
		onAllyStrike = { status = "ATTACK_DOWN", effects = { { op = "HEAL", mult = 0.3 } } },
	},

	-- Units still to be drawn (Units.luau, `later`).

	-- Joining in is his warm-up: the longer the team's chains, the harder he hits.
	{
		id = "spiky_gold_warrior_passive",
		name = "Just Warming Up",
		text = "Every chase gives him Attack Up for 2 turns.",
		onChase = { { op = "STATUS", status = "ATTACK_UP", scope = "SELF" } },
	},
	-- Small Shields that pile up, so long chains keep the whole team standing.
	{
		id = "azure_slime_king_passive",
		name = "Share the Jelly",
		text = "Every chase gives the weakest ally a Shield of 6% of his max HP, on top of any Shield it has.",
		onChase = { { op = "SHIELD", scale = "CASTER_MAX_HP", mult = 0.06, scope = "LOWEST_HP_ALLY", adds = true } },
	},
	-- The sand catches him before he falls. Never give him a Taunt (roster-and-kits.md §2).
	{
		id = "sand_gourd_guardian_passive",
		name = "Restless Sand",
		text = "Can't be launched or knocked down. Each attempt gives him a Shield of 8% of max HP, on top of any he has.",
		immuneComboStates = { "HIGH_FLOAT", "LOW_FLOAT", "KNOCKDOWN", "KNOCKBACK" },
		onComboBlocked = { { op = "SHIELD", scale = "MAX_HP", mult = 0.08, scope = "SELF", adds = true } },
	},
	-- With his Taunt up, the enemy team sets itself on fire.
	{
		id = "shield_only_hero_passive",
		name = "Always Ready",
		text = "+10% max HP. Starts every battle with Counterattack until his 2nd turn.",
		maxHpPct = 0.1,
		onBattleStart = { { op = "STATUS", status = "COUNTERATTACK", duration = 2, scope = "SELF" } },
	},
	-- Quiet enemies give everyone time to think of something big.
	{
		id = "drowsy_elf_mage_passive",
		name = "Plenty of Time",
		text = "Once per round, Silencing an enemy takes a turn off every ally's Ult cooldown.",
		onInflict = {
			status = "SILENCE",
			effects = { { op = "ULT_CHARGE", count = 1, scope = "ALLIES" } },
			oncePerRound = true,
		},
	},
	-- The answer to teams that hide behind Shields.
	{
		id = "bargain_day_hero_passive",
		name = "Everything Must Go",
		text = "+35% damage to enemies with a Shield.",
		damageVsStatus = { SHIELD = 0.35 },
	},
	-- She heals by fighting: Poison is only medicine at the wrong dose.
	{
		id = "butterfly_physician_passive",
		name = "The Right Dose",
		text = "Each of her moves that Poisons an enemy heals the weakest ally for 35% of her ATK.",
		onInflict = {
			status = "POISON",
			effects = { { op = "HEAL", scale = "ATK", mult = 0.35, scope = "LOWEST_HP_ALLY" } },
		},
	},
	-- The payoff for a team that piles up different debuffs.
	{
		id = "copy_eye_sensei_passive",
		name = "Reads You Like a Book",
		text = "+8% damage for each different debuff on the target.",
		damageVsStatus = {
			BURN = 0.08,
			POISON = 0.08,
			STUN = 0.08,
			CHARM = 0.08,
			FREEZE = 0.08,
			SLEEP = 0.08,
			MARK = 0.08,
			SILENCE = 0.08,
			PROVOKE = 0.08,
			ATTACK_DOWN = 0.08,
			DEFENSE_DOWN = 0.08,
		},
	},
	-- A good enough boom and she is back on her feet. Cleanse removes the Stun first.
	{
		id = "one_boom_wizard_passive",
		name = "Totally Worth It",
		text = "When her move defeats an enemy, she loses 1 debuff (Stun first) and 2 turns of Ult cooldown.",
		onKill = {
			{ op = "CLEANSE", count = 1, scope = "SELF" },
			{ op = "ULT_CHARGE", count = 2 },
		},
	},
	-- Knock his helmet off and he just puts it back on.
	{
		id = "gentle_tin_giant_passive",
		name = "Nobody Home",
		text = "Once per battle: survives a lethal turn at 1 HP, gains a Shield of 25% of max HP and Taunts for 2 turns.",
		lastStand = {
			{ op = "SHIELD", scale = "MAX_HP", mult = 0.25, scope = "SELF" },
			{ op = "TAUNT", duration = 2 },
		},
	},
	-- Her fire burns enemies and keeps friends warm.
	{
		id = "bamboo_muzzle_demon_passive",
		name = "Warm Heart",
		text = "Once per round, Burning an enemy gives the weakest ally a Shield of 8% of her max HP.",
		onInflict = {
			status = "BURN",
			effects = { { op = "SHIELD", scale = "CASTER_MAX_HP", mult = 0.08, scope = "LOWEST_HP_ALLY" } },
			oncePerRound = true,
		},
	},
	{
		id = "hairpin_healer_passive",
		name = "Little Helpers",
		text = "Every ally starts the battle with a Shield of 15% of her max HP.",
		onBattleStart = { { op = "SHIELD", scale = "CASTER_MAX_HP", mult = 0.15, scope = "ALLIES" } },
	},
}

local Passives: { [string]: PassiveDef } = {}
for _, passive in list do
	assert(Passives[passive.id] == nil, `duplicate passive id {passive.id}`)
	Passives[passive.id] = passive
end

return table.freeze(Passives)
