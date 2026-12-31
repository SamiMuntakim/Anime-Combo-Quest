--!strict
-- Type contracts for BattleSim. Names match docs/CONTRACTS.md §1.

export type Side = "A" | "B"
export type ComboState = "HIGH_FLOAT" | "LOW_FLOAT" | "KNOCKDOWN" | "KNOCKBACK"
export type Element = "FIRE" | "WIND" | "WATER" | "LIGHT" | "DARK"

-- The 16 canonical statuses, plus internal tags (TAUNT, GUARD, DODGE, BRACE, STUN_IMMUNE) that
-- use the same duration machinery. CHARM skips one action and PROVOKE forces attacks
-- onto whoever applied it. FREEZE and SLEEP cost turns until a hit ends them, MARK waits
-- for a chase. TIDE is a store of stitches (its stacks) for a passive with `onAllyChase`.
-- LIFELINE saves whoever has it from the next enemy hit that would defeat it; it counts
-- rounds, not turns, and ends with whoever gave it. Neither can be dispelled.
export type StatusId =
	"BURN"
	| "POISON"
	| "STUN"
	| "CHARM"
	| "FREEZE"
	| "SLEEP"
	| "SILENCE"
	| "PROVOKE"
	| "MARK"
	| "ATTACK_DOWN"
	| "DEFENSE_DOWN"
	| "SHIELD"
	| "ATTACK_UP"
	| "DEFENSE_UP"
	| "REGEN"
	| "SPEED_UP"
	| "SPEED_DOWN"
	| "COUNTERATTACK"
	| "TAUNT"
	| "GUARD"
	| "DODGE"
	| "BRACE"
	| "TIDE"
	| "LIFELINE"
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
--   ENEMIES (all living ones), LOWEST_HP_ENEMY (by HP %), RANDOM_ENEMY: whoever the move
--   itself hits, so passives and phases can reach the other side too
export type Scope =
	"TARGETS"
	| "PRIMARY"
	| "OTHERS"
	| "SELF"
	| "ALLIES"
	| "LOWEST_HP_ALLY"
	| "ENEMIES"
	| "LOWEST_HP_ENEMY"
	| "RANDOM_ENEMY"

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
	| "BAR"
	| "BAR_STEAL"
	| "TRANSFORM"

-- What a Shield heals when it ends, in shares: `broken` of its full size if hits use it up, or
-- `expired` of its full size and `absorbed` of what it stopped if it lasts its time. Nothing if it
-- is stripped or replaced.
export type Mend = { broken: number, expired: number, absorbed: number }

export type Effect = {
	op: EffectOp,
	scope: Scope?,
	mult: number?, -- DAMAGE / HEAL / SHIELD multiplier
	-- HEAL / SHIELD: caster ATK (default), recipient max HP or caster max HP.
	-- DAMAGE with MAX_HP: a fixed share of the target's max HP. No element, crit or DEF.
	scale: ("ATK" | "MAX_HP" | "CASTER_MAX_HP")?,
	state: ComboState?, -- COMBO
	status: StatusId?, -- STATUS
	-- BAR: the share of a turn bar it fills, below zero empties; BAR_STEAL: the most it takes.
	-- STATUS: strength of an Attack / Defense Up or Down, Speed Up, Regen, Mark or Freeze (the extra
	-- damage of the hit that uses it up), or the share of ATK a Burn does, if not the usual one
	amount: number?,
	stacks: number?, -- STATUS: how many it starts with (default 1)
	perHit: boolean?, -- STATUS: `chance` is rolled for every hit of the move, and each success applies it
	extends: boolean?, -- STATUS: on a target that has it already, one more turn instead of a fresh start
	during: StatusId?, -- happens only while the caster has this status
	vs: StatusId?, -- happens only if the primary target has this status and doesn't dodge
	onDispel: boolean?, -- happens only if this move has just dispelled a buff
	duration: number?, -- STATUS / TAUNT / GUARD; TRANSFORM: turns spent in the other form, after this one
	adds: boolean?, -- SHIELD: goes on top of a shield that is already up
	mend: Mend?, -- SHIELD: heals whoever has it when it ends
	chance: number?, -- STATUS: fixed chance written on the skill (default 1)
	count: number?, -- CLEANSE / DISPEL: debuffs / buffs removed per target; *_CHARGE: turns off that cooldown (default 1)
	sureVs: StatusId?, -- against a target with this status, DAMAGE always crits and STATUS always lands
	missingHpBonus: number?, -- DAMAGE: extra share of damage at 0 HP, scaling with the caster's missing HP
	ignoreDef: boolean?, -- DAMAGE: treats the target's DEF as 0
	note: string?, -- what it means, for the player, if the usual words don't say it (always for TRANSFORM)
}

