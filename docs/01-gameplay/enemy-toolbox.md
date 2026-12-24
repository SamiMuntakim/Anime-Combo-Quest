# Enemy Toolbox

> **Status:** Built · **Parent:** [OVERVIEW.md](./OVERVIEW.md) · **Code:** `src/shared/BattleSim` (types in `Types.luau`) · **Who is in which world:** [story-bible.md](./story-bible.md)

Everything a world can use to feel different in battle: tricks for its enemies, phases for its bosses, and one rule for the battlefield. It is all data. The fight, the replay check on the server, Auto, the icons, the callouts and the tips already know every field on this page, so a new world needs no code.

The `lua` examples on this page are run by `tests/content/toolbox`, so they can be copied as they are.

---

## 1. Where things go

| What | File |
|---|---|
| Enemies, their moves and passives | `src/shared/Data/Worlds/<World>.luau`: `mobs` and `moves` |
| Stages, and the battlefield rule of a stage | `src/shared/Data/Story/<World>.luau`: `field = { … }` in a stage |
| Borrowed art, move staging, colours of a boss's fire and flashes, a tip per stage | `src/client/Battle/Worlds/<World>.luau`: `standIns`, `staging`, `styles`, `tips` |

A whole world file with one boss:

```luau
local Crew = require("../Crew")
local Types = require("../../BattleSim/Types")

local crew = Crew("lantern", "Lantern Crew") -- id prefix, faction

local mobs: { Crew.MobDef } = {
	-- key, name, title, element, hp, atk, def, slots besides ATTACK, passive
	crew("moth", "Flutter", "Lamp Fan", "WIND", 580, 340, 50),
	crew("keeper", "Wick", "Elite Lamp Keeper", "FIRE", 1250, 370, 90, { "SKILL", "ULT" }, {
		id = "lantern_keeper_trick",
		name = "Second Wick",
		text = "At half HP, lights a bigger lamp and gets a new Skill.",
		phases = {
			{ below = 0.5, name = "Bigger Lamp", moves = { SKILL = "lantern_keeper_skill2" } },
		},
	}),
}

local moves: { Types.MoveDef } = {
	{ id = "lantern_moth_attack", name = "Bonk", slot = "ATTACK", target = "SINGLE_ENEMY", hits = 1,
		effects = { { op = "DAMAGE", mult = 0.8 } } },
	{ id = "lantern_keeper_attack", name = "Lamp Swing", slot = "ATTACK", target = "SINGLE_ENEMY", hits = 1,
		effects = { { op = "DAMAGE", mult = 0.8 } } },
	{ id = "lantern_keeper_skill", name = "Hot Wax", slot = "SKILL", target = "SINGLE_ENEMY", hits = 2, cooldown = 3,
		effects = { { op = "DAMAGE", mult = 1.1 }, { op = "STATUS", status = "BURN" } } },
	{ id = "lantern_keeper_skill2", name = "Hotter Wax", slot = "SKILL", target = "AOE_ENEMY", hits = 2, cooldown = 3,
		effects = { { op = "DAMAGE", mult = 0.7 }, { op = "STATUS", status = "BURN" } } },
	{ id = "lantern_keeper_ult", name = "Lights Out", slot = "ULT", target = "AOE_ENEMY", hits = 3,
		effects = { { op = "DAMAGE", mult = 1.0 }, { op = "STATUS", status = "SLEEP", chance = 0.5 } } },
}

return { mobs = mobs, moves = moves }
```

- Move ids are `<prefix>_<key>_attack`, `_skill`, `_ult`, `_chase`. Moves a phase switches to may have any new id. All of them go into `moves`.
- An enemy with a slot list is an elite and must have `"SKILL"`. An enemy without one can still have a passive: pass `nil` for the slots.
- `name` and `text` of the passive are what the player reads. Tapping the enemy shows them, in battle and on the stage screen. At most 24 and 90 letters.
- Write names of passives, phases and battlefield pulses without a `!` at the end. The battle shouts them and adds one, unless the name already ends in `!`, `?` or `.`.
- An Ult is first ready on the enemy's 2nd turn and then every 5th; a Skill on the 1st and every 3rd. `cooldown` and `initialCooldown` on the move change that.

