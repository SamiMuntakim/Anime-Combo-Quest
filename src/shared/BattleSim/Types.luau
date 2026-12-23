--!strict
-- Type contracts for BattleSim. Names match docs/CONTRACTS.md §1.

export type Side = "A" | "B"
export type ComboState = "HIGH_FLOAT" | "LOW_FLOAT" | "KNOCKDOWN" | "KNOCKBACK"
export type Element = "FIRE" | "WIND" | "WATER" | "LIGHT" | "DARK"

-- The 13 canonical statuses, plus internal tags (TAUNT, GUARD, DODGE, BRACE, STUN_IMMUNE) that
-- use the same duration machinery. CHARM skips one action and PROVOKE forces attacks
-- onto whoever applied it.
export type StatusId =
	"BURN"
	| "POISON"
	| "STUN"
	| "CHARM"
	| "SILENCE"
	| "PROVOKE"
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
	| "BRACE"
	| "STUN_IMMUNE"

export type KitSlot = "ATTACK" | "SKILL" | "ULT" | "CHASE"
export type ActionSlot = "ATTACK" | "SKILL" | "ULT"

-- Who an action is aimed at. SINGLE_* rules need a target from the player/AI;
-- the rest pick their primary target automatically. SPLASH_ENEMY also hits the slots
-- next to the primary target.
export type TargetRule =
	"SINGLE_ENEMY"
	| "SPLASH_ENEMY"
	| "AOE_ENEMY"
	| "SINGLE_ALLY"
	| "AOE_ALLY"
	| "SELF"
	| "LOWEST_HP_ALLY"

-- Which units one effect lands on.
--   TARGETS (default): everything the move hits (all enemies for AoE)
--   PRIMARY: only the primary target
--   OTHERS: everything the move hits except the primary target
--   SELF, ALLIES (living allies incl. self), LOWEST_HP_ALLY (by HP %)
export type Scope = "TARGETS" | "PRIMARY" | "OTHERS" | "SELF" | "ALLIES" | "LOWEST_HP_ALLY"

export type EffectOp =
	"DAMAGE"
	| "HEAL"
	| "SHIELD"
	| "STATUS"
	| "COMBO"
	| "CLEANSE"
	| "DISPEL"
	| "TAUNT"
	| "GUARD"
	| "SKILL_CHARGE"
	| "ULT_CHARGE"
	| "TRANSFORM"

export type Effect = {
	op: EffectOp,
	scope: Scope?,
	mult: number?, -- DAMAGE / HEAL / SHIELD multiplier
	-- HEAL / SHIELD: caster ATK (default), recipient max HP or caster max HP
	scale: ("ATK" | "MAX_HP" | "CASTER_MAX_HP")?,
	state: ComboState?, -- COMBO
	status: StatusId?, -- STATUS
	amount: number?, -- STATUS: strength of an Attack / Defense Up or Down or Regen, if not the usual one
	duration: number?, -- STATUS / TAUNT / GUARD; TRANSFORM: turns spent in the other form, after this one
	adds: boolean?, -- SHIELD: goes on top of a shield that is already up
	chance: number?, -- STATUS: fixed chance written on the skill (default 1)
	count: number?, -- CLEANSE / DISPEL: debuffs / buffs removed per target; *_CHARGE: turns off that cooldown (default 1)
	sureVs: StatusId?, -- against a target with this status, DAMAGE always crits and STATUS always lands
	missingHpBonus: number?, -- DAMAGE: extra share of damage at 0 HP, scaling with the caster's missing HP
	ignoreDef: boolean?, -- DAMAGE: treats the target's DEF as 0
	note: string?, -- TRANSFORM: what it means, for the player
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
	-- Which targets the AI prefers. Slots 1 and 3 are the front row, 2 and 4 the back.
	aim: ("FRONT" | "BACK" | "LOWEST_HP")?,
	effects: { Effect },
	template: string?, -- playback move template (client only)
	vfx: string?,
}

