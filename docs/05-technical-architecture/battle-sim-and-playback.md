# Sub-Plan: BattleSim Engine & Client Playback Architecture

> **Status:** Skeleton v0.1 · **Planning Wave:** Wave 3A  
> **Parent:** [05-technical-architecture/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [combat-system.md](../01-gameplay/combat-system.md), [fight-screen.md](../01-gameplay/fight-screen.md), [move-and-vfx-design.md](../02-visuals-and-audio/move-and-vfx-design.md), [data-models-and-content-pipeline.md](./data-models-and-content-pipeline.md)  
> **Feeds Into:** Implementation Phase 1 (Vertical Slice)

---

## 1. Purpose & Scope

**Owns:** The engineering design of the pure deterministic **`BattleSim` engine**, the **server-to-client execution protocol** (supporting both full-Auto/Async-PvP simulation AND interactive Manual turn choices without sacrificing server authority), the **`BattleLogEvent` wire format**, the **client playback state machine** (`1x / 2x / 3x / Skip` + hitstop), and the **automated unit/property test suite**.  
**Does NOT own:** Game design balance numbers ([combat-system.md](../01-gameplay/combat-system.md)) or sprite drawing ([move-and-vfx-design.md](../02-visuals-and-audio/move-and-vfx-design.md)).

---

## 2. Locked Foundations

- **Pure Deterministic Function (`GAME_DESIGN.md` §7.1):**
  ```lua
  -- Same inputs -> same outputs. Zero global math.random, zero Roblox Instance deps!
  BattleSim.step(state, actionInput) --> (nextState, turnEvents)
  BattleSim.run(teamA, teamB, seed, options) --> (finalState, battleLog)
  ```
- **Deterministic Seeded PRNG:** Use an explicit pure-Luau PRNG stored inside `BattleState` (never `math.random` or `Random.new()` mutating external state) so any battle can be reproduced identically from `(teamA, teamB, seed, inputList)` for bug reports, replays, and PvP verification!
- **Zero-Cheat Server Authority:** Server owns the active `BattleState` and RNG seed; client receives only `BattleLogEvent` slices to animate.

---

## 3. Structured Gaps to Fill

### 3.1 Manual vs. Auto / Async Execution Modes *(TBD — Key Architectural Detail!)*
Notice how cleanly a **Step-Based Core (`BattleSim.step`)** powers EVERY mode in the game:
- [ ] **Interactive PvE (Manual OR toggleable Auto mid-battle):**
  1. Server initializes `BattleState` with server seed.
  2. When it's a Player unit's turn: if Auto is ON (or Focus Target set), server runs `BattleSim.step` using AI immediately (or batches turns until player toggles Manual); if Manual is ON, server waits for client `SubmitTurnIntent(moveSlot, primaryTargetId)`, validates legality (cooldown ready? target alive? Taunt respected? not Silenced?), runs `BattleSim.step`, and streams back `turnEvents`!
  3. Enemy turns execute server-side via `BattleSim.step` and append to the streamed `turnEvents`.
  4. On `BATTLE_END`, server atomically grants rewards, updates quests, and destroys the session state!
- [x] **Every battle that pays:** the server hands out a ticket (both teams, seed, options), the client plays it with the same `BattleSim` and sends its inputs back, and the server replays them (`Meta/Replay`) and pays from its own result, once per ticket. `Services/BattleService` does this for story, waves and events.
- [x] **Modes:** anything that isn't a stage registers with `BattleService.addMode(prefix, { begin, settle, leave })` and answers for stage ids that start with `prefix-`. The client side is a `Mode` in `Screens/Battle/Modes` (title, what leaving costs, result, buttons). Both files explain themselves in their first lines. The Arena is the first one.
- [x] **Async PvP Arena & Replays:** the attacker plays by hand or on Auto, the defender (`opener = "B"`) is AI. `secondSideShield` gives the attacker a Shield for moving second. A replay is the two teams in short form (`Content/ArenaTeam`), the seed and three letters per input (`Replay.pack`), about 1 KB. It is run once before it is shown: if units have changed so that it ends differently, it isn't offered.
- [ ] **Client-Side Chain Preview Calculator:** Pure shared helper `BattleSim.previewChain(publicState, casterId, moveSlot, targetId)` runs locally on the client (reading ONLY deterministic non-RNG combo-state links!) to display the `"CHAIN READY (x4)"` badge before the player taps!

### 3.2 `BattleLogEvent` Wire Schema *(TBD)*
Finalize exact compact table structure for every event listed in [CONTRACTS.md](../CONTRACTS.md) §3:
- [ ] `BATTLE_START`, `WAVE_START`, `ROUND_START`, `TURN_START`
- [ ] `COMBO_STATE_CLEARED`, `STATUS_TICK`, `STATUS_EXPIRE`
- [ ] `ACTION_CAST`, `HIT_LANDED` (with per-hit split array), `COMBO_STATE_APPLIED`, `CHASE_TRIGGERED`, `SUPER_ARMOR_BLOCKED`
- [ ] `STATUS_APPLIED`, `STATUS_REFRESHED`, `STATUS_CLEANSED`, `HEAL_APPLIED`, `SHIELD_APPLIED`, `SHIELD_BROKEN`, `COUNTERATTACK_TRIGGERED`, `UNIT_DEFEATED` *(no `STATUS_RESISTED` — there is no resist stat; a failed fixed-chance roll simply emits nothing)*
- [ ] `TURN_END`, `BATTLE_END`

### 3.3 Client Playback State Machine (`BattlePlaybackController`) *(TBD)*
- [ ] Queue processor that consumes `BattleLogEvent`s sequentially and triggers `MoveTemplate` choreography, combo counter updates, floating numbers, and SFX.
- [ ] **Speed Scaling (`1x / 2x / 3x`):** Single `timeScale` multiplier applied cleanly to tweens, sprite frame loops, hitstop, and inter-hit spacing without skipping state updates!
- [ ] **Skip Animation Mode:** Fast-forwards visual choreography to crisp 0.3–0.4s summary bursts while preserving final HP/shield/status UI accuracy.
- [ ] **Disconnect / Rejoin & Pause Rules:** Cleanly handle pausing PvE (client stops playback; server holds idle battle with sensible timeout) vs. timed future Real-Time PvP.

### 3.4 `BattleSim` Automated Test Plan *(TBD)*
Define the mandatory unit & fuzz test matrix (running headless in CI):
- [ ] **Turn order:** Alternation `1A → 1B → 2A → 2B ...`, dead-unit skipping, PvE vs. Async PvP opener rules.
- [ ] **Kit & Cooldowns:** Skill ready T1, Ult starts on CD, Silence allows Attack + Chase but ticks CDs, Stun skips turn + disables Chase + grants 1-turn Stun Immunity.
- [ ] **Chase Chains:** Lowest-slot tie-breaker, 1-chase-per-unit-per-round cap (including starter unit chaining back into itself!), AoE combo state applies ONLY to primary target, mid-chain target death halts chain cleanly, own combo state clears at start of own turn.
- [ ] **Super Armor:** Blocks combo states, still takes full damage + Burn/Poison/Stun/Silence, conditional Super Armor (>50% HP / while Shielded) toggles dynamically mid-turn!
- [ ] **Elements & Statuses:** Glancing cannot crit, Poison stacks up to 3 (4 with passive), Burn refreshes without stacking, Shield keeps larger.
- [ ] **Determinism & Fuzz Test:** 1,000 randomized 4v4 battles never infinite-loop, never produce `NaN`/negative HP, and produce bit-identical logs when replayed with the same seed!

---

## 4. Cross-Plan Interfaces

- **Consumes from `combat-system.md`:** Exact rules, formulas, and turn-resolution state machine.
- **Consumes from `move-and-vfx-design.md` & `fight-screen.md`:** Playback timing curves and UI feedback hooks.
- **Outputs to `persistence-and-commerce-infra.md`:** Battle completion reward payload + quest trigger counters emitted cleanly on server `BATTLE_END`.

---

## 5. Open Questions

- [ ] In PvE when Auto is ON, should the server compute 1 turn at a time (so toggling Manual mid-fight takes effect on the very next turn seamlessly) rather than simulating the entire battle upfront? *(Yes! Per-turn or per-wave stepping makes seamless Auto ↔ Manual toggling trivial and lets players tap Focus Target anytime!)*
- [ ] Should the local Hub Training Dummy run a lightweight local/server `BattleSim` against an immortal 1-enemy dummy so players can test 20-hit chains live in the Hub?

---

## 6. Planning Definition of Done

- [ ] `BattleSim.step` / `BattleSim.run` public API signatures and `BattleState` data structure locked.
- [ ] Complete `BattleLogEvent` wire spec finalized and matched to `fight-screen.md`.
- [ ] Client playback speed/skip/auto-toggle state machine verified race-free.
- [ ] Unit + 1,000-fight fuzz test matrix locked for Phase 1 CI.