---

## 2. Effects

Moves, passives, phases and battlefield rules all use the same list of effects. They run in order.

| `op` | Fields | Does |
|---|---|---|
| `DAMAGE` | `mult`, `scale?` | `mult` × ATK. With `scale = "MAX_HP"`: that share of the target's max HP. Element, crits and DEF don't matter; a Shield still soaks it up |
| `HEAL` | `mult`, `scale?` | `mult` × own ATK, or a share of max HP: `"MAX_HP"` (of who gets it), `"CASTER_MAX_HP"` |
| `SHIELD` | `mult`, `scale?`, `duration?`, `adds?` | Same scales as `HEAL`. The larger shield stays, unless `adds = true` |
| `STATUS` | `status`, `duration?`, `chance?`, `amount?` | See section 3. `chance = 0.5` is half the time |
| `CLEANSE` | `count?` | Removes debuffs, worst first (default 1) |
| `DISPEL` | `count?` | Removes the target's buffs (default 1) |
| `SKILL_CHARGE`, `ULT_CHARGE` | `count?` | Skill or Ult ready that many turns sooner (default 1) |
| `TAUNT` | `duration?` | Enemies have to target it |
| `COMBO` | `state` | Launches. **Moves only**: does nothing in passives, phases and battlefield rules |

`scope` says who an effect lands on:

| `scope` | Lands on |
|---|---|
| `"TARGETS"` | Whoever the move hits. In a passive: see the table in section 4. The usual one |
| `"SELF"` | The unit itself. The usual one for `SKILL_CHARGE`, `ULT_CHARGE` and `TAUNT` |
| `"ALLIES"` | Its whole side, itself included |
| `"LOWEST_HP_ALLY"` | The ally with the least HP (in %), maybe itself |
| `"ENEMIES"` | All enemies |
| `"LOWEST_HP_ENEMY"` | The enemy with the least HP (in %) |
| `"RANDOM_ENEMY"` | One enemy. Every effect rolls again |
| `"PRIMARY"`, `"OTHERS"` | Moves only: the one aimed at, and everyone else it hits |

What passives, phases and battlefield rules do can't be dodged, launches nobody and doesn't set off counterattacks.

**Aim.** `aim` on a move says whom Auto prefers: `"FRONT"`, `"BACK"`, `"LOWEST_HP"` or `"MARKED"` (whoever has a Mark).

---

## 3. Statuses

Three are new. The others are in [CONTRACTS.md §1.2](../CONTRACTS.md).

| Status | Does | Lasts |
|---|---|---|
| `FREEZE` | Loses its next turn, can't chase or counterattack. The next move that hurts it does **+50%** and breaks the ice | 1 turn, always |
| `SLEEP` | Loses its turns, can't chase or counterattack. **Any** hit wakes it, with no bonus. Burn, Poison and a pet's own hits don't | 2 turns, or `duration` |
| `MARK` | The next **chase** that hits it does **+40%** and uses the Mark up | 2 turns, or `duration` |

- `amount` changes the bonus: `{ op = "STATUS", status = "MARK", amount = 0.6 }`.
- After losing a turn to Stun, Charm, Freeze or Sleep, a unit is immune to all four for 1 turn. Nobody can be locked out of the whole fight.
- Freeze and Sleep can't be stacked or made longer.
- They take the *next* turn. A unit that is stopped by something its own `onTurns` or `reviveAlly` set off (an answering `onStatusReceived`, a phase) still acts, and loses the turn after. Nothing in the game does that today.
- **Put `DAMAGE` before `FREEZE` or `SLEEP`** in a move. The other way round, the move breaks its own ice.
- Cleanse takes off, in this order: Stun, Freeze, Sleep, Charm, Silence, Provoke, Poison, Burn, Mark, Defense Down, Attack Down.
- Auto leaves sleepers alone, breaks ice with Skills and Ults, and chases into Marks.

