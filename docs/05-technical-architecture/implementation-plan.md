# Software Implementation Plan — How We Actually Build It

> **Status:** Draft v0.1 · **Last updated:** 2026-12-21
> **Parent:** [05-technical-architecture/OVERVIEW.md](./OVERVIEW.md)
> **Reads from:** [GAME_DESIGN.md](../../GAME_DESIGN.md) v0.8 (rules source of truth), [PRD.md](../PRD.md), [CONTRACTS.md](../CONTRACTS.md), [battle-sim-and-playback.md](./battle-sim-and-playback.md), [data-models-and-content-pipeline.md](./data-models-and-content-pipeline.md), [persistence-and-commerce-infra.md](./persistence-and-commerce-infra.md), [review](../reviews/gpt-6.3-astra-skeleton-review.md)

This document turns the planning tree into a concrete engineering plan: what the codebase looks like, how a 2D pixel game is rendered inside Roblox, how the server and client split the work, and in what order to build it so that something playable exists after the first two weeks rather than after the docs are "Locked".

---

## 1. The Shape of the Game in Software

The whole game is **2D and lives in `ScreenGui`s**, the way Anime Pixel Legends-style Roblox games do it. Roblox is used as a networked runtime, a UI renderer, a save system and a store — not as a 3D engine.

```text
┌──────────────────────────── CLIENT (LocalScripts) ────────────────────────────┐
│  App shell (screen router)                                                     │
│   ├─ Hub screen (2D plaza, other players as pixel sprites)                     │
│   ├─ Menus: Team Builder · Units · Summon · Shop · Quests · Stage Select       │
│   └─ Battle screen: Stage renderer + HUD + Playback sequencer                  │
│  Shared BattleSim (read-only use: chain preview, "CHAIN READY x3" badges)     │
└───────────────▲───────────────────────────────────────────┬───────────────────┘
                │ event slices, profile deltas              │ intents (validated)
┌───────────────┴───────────────── SERVER (Scripts) ────────▼───────────────────┐
│  BattleService ── owns BattleState, runs BattleSim.step, settles rewards      │
│  DataService (ProfileStore) · LedgerService (all currency in/out)             │
│  SummonService · ProgressionService · QuestService · StageService             │
│  CommerceService (ProcessReceipt) · PolicyGate (PolicyService) · Analytics    │
└───────────────────────────────────────────────────────────────────────────────┘
                ▲
                │ require
┌───────────────┴───────────── SHARED (ReplicatedStorage) ──────────────────────┐
│  BattleSim/  pure Luau, zero Roblox APIs — also runs under Lune in CI          │
│  Data/       Units, Moves, Passives, Statuses, Stages, Banners, Manifests ...  │
│  Types/      strict Luau types + enums matching CONTRACTS.md                   │
└───────────────────────────────────────────────────────────────────────────────┘
```

Three rules hold everything together:

1. **`BattleSim` is pure.** No `Instance`, no `game`, no `task`, no `math.random`, no `os.time`. Same inputs → same event log, on the server, on the client, and in CI.
2. **The server decides, the client animates.** The client never computes an outcome that matters; it only plays back events and sends intents.
3. **Content is data.** A new unit is a new entry in `Data/`, plus a sprite sheet. Combat code only changes when a genuinely new *mechanic* is added.

---

## 2. Toolchain & Repo

| Tool | Purpose |
|---|---|
| **Rokit** | Pins versions of every CLI tool below (`rokit.toml`). |
| **Rojo** | Syncs `src/` into Studio; code lives in Git. |
| **Wally** | Packages (kept minimal — see §2.2). |
| **luau-lsp** | Strict type checking in the editor and in CI (`--!strict` everywhere). |
| **StyLua + Selene** | Formatting + linting, enforced in CI. |
| **Lune** | Runs `BattleSim` and data validators headless in CI (no Studio). |
| **GitHub Actions** | On every PR: format check, lint, type check, BattleSim tests, content validators. |
| **Aseprite** (CLI) | Sprite source files → packed sheet PNG + JSON frame data. |
| **Asset uploader** (Open Cloud Assets API, e.g. via Asphalt or a small Lune script) | Uploads PNGs and writes the resulting asset IDs into `Data/VisualManifests`. |