-- Passives are declarative modifiers; `custom` names an entry in Custom.luau for
-- anything the modifiers can't express. Passives never apply combo states.
-- The `on...` lists run when something happens to the unit: SELF is the unit,
-- TARGETS is the other side of the event (the attacker, for onDodge).
export type PassiveDef = {
	id: string,
	name: string,
	text: string?, -- what the player reads
	maxHpPct: number?,
	critRateVsComboState: number?,
	damageVsStatus: { [StatusId]: number }?,
	-- Deals `bonus` more damage for every full `step` of its own max HP that is missing, up to `max`.
	damagePerMissingHp: { step: number, bonus: number, max: number }?,
	damageVsLowHp: { below: number, bonus: number }?, -- against targets below this share of max HP
	healingPct: number?,
	poisonMaxStacks: number?,
	immuneComboStates: { ComboState }?,
	overhealShield: number?, -- share of healing past full HP that becomes a Shield
	-- Also chases on these states, any number of times a round, if the target has `status`
	-- and nobody else can take the link. Never list a state the unit's own chase applies.
	chaseVsStatus: { status: StatusId, triggers: { ComboState } }?,
	onBattleStart: { Effect }?,
	onDodge: { Effect }?, -- avoided an enemy move
	onKill: { Effect }?, -- one of its moves defeated an enemy (once per move)
	onEachKill: { Effect }?, -- same, but runs once per enemy defeated
	onChase: { Effect }?, -- it chased
	-- One of its moves landed `status` on an enemy: once per move, or once per round.
	onInflict: { status: StatusId, effects: { Effect }, oncePerRound: boolean? }?,
	onComboBlocked: { Effect }?, -- its immunity stopped a combo state
	-- Raid bosses: enemies landed this many chases on it in one chain (once per chain).
	onLongChain: { chases: number, effects: { Effect } }?,
	noHealingWith: { StatusId }?, -- while it has one of these, nothing heals it
	-- Once per battle: survives a lethal blow at 1 HP, can't drop lower that turn, then runs these.
	lastStand: { Effect }?,
	custom: string?,
}

export type Stats = {
	hp: number,
	atk: number,
	def: number,
	critRate: number, -- 0..1
	critDmg: number, -- multiplier, 1.5 = 150%
}

-- Keyed by KitSlot. Playable units always have all four (validated in tests/content);
-- mobs always have an ATTACK and may lack the rest.
export type Kit = { [KitSlot]: MoveDef }

-- Another shape a unit can take in battle (TRANSFORM). Same stats, HP and cooldowns, other moves.
export type Form = {
	id: string, -- also names its art
	name: string,
	kit: Kit,
}

-- Fully resolved unit going into a battle (level, gear, awakening already applied).
export type UnitSnapshot = {
	defId: string,
	name: string,
	element: Element,
	stats: Stats,
	kit: Kit,
	passive: PassiveDef?,
	form: Form?,
	-- Raid bosses, whose HP belongs to several battles at once.
	startHp: number?, -- HP it has left; default all of it
	poisonHp: number?, -- Poison takes its share of this instead of max HP
}

-- Index = formation slot (1..4) = turn order.
export type TeamSnapshot = { UnitSnapshot }

-- A pet helps one side: a small bonus for the whole team, and one act as the
-- battle starts. It isn't a unit, so nothing can target or hurt it.
export type PetSnapshot = {
	id: string,
	name: string,
	level: number,
	element: Element,
	-- Shares added to every unit's stat. Crit rate is added as it is; healing makes
	-- every heal the team gets bigger.
	team: { hp: number?, atk: number?, def: number?, critRate: number?, healing: number? },
	-- `on` picks who `effects` land on, one after the other. DAMAGE uses the
	-- team's average ATK.
	start: { name: string, on: "ALLIES" | "FRONT_ENEMIES" | "ENEMIES", effects: { Effect } },
}

export type StatusInstance = {
	id: StatusId,
	duration: number,
	stacks: number,
	-- BURN: damage per tick; SHIELD: remaining absorb; Attack / Defense Up or Down and Regen: strength, 0 = usual
	value: number,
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
	form: Form?, -- the shape it can take
	formId: string?, -- the shape it is in now, if not its own
	formTurns: number?, -- ends of its turns left until it changes back
	ownKit: Kit, -- the moves it goes back to
	cooldowns: { [ActionSlot]: number }, -- ATTACK is always 0
	statuses: { [StatusId]: StatusInstance },
	healing: number?, -- share added to every heal it gets, from the team's pet
	poisonHp: number?, -- see UnitSnapshot
	comboState: ComboState?,
	chasedThisRound: boolean,
	inflictRound: number?, -- round in which a once-per-round `onInflict` last ran
	lastStandTurn: number?, -- state.turnCount when `lastStand` was used up
	lastStandPending: boolean?, -- used, but its effects haven't run yet
}

export type BattleOptions = {
	opener: Side?, -- PvE: "A" (player); async PvP: defender
	manual: { [Side]: boolean }?, -- sides that wait for TurnInput
	focus: { [Side]: string }?, -- auto-mode focus target per side
	maxRounds: number?,
	secondSideShield: number?, -- share of max HP the non-opening side starts shielded for
	pets: { [Side]: PetSnapshot }?,
}

export type Phase = "TURN_START" | "AWAIT_ACTION" | "ENDED"

export type Event = { [string]: any }

export type BattleState = {
	units: { [string]: Unit },
	sides: { [Side]: { string } }, -- unit ids in slot order
	opener: Side,
	options: BattleOptions,
	round: number,
	turnCount: number, -- turns started so far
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

-- What an action will most likely do to one target (BattleSim.forecast).
export type Forecast = {
	chasers: { string }, -- in order
	damage: number, -- average over a few rolls, chases included
	lethal: boolean, -- defeats the target on every roll tried
}

export type ChainPreview = {
	chasers: { string },
	totalHits: number,
}

return nil