The effects of a move that freezes:

```lua
effects = {
	{ op = "DAMAGE", mult = 0.8 },
	{ op = "STATUS", status = "FREEZE", chance = 0.5 },
},
```

---

## 4. Passives

A mob has one passive, but the passive can have as many of these fields as you like. One or two is right: a player should be able to say what the trick is.

"Runs effects" fields, and who `TARGETS` is in them:

| Field | When | `TARGETS` |
|---|---|---|
| `phases` | HP drops to a line (section 5) | itself |
| `onTurns` | At the start of every Nth turn it can use | itself |
| `onAllyDefeated` | An ally fell; once for each | itself |
| `onStatusReceived` | An enemy gave it a debuff; once a round | that enemy |
| `onChained` | An enemy chain with enough chases on it is over, and it still stands | the last chaser |
| `onBattleStart` | The battle starts | itself |
| `onKill`, `onEachKill` | Its move beat someone: once a move, or once for each | itself |
| `onChase` | It chased | itself |
| `onInflict` | Its move landed `status` on an enemy | itself |
| `onDodge` | It dodged a move | the attacker |
| `onComboBlocked` | Its `immuneComboStates` stopped a launch | itself |
| `onLongChain` | The enemy's Nth chase in one chain hit it (in the middle of the chain) | itself |
| `lastStand` | Once a battle: a deadly hit leaves it at 1 HP for that turn | itself |

**Where `TARGETS` is itself, anything harmful needs a `scope`**, or the unit hits itself. The tests catch this.

Reactions wait until the move and its whole chain are over, so they never cut a combo short. (`onLongChain`, `onChase`, `onDodge`, `onKill`, `onInflict` and `lastStand` run at once.)

### `onTurns`: something on a beat
`every`: each how many of its turns. Turns lost to Stun and the like don't count.
```lua
passive = {
	id = "example_beat",
	name = "Tea Break",
	text = "Every 2nd turn, sips tea and heals.",
	onTurns = { every = 2, effects = { { op = "HEAL", scale = "MAX_HP", mult = 0.06 } } },
},
```

### `onAllyDefeated`: angry about its friends
```lua
passive = {
	id = "example_grief",
	name = "Hey, My Crew",
	text = "Hits harder when a friend falls.",
	onAllyDefeated = { { op = "STATUS", status = "ATTACK_UP", amount = 0.2 } },
},
```

### `onStatusReceived`: pays debuffs back
`statuses`: which ones (leave it out for any debuff). Pets and the battlefield don't set it off.
```lua
passive = {
	id = "example_mirror",
	name = "Right Back At You",
	text = "Burn or Poison it, and you get weaker.",
	onStatusReceived = {
		statuses = { "BURN", "POISON" },
		effects = { { op = "STATUS", status = "ATTACK_DOWN" } },
	},
},
```

### `onChained`: answers long chains, or holds a grudge
`chases`: how long the chain has to be. With `damageVsStatus`, the unit hits whoever it marked harder.
```lua
passive = {
	id = "example_grudge",
	name = "I Saw That",
	text = "Marks whoever ends a chain of 2 on it, and hits them harder.",
	onChained = { chases = 2, effects = { { op = "STATUS", status = "MARK" } } },
	damageVsStatus = { MARK = 0.3 },
},
```
Give one of its moves `aim = "MARKED"`, so it goes after them.

### `reviveAlly`: gets a friend back up
Once a battle, at the start of its own turn: the first fallen ally returns with `hp` of its max HP, without its old statuses. Beat this one first, or Stun it.
```lua
passive = {
	id = "example_revive",
	name = "Up You Get",
	text = "Once, helps a fallen friend back up. Beat it first!",
	reviveAlly = { hp = 0.3 },
},
```

### `protects`: takes hits for others
Takes `share` of the damage aimed at `ally` (a mob id; leave it out for everyone). Not while Stunned, Frozen or asleep.
```lua
passive = {
	id = "example_bodyguard",
	name = "Behind Me",
	text = "Takes a third of the damage aimed at its friends.",
	protects = { share = 0.35 },
},
```