export type MoveDef = {
	id: string,
	name: string,
	slot: KitSlot,
	target: TargetRule?, -- a CHASE has none: it goes for the chain's target
	hits: number, -- cosmetic hit count for the combo counter / playback
	cooldown: number?, -- SKILL / ULT, defaults from Config
	initialCooldown: number?, -- defaults: SKILL 0 (ready turn 1), ULT Config.ULT_INITIAL_COOLDOWN
	triggers: { ComboState }?, -- CHASE only
	-- Which targets the AI prefers. Slots 1 and 3 are the front row, 2 and 4 the back;
	-- MARKED: whoever has a Mark.
	aim: ("FRONT" | "BACK" | "LOWEST_HP" | "MARKED")?,
	effects: { Effect },
	template: string?, -- playback move template (client only)
	vfx: string?,
}

-- A boss phase. It begins once, when the unit is at or below `below` of its max HP
-- and the combo that brought it there is over.
export type PhaseDef = {
	below: number, -- share of max HP; the list goes from high to low
	name: string, -- shown big on the screen
	holds: boolean?, -- HP can't drop past the line before the phase has begun
	effects: { Effect }?, -- as in a passive: SELF, ALLIES, ENEMIES, ...
	-- Move ids it uses from now on, by slot; the other slots stay as they are.
	moves: { [KitSlot]: string }?,
	kit: Kit?, -- those moves, looked up (BattleSim/Phases)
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
	-- Every hit on its main target does `bonus` more for each one that enemy took from it before, up to
	-- `max` of them. Turning to another enemy starts over, unless the last one has fallen.
	prey: { bonus: number, max: number }?,
	healingPct: number?,
	poisonMaxStacks: number?,
	immuneComboStates: { ComboState }?,
	overhealShield: number?, -- share of healing past full HP that becomes a Shield
	-- Also chases on these states, any number of times a round, if the target has `status`
	-- and nobody else can take the link. Never list a state the unit's own chase applies.
	chaseVsStatus: { status: StatusId, triggers: { ComboState } }?,
	evade: number?, -- chance to avoid an enemy move the way a Dodge does, without using one up
	onBattleStart: { Effect }?,
	onDodge: { Effect }?, -- avoided an enemy move
	onKill: { Effect }?, -- one of its moves defeated an enemy (once per move)
	onEachKill: { Effect }?, -- same, but runs once per enemy defeated
	onChase: { Effect }?, -- it chased
	-- After every chase of its side, its own included, while it has the status `spends`: uses up
	-- one stack of it and runs these. Not while the whole side is at full HP.
	onAllyChase: { spends: StatusId, effects: { Effect } }?,
	-- A move of its side, its own included, hurt an enemy that already had `status`. TARGETS is
	-- whoever used the move. Once per ally per turn, and not while that ally is at full HP.
	onAllyStrike: { status: StatusId, effects: { Effect } }?,
	-- One of its moves landed `status` on an enemy: once per move, or once per round.
	onInflict: { status: StatusId, effects: { Effect }, oncePerRound: boolean? }?,
	-- An enemy cleansed one of these that this unit had put there. Once per round, when the move and
	-- its chain are over. Wearing off, or costing its turn, doesn't count.
	onCleansed: { statuses: { StatusId }, effects: { Effect } }?,
	onComboBlocked: { Effect }?, -- its immunity stopped a combo state
	-- Raid bosses: enemies landed this many chases on it in one chain (once per chain).
	onLongChain: { chases: number, effects: { Effect } }?,
	-- After every `echo`th action of its own (Attack, Skill or Ult) it uses its Attack once more for
	-- free: on the same enemy, or the weakest one if that fell. Free Attacks and chases don't count.
	echo: number?,
	-- Each time it has lost this share of its max HP, its Ult is ready 1 turn sooner. Not in its other form.
	ultPerHpLost: number?,
	noHealingWith: { StatusId }?, -- while it has one of these, nothing heals it
	-- Once per battle: survives a lethal blow at 1 HP, can't drop lower that turn, then runs these.
	lastStand: { Effect }?,

	-- Mostly for enemies. What reacts to something runs when the move and its whole
	-- chain are over (docs/01-gameplay/enemy-toolbox.md).
	phases: { PhaseDef }?,
	immuneStatuses: { StatusId }?,
	damageCap: number?, -- one move takes at most this share of its max HP
	-- Can't be hurt, launched or given debuffs while an ally with this id (nil: any ally) stands.
	immuneWhile: { ally: string? }?,
	-- Takes `share` of the damage aimed at allies with this id (nil: everyone), while it can act.
	protects: { ally: string?, share: number }?,
	onAllyDefeated: { Effect }?, -- for each ally that fell
	-- An enemy gave it one of these (nil: any debuff); once per round. TARGETS is that enemy.
	onStatusReceived: { statuses: { StatusId }?, effects: { Effect } }?,
	-- An enemy chain with at least this many chases on it is over. TARGETS is the last chaser.
	onChained: { chases: number, effects: { Effect } }?,
	onTurns: { every: number, effects: { Effect } }?, -- at the start of every Nth turn it can use
	-- Once per battle, at the start of its turn: gets a fallen ally back up with this share of max HP.
	reviveAlly: { hp: number }?,
	custom: string?,
}

