# Game Design Document — Anime Combo Quest

> Status: Draft v0.8 · Last updated: 2026-12-20
> Owner: Sami · Contributors: add your name here

---

## 1. Pitch

A pixel-art anime gacha RPG on Roblox. The meta-game works like Anime Pixel Legends (summons, gear, pets, stages, auction house), but battles are **turn-based** with **Naruto Online-style chase combos**.

**What makes it different:** APL battles are real-time and play themselves. Ours are turn-based: you pick targets, time your ults and build a team whose kits and chases work together. Auto mode keeps it accessible for casual players.

## 2. Design Pillars

1. **Fights should feel like an anime fight.** Chases are the signature moment: setting up a chain and watching it go off is a big part of the fun. But like Naruto Online, chains are one layer of the battle, not the whole game. Team-building, ult timing, targeting, buffs/debuffs and elements matter just as much, and a team with no chain plan should still be viable.
2. **Simple to read, deep to build.** Each unit fits on one card. Depth comes from team-building and formation, not from complicated turns.
3. **Fair turns.** Speed runs from 80 to 120 and no gear adds to it, so a fast unit acts a little more often and nobody is locked out.
4. **Auto-first, manual-optional.** Everything has to work on auto. Manual play is for players who want the extra edge.

## 3. Inspirations (what we take, what we skip)

| Game | Take | Skip |
|---|---|---|
| Anime Pixel Legends | Meta-game: summons, gear, pets, stages, infinite waves, raids, auction house, pixel art style | Real-time auto combat |
| Naruto Online | Chase/combo system; AoE status only on primary target | — |
| Summoners War | Cooldown-based skills, target selection, element triangle, async arena | Speed as a gear race (first mover wins) |

### IP approach & risk

We're using the same approach as APL and most Roblox anime games: **characters inspired by well-known anime characters, with parody names** (e.g. "Sand Gourd Guardian").

Rules:

- **Names:** epithet-style parody names that hint at the character. Never the real name, nickname, clan name, village name or a franchise-specific title.
- **Skill names:** our own. Never the real technique name.
- **Art:** 100% drawn by us. Never traced, ripped or edited from official art, screenshots or other games' sprites.
- **No logos, symbols or text** from the original series (headbands, crests, clan symbols, etc.).

**Risk (be honest with ourselves):** a parody name does **not** make a character legally safe. What's protected is the character, and the more recognizable the design, the higher the risk. The realistic outcome if a rights holder complains is a DMCA takedown of the game or specific assets on Roblox.

Mitigations:

- Keep each character's art swappable (one sprite sheet per unit), so a single unit can be redesigned without touching the rest of the game.
- **Decided 2026-12-21:** characters should look like the character they're based on (hair, colors, outfit, props) and fight with movesets modeled on that character's signature abilities. Only names and move names are ours. See [docs/CONTRACTS.md](docs/CONTRACTS.md) §7.
- Every unit ships with a pre-made fallback sprite set so it can be swapped out quickly if a complaint comes in.
- If the game gets big, review the roster again before investing in marketing.

## 4. Core Loop

```
Clear stages → earn gems/gear/XP → summon units → upgrade & gear units
     ↑                                                    ↓
     └──── push harder stages / raids / PvP ←── build chain teams
```

Secondary loops: trading on the auction house, PvP seasons, events/banners.

---

## 5. Combat

### 5.1 Formation & turn order

- Teams have **4 slots**. Position does **not** affect targeting or damage.
- Every unit has a **Speed** and a **turn bar**. All bars fill at the same time, each at its unit's Speed. Whoever is full acts, then starts again from 0. Speed 120 acts six times while speed 100 acts five times.
- **The start:** every bar begins half full (`Config.BAR_START`), whatever the slot, so the fastest unit always acts first and even the slowest acts in round 1.
- Two bars full at the same moment: the lower slot goes first, the opener's side before the other.
- **Rounds** are a steady clock beside the bars: one lasts as long as a unit of Speed 100 needs for a turn. Stage goals, round limits, "every 2nd round" rules and once-per-round passives count these. Nothing that moves a bar changes them.
- The side whose first turn comes later starts with a small Shield where a mode asks for it (Arena).

**Moving bars.** Some moves boost an ally's bar, push an enemy's back, or steal from one and hand it to allies. A stolen part goes to the ally who acts soonest, then to the next. Speed Up and Slow change Speed by 20%. Raid bosses and elite enemies resist half of every push and steal. **Chases never move bars.** Combo Trials and Hero Stories keep everyone at Speed 100.