### `immuneWhile`: untouchable until the others are gone
No damage, launches or debuffs while `ally` stands (a mob id; leave it out for any ally). Burn and Poison it already has go on. Two that wait for each other can never be beaten, and it must never Taunt; the tests catch both.
```lua
passive = {
	id = "example_curtain",
	name = "Behind The Curtain",
	text = "Can't be hurt while a friend stands. Beat them first!",
	immuneWhile = {},
},
```

### `damageCap`: no single blow is enough
One hit effect takes at most this share of its max HP. Each chase counts by itself, so chains are the answer. Burn and Poison aren't capped.
```lua
passive = {
	id = "example_cap",
	name = "Too Tough",
	text = "No single move takes more than a tenth of its HP. Chain it!",
	damageCap = 0.1,
},
```

### `immuneStatuses`: shrugs some off
```lua
passive = {
	id = "example_calm",
	name = "Very Awake",
	text = "Can't be put to sleep, stunned or frozen.",
	immuneStatuses = { "SLEEP", "STUN", "FREEZE" },
},
```

### The older fields
These do the same as on heroes. All of them in one example, with what each means:
```lua
passive = {
	id = "example_older",
	name = "Kitchen Sink",
	text = "Only here to show the fields. Pick one or two!",
	immuneComboStates = { "KNOCKDOWN" }, -- HIGH_FLOAT, LOW_FLOAT, KNOCKDOWN, KNOCKBACK can't land
	onComboBlocked = { { op = "STATUS", status = "COUNTERATTACK" } },
	onBattleStart = { { op = "SHIELD", scale = "MAX_HP", mult = 0.1, scope = "ALLIES" } },
	onLongChain = { chases = 3, effects = { { op = "STATUS", status = "DEFENSE_UP" } } },
	onKill = { { op = "SKILL_CHARGE" } },
	onChase = { { op = "HEAL", scale = "MAX_HP", mult = 0.03 } },
	onDodge = { { op = "DAMAGE", mult = 0.5 } }, -- the attacker
	onInflict = { status = "BURN", oncePerRound = true, effects = { { op = "ULT_CHARGE" } } },
	lastStand = { { op = "HEAL", scale = "MAX_HP", mult = 0.15 } },
	damageVsStatus = { BURN = 0.2 }, -- +20% against burning targets
	damageVsLowHp = { below = 0.4, bonus = 0.25 }, -- +25% against targets under 40% HP
	damagePerMissingHp = { step = 0.1, bonus = 0.05, max = 0.4 }, -- +5% per 10% HP it lost, at most +40%
	critRateVsComboState = 0.3, -- crits more against launched targets
	maxHpPct = 0.1, -- 10% more HP
	healingPct = 0.2, -- its heals are 20% bigger
	overhealShield = 0.5, -- half of its healing past full HP becomes a Shield
	poisonMaxStacks = 4, -- its Poison stacks to 4 instead of 3
	noHealingWith = { "BURN" }, -- while it burns, nothing heals it
	chaseVsStatus = { status = "MARK", triggers = { "KNOCKBACK" } }, -- extra chases on marked targets
},
```

---

## 5. Boss phases

`phases` is a list, from the highest line to the lowest.

| Field | Meaning |
|---|---|
| `below` | Share of max HP. The phase begins when HP is at or below it. Once a battle |
| `name` | Big words on the screen. At most 24 letters; a shout works best |
| `effects?` | What happens. `TARGETS` is the boss itself |
| `moves?` | Moves it uses from now on: `{ SKILL = "move_id" }`, also `ATTACK`, `ULT`, `CHASE`. Other slots stay |
| `holds?` | `true`: HP stops at the line until the phase has begun |