export type Stats = {
	hp: number,
	atk: number,
	def: number,
	critRate: number, -- 0..1
	critDmg: number, -- multiplier, 1.5 = 150%
	spd: number?, -- how fast its turn bar fills; default Config.BASE_SPEED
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

-- What a unique item does for whoever wears it (Data/Gear, run by BattleSim/Items).
export type ItemEffect = {
	id: string,
	name: string,
	healing: number?, -- its heals are this much bigger
	early: { rounds: number, bonus: number }?, -- more damage in the first rounds
	lowHp: { below: number, bonus: number }?, -- more damage to a target below this share of HP
	onBattleStart: { Effect }?,
	onFirstHit: { Effect }?, -- once per battle, on the first enemy it hits that still stands
	onChase: { Effect }?, -- on the target of each of its chases
	onAllyDefeated: { Effect }?, -- for each ally that fell
	onBelow: { share: number, effects: { Effect } }?, -- once per battle, below this share of HP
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
	items: { ItemEffect }?,
	-- Raid bosses, whose HP belongs to several battles at once.
	startHp: number?, -- HP it has left; default all of it
	startShare: number?, -- the same as a share of its max HP in this battle (The Margins)
	poisonHp: number?, -- Poison takes its share of this instead of max HP
	barResist: number?, -- share of pushes and steals of its turn bar that it shrugs off
}

-- Index = formation slot (1..4).
export type TeamSnapshot = { UnitSnapshot }

-- Who a pet's act lands on. FRONT_ENEMY is the first enemy standing in the front row.
export type PetTarget = "ALLIES" | "FRONT_ALLIES" | "ENEMIES" | "FRONT_ENEMIES" | "FRONT_ENEMY"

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
	-- team's average ATK. With `round` it waits until that round begins.
	start: { name: string, on: PetTarget, effects: { Effect }, round: number? },
}

-- Who a field's pulse lands on. *_EACH: one unit of each side.
export type PulseTarget = "ALL" | "A" | "B" | "FRONT" | "BACK" | "RANDOM" | "RANDOM_EACH" | "LOWEST" | "LOWEST_EACH"

-- A rule of the battlefield. It is on nobody's side.
export type FieldDef = {
	id: string,
	name: string,
	text: string, -- what the player reads
	-- Things that happen as a round starts: in round `from` (default `every`), and every
	-- `every` rounds (default 1) after it.
	pulses: { { every: number?, from: number?, on: PulseTarget, name: string?, effects: { Effect } } }?,
	-- Shares added to stats for the whole battle, for one element or everyone.
	stats: { { element: Element?, side: Side?, hp: number?, atk: number?, def: number?, critRate: number? } }?,
	healing: number?, -- share added to every heal, Regen included: -0.5 halves it
	chases: number?, -- times each unit may chase in one chain (default 1)
	chainLimit: number?, -- chases in one chain at most
	longChain: { from: number, bonus: number }?, -- the `from`th chase of a chain and later ones hit harder
	ultFrom: number?, -- no Ults before this round
}

-- A rule that only one side plays by, for modes where a player collects them (The
-- Margins). What each field does to a chain is in Boons, what `when` does in Triggers.
-- docs/01-gameplay/margins.md explains how to put one together.
export type Boon = {
	id: string,
	name: string,
	-- Chains
	counts: { [ComboState]: { ComboState } }?, -- a launch also counts as these, for chases
	-- A chase happens once more, with `mult` of its damage: chase number `link`, every
	-- `every`th, or the last one of the chain. The repeat is a chase like any other.
	again: { link: number?, every: number?, last: boolean?, mult: number }?,
	chases: { slot: number?, more: number }?, -- more chases a chain, for one slot or everyone
	looseLinks: number?, -- times a chain that anybody still allowed to chase does, whatever the launch
	chainLimit: number?,
	reverse: boolean?, -- the last slot is asked first
	awake: boolean?, -- Stun, Freeze and Sleep don't keep anyone from chasing
	leap: boolean?, -- if the target falls, the chain goes on with the next enemy
	launch: { slot: ActionSlot, state: ComboState }?, -- for moves of that slot that launch nobody
	spread: { status: StatusId, count: number }?, -- chases carry it from the target to this many others
	-- Hits
	hits: { HitRule }?,
	-- Things that happen
	when: { BoonRule }?,
	-- The start of the battle
	healing: number?, -- share added to every heal its side gets
	sooner: { SKILL: number?, ULT: number? }?, -- turns; below zero is later
}