### 2.1 Layout

```text
rokit.toml  wally.toml  default.project.json  selene.toml  stylua.toml
src/
  shared/                         -> ReplicatedStorage.Shared
    BattleSim/
      init.luau                   public API: new, step, run, previewChain
      State.luau                  BattleState construction + public projection
      Rng.luau                    seeded PRNG (state stored inside BattleState)
      TurnOrder.luau              slot alternation, opener, dead-unit skipping
      Actions.luau                validate + execute an action (effect interpreter)
      Effects.luau                damage / heal / shield / status / combo-state ops
      Damage.luau                 formula, crit, element, glancing
      Statuses.luau               tick, expire, stack/refresh, immunity
      Chains.luau                 chase resolution loop
      Passives.luau               hook dispatch (onBattleStart, onTurnStart, modifyDamage...)
      Custom.luau                 registry for one-off unit mechanics (escape hatch)
      AI.luau                     action + target choice (auto mode, PvP defense)
      Log.luau                    BattleLogEvent constructors
    Data/
      Enums.luau  Config.luau     (all tuning constants in one place)
      Units.luau  Moves.luau  Passives.luau  Statuses.luau
      Stages.luau Banners.luau Gear.luau Quests.luau Products.luau Rewards.luau
      VisualManifests.luau  MoveTemplates.luau  Skins.luau
    Types/                        strict types for every Def + BattleLogEvent
    Net/Remotes.luau              one declared list of every remote + arg schema
  server/                         -> ServerScriptService.Server
    init.server.luau              boots services in order
    Services/  DataService BattleService StageService SummonService ProgressionService
               QuestService LedgerService CommerceService PolicyGate AnalyticsService
               HubPresenceService
    Lib/       RateLimiter  Validate  Snapshot (profile -> BattleSnapshot)
  client/                         -> StarterPlayerScripts.Client
    init.client.luau
    App/       Router  Store (client-side mirror of profile)  Theme
    Battle/    Stage  SpriteActor  Sequencer  Clock  Templates/  Hud/  Input
    Screens/   Hub  TeamBuilder  Units  Summon  Shop  Quests  StageSelect  Results
    UI/        pixel UI kit components (Button, Panel, CurrencyPill, UnitCard, ChaseArrow…)
tests/
  battlesim/*.spec.luau           run by Lune
  content/validate.luau           data validators (also run by Lune)
  run.luau                        tiny test runner
tools/
  pack_sprites.luau               Aseprite JSON -> manifest frame table
  upload_assets.luau              Open Cloud upload -> asset IDs
```

**Requires:** use Roblox's string-path requires (`require("./Damage")`) inside `shared/` so the exact same files load under both Roblox and Lune. Verify this works in Studio on day 1 — if it doesn't for your setup, add a tiny shim and never let `BattleSim` require anything outside its own folder and `Data/`.

### 2.2 Dependencies (keep it small)

- **ProfileStore** (loleris) — session-locked saves.
- **A UI library — decision needed (§9, Q2).** Recommendation: **React-Lua** (`jsdotlua/react` + `react-roblox`) or **Fusion** for *menus only*; the battle stage stays plain imperative code for frame-time control.
- Optional: a Signal and a Trove/Janitor for connection cleanup.

Nothing else until a real need appears.

---

## 3. BattleSim (the core — build this first)

### 3.1 API

```lua
BattleSim.new(snapshotA: TeamSnapshot, snapshotB: TeamSnapshot, seed: number, opts: BattleOptions): BattleState
BattleSim.step(state: BattleState, input: TurnInput?): (BattleState, { BattleLogEvent }, Awaiting?)
BattleSim.run(snapshotA, snapshotB, seed, opts): (BattleState, { BattleLogEvent })   -- auto vs auto, arena, fuzzing
BattleSim.previewChain(publicState, casterId, moveSlot, targetId): ChainPreview       -- no RNG, client-safe
BattleSim.legalActions(state, unitId): { LegalAction }                                -- shared by UI + server validation
```