```lua
passive = {
	id = "example_phases",
	name = "Two More Tricks",
	text = "Gets tougher at 60% HP and wilder at 30%.",
	phases = {
		{
			below = 0.6,
			name = "Now I'm Awake",
			effects = {
				{ op = "CLEANSE", count = 3 },
				{ op = "SHIELD", scale = "MAX_HP", mult = 0.1 },
				{ op = "STATUS", status = "FREEZE", scope = "RANDOM_ENEMY" },
			},
		},
		{
			below = 0.3,
			name = "No More Mr. Nice",
			holds = true,
			moves = { SKILL = "duskveil_umbra_skill" },
			effects = { { op = "STATUS", status = "ATTACK_UP", amount = 0.2 } },
		},
	},
},
```

**Exactly when.** The phase begins after the move that crossed the line and its whole chain, before counterattacks. It also begins after Burn, Poison, a counterattack or the battlefield took the HP.

**Damage past the line counts.** A chain that takes the boss from 70% to 20% leaves it at 20%, and both phases above begin, one after the other. A blow that beats the boss from above a line skips the phase.

**With `holds = true`** HP stops exactly at the line and the rest of that combo's damage is lost. Use it for a phase that nobody should miss, once per boss.

**New moves.** A new `SKILL` or `ULT` is ready on the boss's next turn, unless the move has `initialCooldown`. The boss keeps moves from earlier phases until a later one replaces them. A phase can give it a slot it didn't have.

---

## 6. The battlefield's rule

`field` in a stage. It works on both sides, and Hard Mode has it too. The player reads it on the stage screen, and in battle under the fighters at the start; tapping its name under PAUSE shows it again.

| Field | Meaning |
|---|---|
| `id`, `name`, `text` | Name at most 16 letters, text at most 90. The same `id` always has the same name |
| `pulses` | Things that happen as a round starts, see below |
| `stats` | Shares added for the whole battle: `{ element?, side?, hp?, atk?, def?, critRate? }`. `side = "A"` is the player, `"B"` the enemies |
| `healing` | Share added to every heal, Regen included: `-0.5` halves, `0.5` is half more, `-1` stops all |
| `chases` | How often each unit may chase in a round (usually 1), 1 to 3 |
| `chainLimit` | At most this many chases in one chain |
| `longChain` | `{ from, bonus }`: chase number `from` of a chain, and every later one, does `bonus` more |
| `ultFrom` | No Ults before this round. The Ult button shows the round |

A pulse:

