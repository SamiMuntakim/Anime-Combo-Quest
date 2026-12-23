--!strict
-- Every combat tuning number in one place. Starting values from GAME_DESIGN.md §5
-- and the review's §8.2 recommendations; tune with `lune run tools/sim_matrix`.

local Config = {
	-- Damage: ATK × mult × K / (K + DEF) × element × crit
	-- K = 200 makes DEF 100 block a third of a hit (K = 1000 made DEF nearly worthless).
	K = 200,
	MIN_DAMAGE = 1,
	CRIT_DMG_BASE = 1.5,

	-- Elements
	ELEMENT_ADV_DAMAGE = 1.2,
	ELEMENT_ADV_CRIT = 0.15, -- flat crit rate on advantage
	GLANCE_DAMAGE = 0.85, -- disadvantage: reduced damage, can't crit

	-- Cooldowns (decrement at the start of the unit's own turn; usable at 0)
	SKILL_COOLDOWN = 3,
	ULT_COOLDOWN = 5,
	ULT_INITIAL_COOLDOWN = 2, -- first Ult on the unit's 2nd turn (round 2)

	-- Statuses
	DEFAULT_STATUS_DURATION = 2,
	BURN_ATK_MULT = 0.3, -- per tick, from caster ATK at time of application
	POISON_MAX_HP_PCT = 0.05, -- per stack per tick, from target max HP
	POISON_MAX_STACKS = 3,
	REGEN_MAX_HP_PCT = 0.10,
	ATTACK_MOD = 0.3, -- Attack Up / Down
	DEFENSE_MOD = 0.5, -- Defense Up / Down
	BRACE_MOD = 0.2, -- share of the damage from moves that Brace takes off
	COUNTER_MULT = 0.75,
	GUARD_SHARE = 0.5, -- share of damage the guardian takes for its ally
	MARK_BONUS = 0.4, -- extra damage of the chase that uses a Mark up
	SHATTER_BONUS = 0.5, -- extra damage of the move that breaks a Freeze
	SLEEP_DURATION = 2, -- turns lost unless a hit ends it

	-- Auto mode only heals when someone is below this share of max HP
	AI_HEAL_THRESHOLD = 0.8,

	-- Fair turns: in even fights the team that acts second starts with this
	-- shield (share of max HP). Modes opt in through options.secondSideShield.
	SECOND_SIDE_SHIELD = 0.12,

	-- Stall prevention: battle ends as a draw after this many rounds
	MAX_ROUNDS = 30,
}

return table.freeze(Config)