### 5.2 Who opens

| Mode | Opens |
|---|---|
| PvE (stages, waves, raids) | Player |
| Async PvP (arena) | **Defender**. The attacker has the info advantage (sees the defense and counter-picks); the defender gets the tempo advantage. |
| Real-time PvP (later) | Coin-flip loser gets first draft pick; the other player opens. |

### 5.3 Unit stats

Every unit has five stats. That's the whole list.

| Stat | What it does |
|---|---|
| **HP** | Health. The unit dies at 0. |
| **ATK** | Scales damage, Burn, and most heals/shields (the skill text says which stat it scales off). |
| **DEF** | Reduces damage taken. |
| **Crit Rate** | Chance for a hit to crit. **Varies by character, from 0%.** |
| **Crit Damage** | Damage multiplier on a crit. **150% for every character**; only gear raises it. |

**Damage formula (starting point, tunable):**

```
damage = ATK × skill multiplier × K / (K + DEF) × element modifier × crit
```

- `K` is a tuning constant (currently 200). With this shape, DEF always helps but never makes a unit immune.
- Element advantage / disadvantage: see 5.8.
- Attack Up / Down and Defense Up / Down (5.7) are % changes to ATK and DEF.

**Where stats come from:** character's stat profile (below) × rarity → level → awakening → gear (flat or %) → pets → buffs/debuffs in battle.

#### Stat profiles (per-character base stats)

Every character has its own base stats that fit who they are: an assassin crits a lot and breaks easily, a medic is sturdy and rarely crits. To keep this fair and easy to author, stats are built from **grades on a shared budget**, not hand-picked numbers.

**1. Grade each stat D–S.** HP, ATK, DEF and Crit Rate each get a grade:

| Grade | Cost | HP | ATK | DEF | Crit Rate |
|---|---|---|---|---|---|
| **S** | 5 | 640 | 160 | 120 | 25% |
| **A** | 4 | 590 | 140 | 100 | 15% |
| **B** | 3 | 540 | 120 | 80 | 10% |
| **C** | 2 | 490 | 100 | 60 | 5% |
| **D** | 1 | 440 | 80 | 40 | 0% |

Numbers are level-1 placeholders at Rare. Tune after simulation.

**2. Every character spends the same budget: 15 points** on HP, ATK, DEF, Crit and Speed (S 120, A 110, B 100, C 90, D 80). Being great at one thing means being weak at another. Two characters of the same rarity are always equal in raw stat total, so no unit is "just better."

**3. Rarity multiplies HP / ATK / DEF, never the grades.** Suggested: Rare ×1.0, Epic ×1.1, Legendary ×1.2, Mythic ×1.3. Crit Rate and Speed aren't multiplied. Rarity mostly buys better kits (6.1), so a Rare can still be a top pick in the right team.

**4. Levels keep the shape.** Every stat grows by the same % per level, so an S-ATK unit stays S-ATK forever. Gear lets players push a unit further in its strength or patch a weakness (e.g. crit gear on a D-crit unit works, but less well than on an S-crit unit).

**5. The kit can pay for stats.** A unit with an unusually strong kit (e.g. a chase that triggers on two states) may run 1 point under budget. A unit with a weak kit may run 1 over. Any exception is written down with the reason. Never more than ±1.

**Unit cards show the grades** (e.g. HP A · ATK B · DEF A · Crit D), not raw numbers, so players can read a character at a glance.

**Launch roster grades** (the first plan, before Speed, at 12 points; the real grades are in `src/shared/Data/Units.luau`):