| Field | Meaning |
|---|---|
| `every?` | Every how many rounds (default 1) |
| `from?` | First round (default: the same as `every`) |
| `on` | `"ALL"`, `"A"`, `"B"`, `"FRONT"`, `"BACK"` (rows of both sides), `"RANDOM"`, `"LOWEST"` (one unit), `"RANDOM_EACH"`, `"LOWEST_EACH"` (one of each side) |
| `name?` | Words on the screen (default: the battlefield's name). At most 24 letters |
| `effects` | Land on whoever `on` picks, so no `scope`. `DAMAGE`, `HEAL` and `SHIELD` need `scale = "MAX_HP"` |

Pulses can beat units. Burn from the battlefield uses the average ATK of everyone standing. An enemy with `immuneWhile` is safe from pulses too.

```lua
field = {
	id = "example_snow",
	name = "Snowball Yard",
	text = "Every 3rd round, a snowball freezes someone on each side.",
	pulses = {
		{ every = 3, on = "RANDOM_EACH", name = "Snowball", effects = { { op = "STATUS", status = "FREEZE" } } },
	},
},
```
```lua
field = {
	id = "example_steam",
	name = "Leaky Boiler",
	text = "Steam hurts the front row every 2nd round.",
	pulses = {
		{ every = 2, from = 3, on = "FRONT", effects = { { op = "DAMAGE", scale = "MAX_HP", mult = 0.05 } } },
	},
},
```
```lua
field = {
	id = "example_stage",
	name = "Center Stage",
	text = "Everyone chases twice a round. From the 3rd chase on, chases hit harder.",
	chases = 2,
	longChain = { from = 3, bonus = 0.25 },
},
```
```lua
field = {
	id = "example_moon",
	name = "Big Moon",
	text = "Dark units hit harder, and healing is a little weaker.",
	stats = { { element = "DARK", atk = 0.1 } },
	healing = -0.25,
},
```
```lua
field = {
	id = "example_quiet",
	name = "Quiet Library",
	text = "Shh! No Ults before round 3, and chains stop after 2 chases.",
	ultFrom = 3,
	chainLimit = 2,
},
```

---

## 7. Numbers

Measured on stage 2-10 (one boss with friends), with the starter team on Auto, 200 battles each. Each row adds one thing to the boss or stage. "At par" is a team at the recommended power, "a little weak" is three steps below it.

| Added | Wins, a little weak | Wins, at par | Rounds, at par |
|---|---|---|---|
| Nothing | 64% | 100% | 7.0 |
| Phase at 50%: Shield of 15% | 57% | 100% | 7.7 |
| Phase at 50%: heals 20% | 57% | 100% | 7.9 |
| Phase at 50%: freezes one hero | 68% | 100% | 7.3 |
| Phase at 50%: `holds`, Attack Up for 3 turns | 3% | 64% | 8.8 |
| `damageCap` 0.1 | 61% | 100% | 7.0 |
| `immuneWhile = {}` | 60% | 100% | 8.0 |
| `protects` everyone, 0.5 | 20% | 100% | 4.5 |
| `onAllyDefeated`: Attack Up | 3% | 61% | 8.4 |
| `onTurns` every 2nd: heals 10% | 14% | 100% | 8.0 |
| `onTurns` every 3rd: 0.5 damage to everyone | 0% | 14% | 10.2 |
| `reviveAlly` 0.4 | 6% | 99% | 7.2 |
| Battlefield: 5% to all, every round | 73% | 100% | 4.6 |
| Battlefield: 5% to the player only, every round | 3% | 69% | 8.7 |
| Battlefield: freezes one on each side, every 3rd | 82% | 100% | 6.9 |
| Battlefield: `healing = -0.5` | 0% | 4% | 10.2 |
| Battlefield: `chases = 2` | 0% | 93% | 7.6 |
| Battlefield: `chainLimit = 1` | 62% | 99% | 7.2 |
| Battlefield: `ultFrom = 4` | 0% | 0% | 4.0 |
| Battlefield: enemies +20% ATK | 0% | 14% | 8.0 |

What to take from it:

- **More damage is by far the most dangerous thing.** Attack Up, damage to everyone, weaker healing and late Ults (the team's heal is often an Ult) swing a fight more than any shield. Use `amount = 0.15` to `0.2` for Attack Up, 0.2 to 0.3 for damage to everyone, `healing` no lower than -0.25, `ultFrom` at most 3, and lower the stage's `atk` to make up for it.
- **Shields, heals and freezes in a phase are safe.** 10 to 20% of max HP. They cost the player about a round.
- **A trick that can't be seen isn't one.** A battle lasts 5 to 9 rounds: a pulse every 2nd or 3rd round shows up two or three times. `damageCap` above 0.15 changed nothing here; `onChained` with 3 chases almost never happened against this team, so ask for 2.
- **Lines at 0.6 to 0.5 and 0.3.** Above 0.7 the first chain skips past the opening moves; below 0.25 the boss is often beaten before it can begin. Two phases are plenty; keep `holds` for the last one.
- **Rules that hit both sides equally help whoever is ahead**, so they make a fair stage easier, not harder.
- **One new thing at a time.** Show a battlefield rule in an easy stage first, then let the boss build on it. Say it in the stage's `tips` line, too.

These are one boss and one team: always measure your own stage.

---

## 8. Checks

```
lune run tests/run content/toolbox     # spelling, texts, scopes, enemies nobody can beat, this page's examples
lune run tests/run content/data        # moves exist and fit their slots
lune run tools/stage_check story       # how strong a team each stage really needs
```

`tests/content/toolbox` says in words what to change. `stage_check` shows whether `power` in the stage file is honest: a team at that power should win at least 86% on Auto. If not, change the stage's `hp` and `atk` first and the trick second.
