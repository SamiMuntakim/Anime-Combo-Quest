# Sub-Plan: Combat System (Pure Rules & Math)

> **Status:** Skeleton v0.1 · **Planning Wave:** Wave 1A  
> **Parent:** [01-gameplay/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [PRD.md](../PRD.md), [CONTRACTS.md](../CONTRACTS.md)  
> **Feeds Into:** [fight-screen.md](./fight-screen.md), [roster-and-kits.md](./roster-and-kits.md), [move-and-vfx-design.md](../02-visuals-and-audio/move-and-vfx-design.md), [battle-sim-and-playback.md](../05-technical-architecture/battle-sim-and-playback.md)

---

## 1. Purpose & Scope

**Owns:** Every deterministic gameplay rule that `BattleSim` executes—formation, turn order, 5-part kits, targeting, 4 combo states, chase chain resolution, 5 status effects, element triangle, AI decision logic, damage/crit/resist formulas, and balance envelopes.  
**Does NOT own:** Visual choreography ([move-and-vfx-design.md](../02-visuals-and-audio/move-and-vfx-design.md)), HUD/controls ([fight-screen.md](./fight-screen.md)), or specific unit kits ([roster-and-kits.md](./roster-and-kits.md)).

---

## 2. Locked Foundations (from `GAME_DESIGN.md` §5)

- **4-slot formation, Speed and turn bars** ([GAME_DESIGN.md](../../GAME_DESIGN.md) §5.1, code in `src/shared/BattleSim/Bars.luau`): bars fill at each unit's Speed (80 to 120), a full bar acts and starts over at 0. Every bar begins half full (`Config.BAR_START`), so the fastest unit acts first; slots only break ties. Rounds are a steady clock: one turn of a unit with Speed 100. Position does not affect targeting or damage.
- **Who opens:** PvE = Player; Async PvP = Defender; Real-time PvP (later) = loser of coin flip gets first draft pick, other opens.
- **Fixed 5-part kit:** `Attack` (CD 0), `Skill` (CD ~3, ready turn 1), `Ult` (CD ~5, starts on CD), `Chase` (auto-trigger), `Passive` (always on, never applies combo states). Cooldown-only (no mana/energy/rage).
- **Primary target rule:** Player selects primary target. AoE hits all valid enemies, but **only the primary target** receives combo states and chases (*Naruto Online* rule).
- **4 Combo States:** `HIGH_FLOAT`, `LOW_FLOAT`, `KNOCKDOWN`, `KNOCKBACK`. Cannot be resisted by stats; cleared at start of affected unit's turn; blocked only by `Super Armor` (or single-state immunity passive).
- **Chain resolution:** Highest priority tie-breaker = lowest slot number among eligible units on acting side who haven't chased in this chain. Max 1 chase per unit per chain (max 4), in every chain. With all 4 heroes in it the team strikes every enemy: 60% of the last chaser's ATK on the target, 25% on the others; with the target knocked out, the first enemy still standing takes the 60% (`Config.TEAM_FINISH`, `TEAM_FINISH_OTHERS`; it adds 1 to the hit counter). **No chain cap, no damage falloff.** Stunned units cannot chase; Silenced units can.
- **Super Armor rule:** Never combined with `Taunt`. Legendary+ only; ≤ ~10% of roster. Conditional variants allowed (e.g., while Shielded, above 50% HP).
- **11 Status Effects (GDD §5.7, [CONTRACTS.md](../CONTRACTS.md) §1.2):** Debuffs `BURN`, `POISON` (max HP %, stacks to 3), `STUN` (grants 1-turn Stun Immunity after), `SILENCE`, `ATTACK_DOWN`, `DEFENSE_DOWN`; Buffs `SHIELD` (keep larger), `ATTACK_UP`, `DEFENSE_UP`, `REGEN`, `COUNTERATTACK`.
- **6 stats only:** `HP`, `ATK`, `DEF`, `CRIT_RATE`, `CRIT_DMG`, `SPD`. No accuracy, no status chance/resist — debuffs land as the skill text says (always, or a fixed % written on the skill).
- **Elements:** `FIRE > WIND > WATER > FIRE`; `LIGHT <-> DARK` mutual bonus. Disadvantage = glancing hits (reduced DMG, cannot crit).
- **Auto & Defense AI:** Action priority `Ult → Skill → Attack`. Target priority: (1) Taunt, (2) enemy with combo state team can chase, (3) element-weak enemy, (4) lowest HP. Focus target overrides 2–4.
- **Balance anchor:** Full opening turn (1 skill + 4-chase chain) deals **≤ 30–40% of a team's total HP**. Async PvP well-built attacker win rate target: **55–70%**.

---

## 3. Structured Gaps to Fill

### 3.1 Core Math & Damage Formulas *(TBD)*
- [ ] **Base Damage Formula:** Define exact ATK vs. DEF mitigation curve (e.g., `ATK * mult * (K / (K + DEF))` to prevent zero-damage tanks or runaway scaling).
- [ ] **Action Multiplier Budgets:** Target multiplier bands per slot:
  | Slot | Single-Target Mult Band | AoE Mult Band | Notes |
  |---|---|---|---|
  | `ATTACK` | `TBD` (e.g., 0.8–1.0x) | `N/A` | |
  | `SKILL` | `TBD` | `TBD` | Ready Turn 1 |
  | `ULT` | `TBD` | `TBD` | Starts on CD |
  | `CHASE` | `TBD` (lower than Skill to keep 4-chain ≤ 35% team HP) | `N/A` | Full damage, no falloff |
- [ ] **Crit & Glancing Formulas:** Base Crit Rate (`TBD%`), Base Crit DMG (`TBD%`), Element Advantage (`+TBD%` DMG, `+TBD%` Crit), Glancing (`-TBD%` DMG, 0% Crit, reduced status chance?).

### 3.2 Status Effect Exact Tuning *(TBD)*
| Status | Exact Scaling / Formula | Duration | Edge Cases to Specify |
|---|---|---|---|
| `BURN` | `TBD%` of caster ATK per turn | 2 turns | Snapshot caster ATK on apply vs. live ATK? |
| `POISON` | `TBD%` of target max HP per stack (cap 3) | 2 turns | Boss max-HP cap (essential for Raid/Wave bosses!) |
| `STUN` | Skip turn + disable Chase | 1 turn | Does Stun pause or tick cooldowns? |
| `SILENCE` | Attack-only | `TBD (1 or 2)` | Confirm CDs still tick down |
| `SHIELD` | `% max HP` or `% caster ATK` | 2 turns | Does Burn/Poison hit Shield first or bypass Shield? |

### 3.3 Cooldowns & Edge-Case Resolution Order *(TBD)*
- [ ] **Turn Start Order:** Exact deterministic sequence (e.g., 1. Clear own Combo State → 2. Tick Burn/Poison → 3. Check Death → 4. Tick Shield/Buff/Debuff durations → 5. Check Stun → 6. Decrement Cooldowns → 7. Act).
- [ ] **Starting Cooldown of Ult:** Exact value (starts at `CD = 2` vs `CD = 3` vs full `5`?).
- [ ] **Chase → Ult CD Reduction Rule:** Decide whether chasing reduces Ult CD by 1 (and if capped at once per round).
- [ ] **Mid-Chain Death Rule:** What happens if the primary target dies on Chase #2? (Chain ends immediately; remaining units keep their chase eligibility for the round.)
- [ ] **Guard & Taunt Edge Cases:** Interaction when two allies have Taunt; Guard + AoE damage; Guard when guardian is Stunned.
- [ ] **Wave Transition Rules (Multi-Wave PvE):** Do cooldowns, HP, shields, and status effects carry across waves in a 3-wave stage or Infinite Waves?
- [ ] **Draw / Infinite Stall Prevention:** Round limit (e.g., Round 30 tiebreaker or escalating "Sudden Death" damage buff in PvP).

### 3.4 AI Healer & Support Targeting *(TBD)*
- [ ] Extend AI rules for ally-targeted moves (`SINGLE_ALLY` heal/cleanse/shield: lowest HP %, most debuffs, etc.) so Auto mode plays Healers and Supports smartly.

---

## 4. Cross-Plan Interfaces

- **Outputs to `fight-screen.md` & `battle-sim-and-playback.md`:** Complete list of deterministic `BattleLogEvent` triggers and edge cases (multi-hit damage splitting, shield absorb display, glancing/crit flags).
- **Outputs to `roster-and-kits.md`:** Multiplier budgets, cooldown standards, and status rules that constrain every unit card.
- **Outputs to `progression-gear-pets.md`:** Exact stat-to-combat conversion so gear substats and pet passives balance cleanly.

---

## 5. Open Questions

- [ ] Should `POISON` have a boss-damage cap (e.g., capped at `X * caster ATK`) so Poison doesn't trivialize Raid/Infinite bosses?
- [ ] Does a unit that opens a chain with an `Attack`/`Skill`/`Ult` count as having used its Chase if it later triggers its own Chase in the same chain? *(Seed doc says yes: Gale Ronin starts with Attack and finishes with its own Chase on step 5 — confirm this stays!)*
- [ ] Should Async PvP attackers get a tuning lever (e.g., `-1` starting Ult CD) only if playtest win rate drops below 55%, or built into mode config from day 1?

---

## 6. Planning Definition of Done

- [ ] Every formula in §3.1–3.3 locked with exact numbers or named config constants.
- [ ] Turn-start/end resolution order written as an unambiguous pseudocode state machine.
- [ ] Worked spreadsheet/hand-sim verification of a 4v4 fight confirming opening chain = 30–40% team HP and 4–6 round average battle length.
- [ ] Cross-checked against `CONTRACTS.md` and promoted to `Locked`.