| Unit | HP | ATK | DEF | Crit | Why |
|---|---|---|---|---|---|
| **Orange Fox Ninja** | **S** | B | C | C | Endless stamina. Outlasts people rather than one-shotting them. |
| **Lightning Avenger** | C | A | D | **S** | Precision assassin. Hits hard and crits often, goes down fast. |
| **Sand Gourd Guardian** | A | C | **S** | D | The sand wall. Almost never crits. |
| **Crow Eye Prodigy** | C | A | C | A | Calm, exact and lethal, but physically fragile. |
| **Copy Eye Sensei** | B | B | B | B | Does a bit of everything, like the techniques he copies. |
| **Cherry Blossom Medic** | A | B | A | D | Sturdy healer with real punching power, no precision. |
| **Rubber Captain** | A | A | B | D | Rubber body soaks hits; huge, wild punches that rarely land clean. |
| **Three Blade Swordsman** | C | **S** | D | A | Raw sword damage, slightly less precise than the Avenger. |
| **Water Breath Swordsman** | B | B | C | A | Precise sword forms; keeps getting back up. |
| **Bamboo Muzzle Demon** | **S** | B | B | D | Demon toughness and strong kicks, no finesse. |
| **Blindfolded Strongest** | D | A | **S** | C | Almost nothing gets through his barrier, but he's frail if it does. |
| **Spiky Gold Warrior** | A | **S** | C | D | Pure power and takes a beating; doesn't aim for weak points. |
| **Hairpin Healer** | B | A | A | D | Heals and barriers scale off ATK, so she needs it. |

**Stats we deliberately don't have:**

- **Accuracy or status resistance:** debuffs land as the skill text says (5.7).
- **Energy / mana:** combat is cooldown-only (5.4).

### 5.4 Unit kit (5 parts)

Every unit has exactly these five. No unit gets extras at any rarity.

| Part | Rule |
|---|---|
| **Attack** | No cooldown. Some units' attacks apply a combo state or status effect. |
| **Skill** | Cooldown 3 (tunable). **Ready on turn 1.** The unit's main job. |
| **Ult** | Cooldown 5 (tunable). **Starts on cooldown for both sides.** Should usually apply a combo state (chain starter). |
| **Chase** | Triggers automatically: "On [combo state] → hit and apply [combo state or nothing]." See 5.6. |
| **Passive** | Always on. Stats or rules. **Never applies combo states.** |

Combat is **cooldown-only**: no energy, rage, mana or skill points.

### 5.5 Targeting

- The player picks the target for every action (Summoners War style).
- Every action has a **primary target**:
  - Single-target: hits the primary target.
  - AoE: damages all valid targets, but **only the primary target receives the combo state**, and chases follow the primary target (Naruto Online rule).
  - Status effects (Burn, Poison, etc.) follow the skill text: an AoE Burn can hit everyone.
- **Taunt:** enemies must target this unit for X turns.
- **Guard (optional):** this unit takes a share of damage aimed at a specific ally.

### 5.6 Combo states & chases

There are two kinds of effects, and they must stay separate:

- **Combo states** (this section): short physical states that only exist to trigger chases. They're built to look good in animation.
- **Status effects** (5.7): normal buffs/debuffs with durations.

**Combo states (4):**

| State | What happens on screen |
|---|---|
| **High Float** | Target is launched high into the air |
| **Low Float** | Target is popped up just off the ground |
| **Knockdown** | Target is slammed into the ground |
| **Knockback** | Target is blasted away from the attackers |

They come in two pairs: High/Low Float (in the air) and Knockdown/Knockback (on the ground). Knockback is relative to the attackers, so it reads the same whichever side is attacking.

**Make it play like a fight scene.** Each chaser dashes/teleports to wherever the target currently is (in the air, on the ground, flying back, being pulled in), and the chase animation matches the direction:

- **High Float →** air combo, juggle, or spike into Knockdown
- **Low Float →** uppercut into High Float, or sweep into Knockdown
- **Knockdown →** ground stomp, kick into Knockback, or scoop into Low Float
- **Knockback →** dash after it and kick it into Low Float or High Float

A unit can chase on a state and apply the **same** state (e.g. High Float → High Float, an air juggle). Don't add a fifth state without a strong reason.

**Hits and the combo counter:**

- Every attack, skill, ult and chase has a **hit count** (e.g. a barrage = 8 hits, a single heavy punch = 1 hit). Damage is split across the hits.
- A big on-screen **combo counter** counts every hit in the chain. A good team should regularly reach **10–20+ hit combos**.
- Hit count is cosmetic: damage is balanced per action, not per hit. A 10-hit barrage doesn't automatically do more damage than a 1-hit slam.

**Chain resolution:**

1. An action applies combo state S to the primary target.
2. Find a unit on the acting side whose chase triggers on S and who hasn't chased in this chain. If several qualify, the one with the **lowest slot number** goes.
3. That unit plays its chase on the target and applies its chase's combo state (or none, which ends the chain).
4. Repeat from step 2 with the new state.