-- More damage or crit chance for hits that fit everything given. Not for the hits of
-- passives, pets and boons themselves.
export type HitRule = {
	bonus: number?,
	crit: number?,
	per: ("LINK" | "ELEMENT" | "DEBUFF")?, -- for each chase before it in the chain, each
	-- different element among those before it, or each debuff on the target
	slot: KitSlot?,
	from: number?, -- chase number
	state: ComboState?, -- the target is in it
	row: ("FRONT" | "BACK")?, -- where the attacker stands
	helpless: boolean?, -- the attacker is Stunned, Frozen or asleep
	leapt: boolean?, -- the chain has jumped to another enemy
	vs: StatusId?,
}

-- LINK: one of the side's chases landed (`at` / `every` / `from`: which one of the chain).
-- LAUNCH: an action of theirs launched someone. CHAIN: a chain is over (`from` / `at`: how
-- long it was). ACTION: an action and its chain are over. KILL: an enemy fell in their
-- action. FALL: one of their own fell. START, ROUND (`every`, `from`): of the battle.
export type BoonMoment = "LINK" | "LAUNCH" | "CHAIN" | "ACTION" | "KILL" | "FALL" | "START" | "ROUND"
export type BoonRule = {
	on: BoonMoment,
	at: number?,
	from: number?,
	every: number?,
	state: ComboState?,
	slot: KitSlot?,
	effects: { Effect }, -- as in a passive; TARGETS is the chain's target, or the hero itself
}

export type StatusInstance = {
	id: StatusId,
	duration: number,
	stacks: number,
	-- BURN: damage per tick; SHIELD: remaining absorb; Attack / Defense Up or Down, Regen,
	-- Mark and Freeze: strength, 0 = usual
	value: number,
	sourceId: string?,
	allyId: string?, -- GUARD: the ally being guarded
	mend: Mend?, -- SHIELD: what it heals when it ends
	size: number?, -- SHIELD with `mend`: how much it could absorb at first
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
	items: { ItemEffect }?,
	itemStruck: boolean?, -- `onFirstHit` is used up
	itemHurt: boolean?, -- `onBelow` is used up
	poisonHp: number?, -- see UnitSnapshot
	comboState: ComboState?,
	chased: boolean, -- as often as it may, in the chain that is running
	chases: number, -- in that chain
	bar: number, -- turn bar, 0 to 1 (Bars)
	barResist: number?,
	mending: { amount: number, sourceId: string?, how: "BROKEN" | "EXPIRED" }?, -- a Shield with `mend` ended
	strikeTurns: { [string]: number }?, -- for `onAllyStrike`: state.turnCount when each ally last set it off
	inflictRound: number?, -- round in which a once-per-round `onInflict` last ran
	preyId: string?, -- the enemy it hunts, for a passive with `prey`
	preyStacks: number?,
	echoes: number?, -- actions since the last free one, for a passive with `echo`
	hurt: number?, -- HP lost that hasn't counted yet, for a passive with `ultPerHpLost`
	lastStandTurn: number?, -- state.turnCount when `lastStand` was used up
	lastStandPending: boolean?, -- used, but its effects haven't run yet
	phase: number, -- phases begun
	turnsActed: number, -- turns it wasn't Stunned or the like
	fell: boolean?, -- defeated, and its allies haven't reacted yet
	afflictedBy: string?, -- set off `onStatusReceived`, which hasn't run yet
	afflictedRound: number?, -- round in which that last ran
	undone: boolean?, -- set off `onCleansed`, which hasn't run yet
	undoneRound: number?, -- round in which that was last set off
	revived: boolean?, -- `reviveAlly` is used up
}

export type BattleOptions = {
	opener: Side?, -- PvE: "A" (player); async PvP: defender
	manual: { [Side]: boolean }?, -- sides that wait for TurnInput
	focus: { [Side]: string }?, -- auto-mode focus target per side
	maxRounds: number?,
	-- Share of max HP that the side whose first turn comes later starts shielded for.
	secondSideShield: number?,
	pets: { [Side]: PetSnapshot }?,
	field: FieldDef?,
	boons: { [Side]: { Boon } }?,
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
	turnOrder: { string }, -- who goes first of those who are ready at once (Bars.order)
	clock: number, -- time passed, in rounds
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
	team: boolean, -- that chain ends with the whole team's strike
	noLaunch: boolean, -- the target can't be launched by this, so nobody chases
}

export type ChainPreview = {
	chasers: { string },
	totalHits: number,
}

return nil