- `step` advances exactly **one turn** (turn-start ticks → action → whole chain → counter → turn-end). If the acting unit belongs to a manual player and `input` is nil, it returns `Awaiting` instead of acting.
- `TeamSnapshot` is fully resolved numbers (stats after level/gear/awakening), not profile references. The server builds it; `BattleSim` never looks at a profile.
- `BattleState` is a plain table, serializable, mutated in place internally but treated as owned by the sim.

### 3.2 Turn pipeline (one deterministic order — write it down once)

```text
TURN_START(unit)
  1. clear unit's combo state            -> COMBO_STATE_CLEARED
  2. Burn / Poison / Regen ticks          -> STATUS_TICK, maybe UNIT_DEFEATED
  3. if dead -> TURN_END
  4. tick durations, expire               -> STATUS_EXPIRE
  5. if Stunned -> consume stun, grant stun-immunity, TURN_END
  6. decrement cooldowns
  7. choose action (input or AI)          -> validate via legalActions
ACTION
  8. ACTION_CAST, resolve effects over targets (HIT_LANDED per hit, STATUS_APPLIED, HEAL..., SHIELD...)
  9. if a combo state landed on the primary target -> Chains.resolve(...)
 10. Counterattack (max once per enemy turn, never applies combo states)
TURN_END
 11. win check -> BATTLE_END
```

`Chains.resolve` is the heart of the game and is ~40 lines: find the lowest-slot living, non-stunned ally on the acting side whose chase triggers on the current state and who hasn't chased this round → run its chase move → new state (or none) → loop. Stop on no candidate, no state, or primary target death.

### 3.3 Moves as effect lists (how 13+ units stay data)

```lua
Moves.gale_ronin_attack = {
  slot = "ATTACK", cooldown = 0, targetRule = "SINGLE_ENEMY",
  hits = 2, template = "MELEE_DASH_STRIKE", vfx = "slash_arc",
  effects = {
    { op = "DAMAGE", scale = "ATK", mult = 0.9 },
    { op = "COMBO", state = "HIGH_FLOAT" },               -- always primary target only
  },
}
Moves.flame_fist_chase = {
  slot = "CHASE", triggers = { "HIGH_FLOAT" }, hits = 6, template = "AIR_INTERCEPT_JUGGLE",
  effects = { { op = "DAMAGE", scale = "ATK", mult = 0.35 }, { op = "COMBO", state = "KNOCKDOWN" } },
}
```

Effect ops (MVP): `DAMAGE`, `HEAL`, `SHIELD`, `STATUS` (with `chance`, `duration`, `scope = PRIMARY|ALL_TARGETS|SELF|ALLIES`), `COMBO`, `CLEANSE`, `TAUNT`, `GUARD`. Also `DISPEL`, `SKILL_CHARGE` and `ULT_CHARGE`. `sureVs = <status>` makes damage always crit, or a status always land, on a target with that status; `missingHpBonus` scales damage with the caster's missing HP. Passives are plain modifiers plus effect lists that run on an event (`onBattleStart`, `onDodge`, `onKill`, `onEachKill`, `onChase`, `onComboBlocked`, `lastStand`); see `PassiveDef` in `BattleSim/Types.luau`. Anything that can't be expressed (e.g. *Copy Eye Sensei copies the last enemy combo state*) goes into `Custom.luau` under a named key referenced from data — a deliberate, visible escape hatch instead of `if unit.id == ...` scattered through the engine.

### 3.4 Determinism details

- **PRNG:** small integer PRNG (xorshift32 / PCG via `bit32`), state stored in `BattleState`. Draw order is part of the rules — never draw a random number "only for the UI".
- **Integers:** floor damage/heal/shield per action, then split across hits with the remainder on the last hit, so the combo counter and HP bars always add up.
- **Iteration order:** never iterate a dictionary (`pairs`) where order affects outcomes; units live in arrays indexed by slot.
- **Versioning:** `BattleSnapshot` carries `rulesVersion` + `contentVersion` so replays and arena defenses can be re-simulated or invalidated cleanly.