**Limits:**

- Each unit can chase in **every chain, once per chain**, including the unit that started it: at most 4 chases per chain.
- **Team combo:** when all 4 heroes took part in a chain, the whole team strikes every enemy: 60% of the last chaser's ATK on the target, 25% on the others. If the chain knocked the target out, the first enemy still standing takes the 60%. A 2-second cutscene goes with it (a tap skips it, Settings turns it off). Three get nothing extra: that is easy. Whoever launched counts. Mythics and Legendaries chase on two states, so they fit into more chains.
- **No chain cap and no damage falloff.** Every chase does full damage. Chases come every turn, so each one is small (about 25 to 65% of ATK). Big openings are controlled through damage tuning, not by weakening chains.
- A unit has only one combo state at a time; a new one replaces the old one.
- A unit **clears its combo state at the start of its own turn**, so it can't be held in a chain forever.
- Combo states can't be resisted by stats. MVP counter-play is a few units immune to one specific state. **Super Armor** (below) comes post-MVP.
- **Stunned units can't chase.** Silenced units can.

**Super Armor** (passive keyword, Naruto Online style) — **post-MVP, not in the first release:**

- The unit **can't receive combo states**, so chains can't be started or continued on it.
- It still takes full damage and **can** receive status effects (Burn, Poison, Stun, Silence, stat debuffs). Poison, Silence and Defense Down are its natural counters.
- **No unit may have both Super Armor and Taunt.** Taunt + Super Armor would force attackers onto an unchainable target and shut down the core system, especially on PvP defense.
- Rare: Legendary+ only, and no more than ~1 in 10 units in the roster.
- Variants allowed for design space: "Super Armor while Shielded", "Super Armor above 50% HP".

### 5.7 Status effects

| Effect | Type | Rule |
|---|---|---|
| **Burn** | Debuff | Damage at the start of the target's turn, based on the caster's ATK. Lasts 2 turns. Doesn't stack; reapplying refreshes duration. |
| **Poison** | Debuff | Damage at the start of the target's turn, based on the target's **max HP** (good against tanks). Stacks up to 3. Lasts 2 turns. |
| **Stun** | Debuff | Target skips its next turn and can't chase. After a stun ends, the unit is **immune to Stun for 1 turn** (stops stun-locks). |
| **Silence** | Debuff | Target can only use Attack (no Skill or Ult). Cooldowns still tick down. Chases still work. Lasts 1–2 turns. |
| **Attack Down** | Debuff | Target's ATK −X% (suggested 30%). Lasts 2 turns. |
| **Defense Down** | Debuff | Target's DEF −X% (suggested 50%). Lasts 2 turns. Good setup before a chain. |
| **Shield** | Buff | Absorbs damage up to a set amount. Lasts 2 turns or until broken. Doesn't stack; the bigger shield is kept. |
| **Attack Up** | Buff | ATK +X% (suggested 30%). Lasts 2 turns. |
| **Defense Up** | Buff | DEF +X% (suggested 50%). Lasts 2 turns. |
| **Regen** | Buff | Heals a % of the unit's **max HP** at the start of its turn (suggested 10%). Lasts 2 turns. Doesn't stack; reapplying refreshes duration. |
| **Counterattack** | Buff | When an enemy action hits this unit, it strikes back with its basic Attack (reduced damage, suggested 75%). Lasts 2 turns. See rules below. |

**Rules:**

- Durations tick down at the start of the affected unit's turn.
- Debuffs land as the skill text says: either always ("applies Stun") or with a fixed chance ("50% chance to Stun"). No stat rolls.
- Up/Down effects on the same stat don't stack with themselves (reapplying refreshes duration). An Up and a Down on the same stat can both be active and cancel out.
- **Counterattack rules:**
  - Triggers **at most once per enemy turn**, after that turn's action and its whole chain finish (it doesn't interrupt chains).
  - It **never applies combo states**, so it can't start a chain on the enemy's turn. It does apply any status effect on the unit's Attack.
  - Stunned units can't counter. A counter can't trigger another counter.
- Healers can **cleanse** debuffs.
- Same as combo states: keep this list short. New effects need a strong reason.

### 5.8 Elements

