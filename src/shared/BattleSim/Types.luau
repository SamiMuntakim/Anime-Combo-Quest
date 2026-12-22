--!strict
-- Type contracts for BattleSim. Names match docs/CONTRACTS.md §1.

export type Side = "A" | "B"
export type ComboState = "HIGH_FLOAT" | "LOW_FLOAT" | "KNOCKDOWN" | "KNOCKBACK"
export type Element = "FIRE" | "WIND" | "WATER" | "LIGHT" | "DARK"

-- The 11 canonical statuses, plus internal tags (TAUNT, GUARD, DODGE, STUN_IMMUNE) that
-- use the same duration machinery.
export type StatusId =
	"BURN"
	| "POISON"
	| "STUN"
	| "SILENCE"
	| "ATTACK_DOWN"
	| "DEFENSE_DOWN"
	| "SHIELD"
	| "ATTACK_UP"
	| "DEFENSE_UP"
	| "REGEN"
	| "COUNTERATTACK"
	| "TAUNT"
	| "GUARD"
	| "DODGE"
	| "STUN_IMMUNE"

export type KitSlot = "ATTACK" | "SKILL" | "ULT" | "CHASE"
export type ActionSlot = "ATTACK" | "SKILL" | "ULT"

-- Who an action is aimed at. SINGLE_* rules need a target from the player/AI;
-- the rest pick their primary target automatically.
export type TargetRule = "SINGLE_ENEMY" | "AOE_ENEMY" | "SINGLE_ALLY" | "AOE_ALLY" | "SELF" | "LOWEST_HP_ALLY"

-- Which units one effect lands on.
--   TARGETS (default): everything the move hits (all enemies for AoE)
--   PRIMARY: only the primary target
--   SELF, ALLIES (living allies incl. self), LOWEST_HP_ALLY (by HP %)
export type Scope = "TARGETS" | "PRIMARY" | "SELF" | "ALLIES" | "LOWEST_HP_ALLY"

export type EffectOp = "DAMAGE" | "HEAL" | "SHIELD" | "STATUS" | "COMBO" | "CLEANSE" | "TAUNT" | "GUARD" | "ULT_CHARGE"

export type Effect = {
	op: EffectOp,
	scope: Scope?,
	mult: number?, -- DAMAGE / HEAL / SHIELD multiplier
	scale: ("ATK" | "MAX_HP")?, -- HEAL / SHIELD: caster ATK (default) or recipient max HP
	state: ComboState?, -- COMBO
	status: StatusId?, -- STATUS
	duration: number?, -- STATUS / TAUNT / GUARD
	chance: number?, -- STATUS: fixed chance written on the skill (default 1)
	count: number?, -- CLEANSE: debuffs removed per target; ULT_CHARGE: turns off the Ult cooldown (default 1)
	ignoreDef: boolean?, -- DAMAGE: treats the target's DEF as 0
}

export type MoveDef = {
	id: string,
	name: string,
	slot: KitSlot,
	target: TargetRule?, -- not used by CHASE (always the chain's target)
	hits: number, -- cosmetic hit count for the combo counter / playback
	cooldown: number?, -- SKILL / ULT, defaults from Config
	initialCooldown: number?, -- defaults: SKILL 0 (ready turn 1), ULT Config.ULT_INITIAL_COOLDOWN
	triggers: { ComboState }?, -- CHASE only
	effects: { Effect },
	template: string?, -- playback move template (client only)
	vfx: string?,
}

-- Passives are declarative modifiers; `custom` names an entry in Custom.luau for
-- anything the modifiers can't express. Passives never apply combo states.
export type PassiveDef = {
	id: string,
	name: string,
	maxHpPct: number?,
	critRateVsComboState: number?,
	damageVsStatus: { [StatusId]: number }?,
	healingPct: number?,
	poisonMaxStacks: number?,
	immuneComboStates: { ComboState }?,
	onBattleStart: { Effect }?,
	custom: string?,
}

export type Stats = {
	hp: number,
	atk: number,
	def: number,
	critRate: number, -- 0..1
	critDmg: number, -- multiplier, 1.5 = 150%
}

-- Keyed by KitSlot; every unit always has all four (validated in tests/content).
export type Kit = { [KitSlot]: MoveDef }

-- Fully resolved unit going into a battle (level, gear, awakening already applied).
export type UnitSnapshot = {
	defId: string,
	name: string,
	element: Element,
	stats: Stats,
	kit: Kit,
	passive: PassiveDef?,
}

-- Index = formation slot (1..4) = turn order.
export type TeamSnapshot = { UnitSnapshot }

export type StatusInstance = {
	id: StatusId,
	duration: number,
	stacks: number,
	value: number, -- BURN: damage per tick; SHIELD: remaining absorb
	sourceId: string?,
	allyId: string?, -- GUARD: the ally being guarded
}

export type Unit = {
	id: string, -- "A1".."B4"
	side: Side,
	slot: number,
	defId: string,
	name: string,
	element: Element,
	stats: Stats,
	maxHp: number,
	hp: number,
	alive: boolean,
	kit: Kit,
	passive: PassiveDef?,
	cooldowns: { [ActionSlot]: number }, -- ATTACK is always 0
	statuses: { [StatusId]: StatusInstance },
	comboState: ComboState?,
	chasedThisRound: boolean,
}

export type BattleOptions = {
	opener: Side?, -- PvE: "A" (player); async PvP: defender
	manual: { [Side]: boolean }?, -- sides that wait for TurnInput
	focus: { [Side]: string }?, -- auto-mode focus target per side
	maxRounds: number?,
	secondSideShield: number?, -- share of max HP the non-opening side starts shielded for
}

export type Phase = "TURN_START" | "AWAIT_ACTION" | "ENDED"

export type Event = { [string]: any }

export type BattleState = {
	units: { [string]: Unit },
	sides: { [Side]: { string } }, -- unit ids in slot order
	opener: Side,
	options: BattleOptions,
	round: number,
	turnOrder: { string },
	cursor: number,
	activeId: string?,
	phase: Phase,
	rng: { s: number },
	winner: Side?,
	endReason: string?, -- "DEFEAT" | "ROUND_LIMIT"
	endLogged: boolean,
	events: { Event },
}

export type TurnInput = {
	slot: ActionSlot,
	targetId: string?,
}

export type LegalAction = {
	slot: ActionSlot,
	moveId: string,
	targets: { string }, -- empty = target chosen automatically
}

export type Awaiting = {
	unitId: string,
	actions: { LegalAction },
}

export type ChainPreview = {
	chasers: { string },
	totalHits: number,
}

return nil