### 3.5 Tests (Lune, every PR)

- Unit specs for each rule in [battle-sim-and-playback.md §3.4](./battle-sim-and-playback.md) — turn alternation, opener per mode, Skill ready T1 / Ult starts on CD, Silence, Stun + immunity, chain tie-break, once-per-round chase including the starter, AoE → primary-only combo, mid-chain death, Counterattack limits.
- **Golden test:** the GDD §5.10 example chain must produce exactly the 16-hit sequence.
- **Fuzz:** 1,000 random 4v4 battles from fixed seeds → no infinite loops (round cap), no NaN / negative HP, bit-identical log on re-run.
- **Balance harness:** `lune run tools/sim_matrix` runs every team permutation of the current roster N times and prints win rates, average rounds and opening-turn damage % (the PRD's "opening chain ≤ 30–40% of team HP" check). This replaces hand spreadsheets.

---

## 4. Server ↔ Client Battle Protocol

**Pull model, one turn at a time.** The client asks for the next turn when its playback queue is about to empty. This makes the Auto ↔ Manual toggle and Focus Target take effect on the very next turn with no special cases.

```text
Client                                   Server (BattleService)
 StartBattle(stageId, presetId)   ──►    validate unlock + team, build snapshots,
                                          seed = server RNG, BattleSim.new
                               ◄──        { battleId, publicState, events: BATTLE_START }
 Advance(battleId, {auto, focus?,  ──►    loop BattleSim.step until: a manual player turn
          intent?})                       needs input, OR one turn has resolved, OR end
                               ◄──        { events[], awaiting? {unitId, legalActions}, ended? }
 ...play events, repeat...
                                          on BATTLE_END: settle rewards via Ledger +
                               ◄──        ProfileStore, update quests -> { results, profileDelta }
```

Server rules:

- Validate every `intent` against `BattleSim.legalActions` (cooldown, alive target, Taunt, Silence). Reject → resend `awaiting`.
- **Anti-speedhack:** each event has a minimum playback duration at max legal speed (Skip mode). The server sums these and refuses to settle a battle earlier than that minus a tolerance. Skipping animations is free and legal; finishing faster than skip mode is not.
- One active battle per player; battles are in-memory and discarded on leave (PvE has no stake, so no resume in MVP).
- Rate-limit `Advance` and all other remotes; type-check every argument (`Lib/Validate`).

Async Arena (Update 1) uses `BattleSim.run` upfront with both teams on AI and stores only `(snapshots, seed, rulesVersion)` for replays.

---

## 5. 2D Rendering & Playback (Client)

### 5.1 Screen setup

- `Players.CharacterAutoLoads = false` — no 3D avatar. Camera is fixed/unused; a full-screen `ScreenGui` (`IgnoreGuiInset = true`, `ScreenInsets = DeviceSafeInsets` for HUD) is the whole game.
- **Virtual canvas:** an 852×480 `Frame` scaled with `UIScale` to fit any screen; the backdrop extends past it to the screen edges, so there are no black bars. All art, text and panels use one pixel size (2 canvas px), and on computers the scale snaps so that pixel covers a whole number of screen pixels. All positions in data/templates use these reference pixels (matching the review's trajectory table). Landscape only.
- Sprites: 448×448 source cells with 200 px tall units, drawn at about 0.6× (`displaySize` 268.8 reference px) with `ResamplerMode = Pixelated`. Final screen scale is rarely an exact integer on phones; on modern high-DPI screens this is acceptable — check on a real low-end Android early.
- Layering via `ZIndex` bands: background → back lane → units (sorted by Y) → VFX → floating numbers → HUD → cut-ins → modals.

### 5.2 Building blocks

| Module | Job |
|---|---|
| `SpriteActor` | One `ImageLabel` per unit. Plays a pose (`IDLE`, `DASH`, `ATTACK_LIGHT`, …) by stepping `ImageRectOffset` through frame indices from its `VisualManifest`. Flips with negative `ImageRectSize.X` for the enemy side. |
| `Clock` | Single `RenderStepped` driver with `timeScale` (1×/2×), hitstop freezes, and pause. **Everything** animated reads this clock — never raw `TweenService` — so speed changes and hitstop are global and consistent. |
| `Tween` (own, tiny) | Position/scale/transparency interpolation on the `Clock` with easing curves. |
| `Templates/*` | One function per move template (`MELEE_DASH_STRIKE`, `AIR_INTERCEPT_JUGGLE`, `BEHIND_TELEPORT_KICK`, `GROUND_SLAM_SHOCKWAVE`, `PROJECTILE_VOLLEY`, `BEAM_WAVE_FINISHER`, `AOE_DOMAIN_BURST`, `SUPPORT_AURA_PULSE`). Each takes `(actor, targets, move, hitEvents)` and returns a cue list: dash here, play pose, spawn VFX, emit hit N at t=…, return home. |
| `ComboStateMotion` | Moves a target to its state position (High Float `(0,−100)`, Low Float `(0,−42)`, Knockdown floor, Knockback `(±75,0)`) and holds it there until the chain ends. Chasers dash to the target's *current* position. |
| `Sequencer` | Consumes the `BattleLogEvent` queue in order and awaits each template's cues. Runs in a coroutine on the `Clock`. In Skip mode it swaps templates for 0.4 s summary resolves. |
| `Hud/*` | Turn-order strip, HP/shield bars, status icons with counters, combo counter (escalation at 10 / 20), chain cut-in banner, action dock (Attack/Skill/Ult + cooldown badges), Auto / speed / skip toggles. |
| `Input` | Manual targeting: tap move → `legalActions` highlights targets with element arrows + `previewChain` badge → tap target → `Advance` with intent. Auto mode: tap enemy = focus target. |
| `VfxPool` / `NumberPool` | Pre-made pooled `ImageLabel`s / `TextLabel`s, capped at 6 VFX and 12 numbers on low-end devices. |

### 5.3 Hub (2D)

A side-view 2D plaza screen. Each player is drawn as their chosen pixel unit (follower) at an x-position; `HubPresenceService` relays positions at ~5 Hz and clients interpolate. Stations (Battle Gate, Summon Altar, Shop, Leaderboard) are tappable sprites **and** HUD buttons (3-tap rule). Server-wide announcements (Mythic pulls, combo records) render as banners here. This keeps the whole game one rendering technology. Decided: fully 2D (PRD D-06, [CONTRACTS.md](../CONTRACTS.md) §6).

---

## 6. Persistence, Economy & Commerce (Server)

- **DataService:** ProfileStore, one profile per player, `schemaVersion` + ordered migration functions from day 1. Profile schema follows [persistence-and-commerce-infra.md §3.1](./persistence-and-commerce-infra.md). Gear instances get server-generated IDs from day 1.
- **Client store:** server sends a full profile projection on join, then small deltas after every mutation; client screens read only from this store.
- **LedgerService:** the *only* code path that adds/removes currencies and items. Every call takes a `reason` and logs it (feeds `AnalyticsService` economy events). Refuses negatives.
- **SummonService:** server rolls, saves pity + result, *then* replies with the reveal. Odds table generated from `Banners.luau` (validator enforces 100.00%). Every banner is a paid random item (PRD D-02), so `PolicyGate` loads on join (pcall, restricted-by-default) and is checked on every paid summon, purchase, gift and trade.
- **CommerceService:** single `ProcessReceipt` handler → look up `ProductDef` → idempotency check on `receiptId` in profile → grant through Ledger → wait for save → `PurchaseGranted`. Game passes are checked live through `MarketplaceService` (the ownership/free-trial API named in the persistence doc) and never stored in the profile. Built and tested in Phase 1 even though nothing is sold until the public test.
- **AnalyticsService:** Roblox `AnalyticsService` funnel (FTUE steps), economy (Ledger sources/sinks) and custom events, plus a few internal counters (battle length, chain length, auto vs manual).

---

## 7. Content & Art Pipeline

```text
assets/sprites/Heroes/<Name>-200px/Normal/  (200px artwork and per-unit manifest.json)
   └─ tools/sprites/import_character.py
        └─ src/client/Battle/SpriteData/<unit_id>/  (clips, timings, pixels)
             └─ before launch: upload sheets → rbxassetid → Data/VisualManifests.luau
```

- Every unit uses the 50-frame contract in [CONTRACTS.md](../CONTRACTS.md) §6.2, so they all play through the same code.
- `UnitDef.visualManifestId` is the only link to art; a skin is just a manifest override. A server-controlled "disabled manifests" list swaps any unit to its fallback without a code release (IP takedown response).
- **Placeholder-first:** until real art exists, generate manifests pointing at simple colored silhouette sheets so all code and timing work is unblocked by art.
- **Content validators** (`tests/content/validate.luau`, in CI): IDs resolve, every unit has exactly 5 kit parts, passives never apply combo states, no Super Armor + Taunt, chase triggers are valid states, banner odds sum to 100%, products have icon + description, IP blocklist on names.

---

## 8. Build Order (Milestones)

Each milestone ends with something you can play or measure. Estimates assume one developer with meaningful weekly time; treat them as planning numbers, not promises.

### M0 — Foundations (2–3 days)
Rokit/Rojo/Wally/StyLua/Selene/luau-lsp configured, `default.project.json`, Lune test runner, GitHub Actions green on an empty test. Prove a `shared/` module loads in both Studio and Lune.

### M1 — Headless combat (1–2 weeks)
`BattleSim` with turn order, 5-part kit, cooldowns, effect interpreter, damage/elements/crit, all MVP statuses, combo states + chains, AI, log events. The 5 example units from GDD §5.10 as data. Golden 16-hit test, rule specs, fuzz test, balance harness printing a win-rate matrix.
**Exit:** `lune run tests` passes; the example chain resolves exactly as in the GDD.

**Status (2026-12-21): done.** 50 tests pass (incl. the golden 16-hit chain, 1,000-battle fuzz, replay determinism); the same battle gives identical results in Lune and in Studio. Rule calls made while building it (all tunable in `BattleSim/Config.luau` or easy to change):

| Question the docs left open | What the engine does now |
|---|---|
| Does Stun pause cooldowns? | No — cooldowns and durations tick on the skipped turn. |
| Ult start | First usable on the unit's 2nd turn, i.e. round 2 (`ULT_INITIAL_COOLDOWN = 2`). |
| Burn value | Snapshot of caster ATK × 0.3 when applied (not live). |
| Poison | 5% of target max HP per stack (review suggested 3%; raised so it matters vs. ~1,000 HP units). |
| Element numbers | Advantage ×1.2 damage + 15% crit; glancing ×0.85, no crit. |
| Guard | Guardian takes 50% of damage aimed at its ally. |
| Cleanse order | Stun → Silence → Poison → Burn → Defense Down → Attack Down. |
| Counterattack target | The first enemy that hit the unit that turn. |
| Stalemates | Draw after 30 rounds. |
| AI rule "target with a combo state the team can chase" | Interpreted as "the target where this move's chain would be longest" (only *applying* a state starts a chain). |

**Balance harness first read** (`lune run tools/sim_matrix`, level 1, 5 example units): battles average **9.5 rounds** (target 4–6), opening turn deals 5% avg / 21% max of enemy team HP, average best combo 19 hits, formation order swings win rate from ~7% to ~84%. Experiment: HP grades at 60% → 6.2 rounds, opening turn 8% avg / 33% max. HP values not changed yet — a tuning decision.

### M2 — Combat proof on screen (1–2 weeks)
Battle screen with placeholder sprites: canvas, `SpriteActor`, `Clock`, 4 templates (melee, air juggle, teleport kick, ground slam), combo-state motion, combo counter, HP bars, turn strip, 1×/2×/skip. Run the battle **locally on the client** from `BattleSim.run` (no networking yet) to iterate on feel fast.
**Exit:** review's *Experiment A* — fresh testers understand the chain; it feels good on a real phone at 2×.

**Status (2026-12-21): built, not yet tested on people or phones.** `src/client/Battle/`: `Clock` (time scale, hitstop, cancellable motions), `Stage` (960×540 canvas with full-screen backdrop, shake), `Actor` (placeholder Frame-built units — swapped for sprite sheets later without touching the rest), `Fx`, `Hud` (turn strip, combo counter with 10/20 escalation, chase banner, 1X/2X, SKIP, REPLAY, result panel), `Templates` (all 8 move templates; melee, air juggle, teleport kick and ground slam are the four from the plan) and `Player` (groups the event log into beats and plays them). Verified in Studio: the opening 18-hit chain reads as launch → chase → juggle → slam; 2X, Skip, KO and Victory screens and Replay work. Still open for the exit gate: Experiment A with fresh testers and a real-phone frame-rate check.

**M2 refinement (2026-12-21), waiting on art approval:**
- **Roster:** Yellow Flash, Cherry Blossom Medic, Lightning Avenger and Orange Fox Ninja chase in a closed loop (HF → KD → KB → LF → HF). The five GDD example units are now test fixtures (`isFixture`).
- **Demo lineup:** all seven units with art (`Demo.luau`); Shrine Tyrant is on both teams to fill the eighth place. Cherry Blossom Medic joins once she has sprites.
- **Balance:** K 200, HP grades 640/590/540/490/440, chase multiplier 0.45, and `secondSideShield` (12% max HP) for the side that goes second in even fights. Opener win rate 98% → 56%; ~7 rounds. `tools/skill_gap.luau` measures whether manual play beats Auto.
- **Auto:** pure heals wait until an ally is below 80% HP.
- **Manual mode:** `Controls.luau`; the demo now steps one turn at a time. Auto toggle and focus target included.
- **Battle UI:** `HealthBar` (shield segment, damage trail), `StatusChips` (icon and turns left), `StatusTips` (hover or tap an icon to read it), `StatusFx` (flames, stars, bubbles on the body), `Icons` + generated `IconData`, `MoveText` (descriptions from move data). The bottom bar shows the whole kit, passive included. Icons are regenerated with `python tools/ui/draw_icons.py`; a new unit needs its crops added there.
- **Impact:** `Sfx` + `SoundIds` (cues; pitch climbs through a combo), `Stage` camera (`look`, `toScreen`; follows chases, rests for moves that fill the screen), `Clock.slowMotion` on the final hit. Sounds are made by `python tools/sound/make_sounds.py` into `assets/sounds`; until their uploaded ids are in `SoundIds.luau`, sounds that ship with Roblox stand in.
- **Chain forecast:** `BattleSim.forecast` plays the action on forked copies with their own dice, so it shows the likely chasers and damage without revealing the real roll. `BattleStats` adds up the log for the summary screen, with damage split by source (each move, counters, Burn, Poison).
- **Animation:** 11 signature templates, colours from `Theme.style`, one heavy impact per move, spotlight on the fighters.
- **Sprites:** first drawn by scripts, since replaced by imported packs (§7); previewed through EditableImage (no upload needed in Studio). Lightning Avenger is done as the art test; the other three still use blocks.

### M3 — Server authority + manual play (1 week)
`BattleService` + remotes + pull protocol, manual targeting UI with `legalActions` and chain preview, Auto/Focus toggle, anti-speedhack settle check, rate limits.
**Exit:** same battle, now server-run; manual and auto both work; client cannot alter outcomes. Run *Experiment B* (formation order matters) with a 5th competing unit.

**Status (2026-12-22): built, not yet run in Studio.** Battles run on the client; the server replays the uploaded inputs and pays from its own result, instead of stepping turn by turn. See [meta-architecture.md](./meta-architecture.md).

### M4 — Vertical slice (2–3 weeks)
ProfileStore + migrations, Ledger, client store; Team Builder with chase-link arrows; Stage Select + 3 stages (`StageDef`, waves, rewards); Results screen; leveling (one upgrade path); first real art unit + one skin through the full pipeline; 2D hub stub with Battle button.
**Exit:** join → fight → earn → upgrade → fight harder, saved across sessions; measured cost of one real unit.

**Status (2026-12-22): built, not yet run in Studio.** Open: the cost of one real unit, and the hub is a menu scene without other players walking around.

### M5 — Public MVP (4–8 weeks)
Twelve units, ten story stages, Infinite Waves, summons + pity + odds UI, awakening, duplicate grades (+0 to +5), 2 deterministic gear slots, daily quests, FTUE flow, 2D social hub with presence, CommerceService + 3 products, AnalyticsService funnels, Policy gate, phone QA pass, remaining move templates + VFX library.
**Exit:** PRD Phase 2 gates (stable saves, tested purchases, playable first 15 minutes on phones).

**Status (2026-12-22):** code done except the social hub with presence. Open: four playable units of ten, their art, and everything in the [Studio checklist](../06-production-and-launch/studio-checklist.md).

### Later (in order)
Pets → Super Armor units → Async Arena (`BattleSim.run`, MemoryStore matchmaking, replays) → seasons/passes → raids → auction house (separate escrow/state-machine design; build last).

---

## 9. Decisions Needed Before / During M0–M2

| # | Decision | Recommendation | Why it matters to code |
|---|---|---|---|
| Q1 | ~~Hub: 2D vs. 3D~~ | **Decided 2026-12-21: fully 2D**, Anime Pixel Legends-style (PRD D-06). | Experience Avatar setting stays on the R15 default; re-verify DevEx terms before launch. |
| Q2 | Menu UI approach | React-Lua or Fusion for menus; imperative battle stage. Pick whichever you'll actually be comfortable debugging. | Menus are ~60% of client code; declarative state saves a lot of bug-hunting. |
| Q3 | ~~Status list & stats~~ | **Fixed 2026-12-21:** CONTRACTS.md now matches GDD v0.8 (11 statuses, 5 stats, no status chance/resist). | Shapes `Statuses.luau`, `Damage.luau` and gear stats. |
| Q4 | ~~Parody vs. original~~ | **Decided 2026-12-21: anime parodies** that look and fight like the originals, with fake names only ([CONTRACTS.md](../CONTRACTS.md) §7). | Fallback manifests + the disabled-manifest list are mandatory, not optional. |
| Q5 | ~~Summon model~~ | **Decided 2026-12-22: the APL model** (PRD D-02), with Paid Gems and a paid 10x summon. | `PolicyGate` must cover summons, shop, gifts and trades. |
| Q6 | Starting numbers (`K`, multipliers, status values) | Put review §8.2 values in `Config.luau`, then tune with the balance harness. | No code dependency — that's the point of `Config.luau`. |

---

## 10. Risks Specific to the Implementation

| Risk | Mitigation |
|---|---|
| Lots of `ImageLabel`s animating every frame hurts low-end phones. | Pools, VFX caps, one `RenderStepped` loop, profile on a real cheap Android in M2. |
| Non-integer UI scale blurs/uneven pixels. | Pixelated resampling, 2× sprite display size, test real devices early; adjust reference canvas if needed. |
| Client/server desync in playback. | Client never simulates outcomes during live battles — it only plays server events. `previewChain` is advisory only. |
| Engine grows `if unit == X` special cases. | Effect DSL + hooks + explicit `Custom.luau` registry; validators flag unknown keys. |
| Image moderation delays block art iteration. | Placeholder sheets + fallback manifests; upload in batches. |
| Data loss / dupes. | ProfileStore session locks, Ledger as single writer, idempotent receipts, migration tests. Auction house deferred. |