- Fire > Wind > Water > Fire. Light and Dark beat each other.
- Advantage: bonus damage and **+15% Crit Rate (flat)**, so even a 0%-crit unit can crit on advantage.
- Disadvantage: **glancing hits** (reduced damage, can't crit).

### 5.9 Auto mode & AI

Used for player auto mode **and** PvP defenses.

**Action choice:** Ult if ready → Skill if ready → Attack.

**Target priority:**

1. Must hit taunting units.
2. An enemy with a combo state its team can chase off.
3. An enemy weak to its element.
4. Lowest HP.

**Focus target:** on auto, the player can tap an enemy to force targeting (replaces steps 2–4).

### 5.10 Example units

> These are original placeholder units for explaining mechanics. The anime-inspired launch roster is in 6.9.

> **Gale Ronin** — Rare · Wind
> Attack (2 hits): Rising Slash, applies High Float
> Skill (3) (4 hits): Crosswind, single-target, applies Knockback
> Ult (5) (8 hits): Tempest Draw, AoE, primary target gets High Float
> Chase (3 hits): on Low Float → spinning uppercut, applies High Float
> Passive: +15% crit chance against targets in a combo state

> **Flame Fist** — Epic · Fire
> Attack (3 hits): Jab combo, applies Burn
> Skill (3) (5 hits): Blazing Combo, single-target, applies Knockdown + Burn
> Ult (5) (10 hits): Inferno Rush, AoE Burn, primary target gets High Float
> Chase (6 hits): on High Float → leaps up, air barrage, spikes target → applies Knockdown
> Passive: +20% damage to Burning enemies

> **Iron Monk** — Rare · Water
> Attack (1 hit): Palm Strike
> Skill (3): Stone Vow, taunt all enemies for 2 turns + Shield self
> Ult (5): Tidal Wall, Shield all allies
> Chase (3 hits): on Knockdown → ground shockwave, applies Knockback
> Passive: +20% max HP

> **Venom Shade** — Rare · Dark
> Attack (2 hits): Needle, applies Poison
> Skill (3): Hush, single-target Silence for 2 turns
> Ult (5) (6 hits): Nightfall, AoE Poison + Stun primary target
> Chase (2 hits): on Knockback → dashes after it, kunai flurry, applies Low Float + Poison
> Passive: Poison stacks up to 4 instead of 3

> **Lotus Sage** — Rare · Fire
> Attack (1 hit): Spirit Palm
> Skill (3): Bloom, heal lowest-HP ally + cleanse 1 debuff
> Ult (5): Sacred Garden, heal all allies + Shield all allies
> Chase (2 hits): on Knockdown → spirit burst, no state (ends chain), heals lowest-HP ally slightly
> Passive: +15% healing

**Example chain** (team in slot order: Gale Ronin, Flame Fist, Iron Monk, Venom Shade):

| Step | What happens | Hits | Combo |
|---|---|---|---|
| Gale Ronin attacks | Rising Slash pops the target into **High Float** | 2 | 2 |
| Flame Fist chases on High Float | Leaps up, air barrage, spikes it into **Knockdown** | 6 | 8 |
| Iron Monk chases on Knockdown | Ground shockwave sends it into **Knockback** | 3 | 11 |
| Venom Shade chases on Knockback | Dashes after it, kunai flurry pops it into **Low Float** | 2 | 13 |
| Gale Ronin chases on Low Float | Spinning uppercut sends it into **High Float** | 3 | 16 |
| — | Flame Fist already chased in this chain → it ends, and all four took part: Gale Ronin strikes once more | 1 | **17-hit combo** |

One basic attack, 17 hits, and it reads like a fight scene: launch, spike, blast away, chase it down, launch again.

### 5.11 Presentation

- Battle speed 1x / 2x (free), 3x with a game pass.
- Turn order bar always visible.
- Each combo state needs a clear target animation (launched high, popped low, slammed down, blasted away) and chasers move to wherever the target is.
- Big **combo counter** on screen during chains (e.g. "16 HITS!"), with escalating effects at 10 and 20 hits.
- Status effects show as small icons with turn counters above the unit.
- Unit cards show chase links with names and arrows (e.g. "High Float ↑ → Knockdown ↓"). Highlight units on your team whose chases link together.

---

## 6. Meta Systems

### 6.1 Units & progression

- Rarities: Rare, Epic, Legendary, Mythic (names TBD).
- Higher rarity = **better chase links and passives** (e.g. a chase that triggers on two combo states), not just bigger base stats.
- **Leveling:** XP items.
- **Awakening:** upgrades a unit's passive and/or ult. The unit keeps its 5-part kit. Never needs duplicates.
- **Duplicates:** the first 5 each give a small stat bonus. After that, Legendary and Mythic copies can be sold on the auction house; Rare and Epic copies become Gold.

### 6.2 Summons

- Normal banners cost Gems. A paid 10x summon with better odds costs Paid Gems (Robux only), as in APL.
- **Pity system** (guaranteed high-rarity after N pulls).
- **Odds shown in-game** (Roblox requirement for paid random items).
- Check `PolicyService` for paid-random-item restrictions by region.

### 6.3 Gear

- 2 slots per unit, with fixed stats (no random rolls).
- Stats: ATK, HP, DEF, Crit Rate, Crit Damage (see 5.3). Speed (80 to 120), which levels and gear don't change.
- Upgrading as a resource sink.
- Tradeable on the auction house.

### 6.4 Pets

- Don't take a team slot.
- Each pet: one **team-wide passive** + one **battle-start effect** (e.g. apply a status to an enemy, shield the team). Details TBD.

### 6.5 Stages & modes

- **Story:** chapters of stages, used to introduce systems gradually.
- **Infinite waves:** farming mode with boss waves.
- **Raids / bosses:** post-MVP.

### 6.6 Auction house

- Built **last**. Item duplication bugs kill trading games.
- Every trade runs on the server with session-locked data.
- Listing fee + sale tax as a currency sink.

### 6.7 PvP

**Async arena (first):**

- Players save a defense team; others attack it, played by the AI (5.9).
- Defender opens (5.2).
- Daily attack tickets.
- Rating-based matchmaking (Elo).
- Monthly seasons with rank rewards and a soft rating reset.
- Counter-play: cleansing healers, units immune to one combo state, Defense Up / Attack Down, element triangle.

**Real-time PvP (later):** draft with bans, 15-second turn timer, coin flip for draft/opener. Same combat rules.

### 6.8 Onboarding / gradual rollout

| Point | Unlock |
|---|---|
| First session | Summon, auto-battle, win. Elements shown as color advantage only. |
| Stage ~5–10 | Manual mode, targeting |
| Stage ~15–20 | Chases, introduced with a pre-built chain team |
| Mid-game | Awakening, gear upgrades, pets |
| Endgame | Raids, PvP, auction house |

### 6.9 Launch roster (draft)

Parody names, inspired by well-known characters. Kits are based on each character's signature abilities. Rarity, elements and kits are first drafts.

| Unit | Inspired by | Rarity | Element | Signature idea |
|---|---|---|---|---|
| **Orange Fox Ninja** | Naruto | Legendary | Wind | Clone barrage chase (high hit count); spiraling-orb ult causes Knockback |
| **Lightning Avenger** | Sasuke | Legendary | Dark | Lightning-blade skill with Stun; black-flame Burn ult |
| **Sand Gourd Guardian** | Gaara | Legendary | Wind | Sand shields and Counterattack; sand coffin ult Stuns. Gets **Super Armor** post-MVP |
| **Crow Eye Prodigy** | Itachi | Mythic | Dark | Illusion Silence/Stun; crows; black-flame Burn |
| **Copy Eye Sensei** | Kakashi | Epic | Wind | Copies the last enemy combo state; lightning hit |
| **Cherry Blossom Medic** | Sakura | Epic | Light | Heals; ground-smash skill applies Knockdown |
| **Rubber Captain** | Luffy | Legendary | Fire | Stretchy-arm uppercut chase applies Low Float; giant-fist ult causes Knockback |
| **Three Blade Swordsman** | Zoro | Epic | Wind | Multi-slash; tornado-slash skill applies High Float |
| **Water Breath Swordsman** | Tanjiro | Epic | Water | Flowing slashes; High Float → High Float air-juggle chase |
| **Bamboo Muzzle Demon** | Nezuko | Rare | Fire | Kick causes Knockback; blood-flame Burn |
| **Blindfolded Strongest** | Gojo | Mythic | Light | AoE Stun ult; Defense Up on self. Gets **Super Armor above 50% HP** post-MVP |
| **Spiky Gold Warrior** | Goku | Mythic | Light | Teleport-behind chase: on Knockback → kick into Low Float; energy-wave ult causes Knockback |
| **Hairpin Healer** | Orihime | Rare | Light | Barrier Shields; reverses one debuff |

Note: everyone wants their favorite at Mythic. Keep Mythic to a handful at launch and save the rest for later banners.

**Full kit example:**

> **Sand Gourd Guardian** — Legendary · Wind
> Attack: Sand Lash, single-target hit
> Skill (3): Sand Armor, Shield self + Guard the lowest-HP ally for 2 turns
> Ult (5): Desert Coffin, AoE damage + Stun primary target
> Chase (4 hits): on High Float → sand grip catches it midair and crushes it into the ground, applies Knockdown
> Passive: Auto Sand. Starts each battle with Counterattack for 2 turns.
> *(Post-MVP: Passive becomes **Super Armor**, can't receive combo states.)*

---

## 7. Technical Architecture

### 7.1 Principles

- **Server-authoritative everything.** Clients never decide outcomes.
- **Combat is a pure function:**

```lua
-- Same inputs → same outputs. Easy to test, impossible to cheat.
BattleSim.run(teamA, teamB, seed, options) --> battleLog
```

- The client only **plays back** the battle log (animations, numbers, chains).
- **Data-driven content:** units, skills, statuses, banners and stages are defined as data in ModuleScripts, so adding content doesn't mean changing combat code.

### 7.2 Services

| Need | Tool |
|---|---|
| Player data (units, gear, currency) | ProfileStore (session locking) |
| PvP matchmaking / leaderboards | MemoryStoreService sorted maps + DataStore |
| Summon odds/pity | Server only |
| Auction house | Server only, session-locked trades |

### 7.3 Repo & workflow

- **Rojo** to sync the repo with Roblox Studio, so code lives in Git.
- **Wally** for packages (if needed).
- **StyLua** (formatting) + **Selene** (linting), enforced in CI.
- Unit tests for `BattleSim` (chain resolution, cooldowns, targeting, caps).
- Branch per feature, PRs reviewed by at least one other person.

Suggested layout:

```
src/
  server/      -- services: data, summons, battles, pvp, auction
  client/      -- UI, battle playback
  shared/
    BattleSim/ -- pure combat logic
    Data/      -- Units, Skills, Statuses, Stages, Banners
tests/
docs/
  GAME_DESIGN.md
```

---

## 8. Scope & Milestones

### MVP
- [ ] `BattleSim`: turn order, kit, cooldowns, targeting, combo states & chases, status effects, elements, caps
- [ ] Battle playback UI (sprites, turn order bar, 1x/2x)
- [ ] Auto mode + AI targeting
- [ ] ~6–10 units
- [ ] Summoning with odds + pity
- [ ] Leveling + awakening
- [ ] Gear (basic)
- [ ] ~10 story stages + infinite waves
- [ ] Player data with ProfileStore

### Update 1
- [ ] Pets
- [ ] Super Armor keyword (5.6) + the units that use it
- [ ] Async PvP arena + seasons
- [ ] More units and stages

### Update 2+
- [ ] Raids / bosses
- [ ] Auction house
- [ ] Real-time PvP
- [ ] Monetization expansion (game passes, skins)

---

## 9. Open Questions

- [x] Game title and setting: Anime Combo Quest; APL-style anime-themed worlds with no overarching story ([PRD](./docs/PRD.md) D-01)
- [ ] Exact cooldown values and chase damage values
- [ ] Status effect numbers (Burn/Poison damage, Shield size, Silence 1 or 2 turns, Attack/Defense Up/Down %, Regen %, Counterattack damage)
- [ ] Stat grade numbers, grade costs (is an S in Crit worth the same as an S in ATK?), the 12-point budget, rarity multipliers and the damage constant `K`. Validate with BattleSim runs.
- [ ] Should chases reduce ult cooldown by 1? (makes chain teams ult more often)
- [x] Duplicate units: see §6.1 (PRD D-05)
- [x] Gear slot count: 2 (PRD D-07)
- [ ] Pet details (acquisition, upgrade path)
- [ ] Rarity names and summon rates
- [x] Monetization: same as APL, including a paid summon-animation skip (PRD D-02, D-04)
- [ ] Art pipeline: who makes sprites, sprite sheet format, animation frame budget

## 10. Not in scope (parked ideas)

- Main character / custom player ninja (Naruto Online / Ninja Saga style)
- Rank exams, talents/bloodlines, friend-borrowed units
- Skill points, energy or rage systems
- Position-based targeting
