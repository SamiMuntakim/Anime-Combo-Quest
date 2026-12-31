# Sub-Plan: Fight Screen (Battle Playback & Controls UX)

> **Status:** Skeleton v0.1 · **Planning Wave:** Wave 1A  
> **Parent:** [01-gameplay/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [combat-system.md](./combat-system.md), [move-and-vfx-design.md](../02-visuals-and-audio/move-and-vfx-design.md)  
> **Feeds Into:** [ui-kit-and-audio.md](../02-visuals-and-audio/ui-kit-and-audio.md), [quests-and-onboarding.md](./quests-and-onboarding.md), [battle-sim-and-playback.md](../05-technical-architecture/battle-sim-and-playback.md)

---

## 1. Purpose & Scope

**Owns:** Everything the player sees, taps, and feels during combat—4v4 arena screen layout, turn-order bar, unit HP/shield/status overhead widgets, skill/ult buttons, target selection, chase-chain visual choreography & combo counter escalation, speed/auto controls, results screen, and phone ergonomics.  
**Does NOT own:** Pure combat rules ([combat-system.md](./combat-system.md)), sprite creation ([character-design-batching.md](../02-visuals-and-audio/character-design-batching.md)), or post-battle menu flows ([menu-architecture-and-flows.md](../03-menus-and-shop/menu-architecture-and-flows.md)).

---

## 2. Locked Foundations

- **The chain as it grows**: once somebody chases, a small strip over the move cards shows who started, each launch and who jumped in on it; it turns gold for a team combo.
- **What a move would do, before you pick it** (`BattleSim.forecast`): under every target stand the heroes who would chase, then the damage. When all four would be part of it the faces turn gold and say TEAM COMBO; NO LAUNCH stands there when that enemy can't be launched by the move.
- **Only what you can press looks like a button**: the bar has three equal cards, Attack, Skill and Ult (a soft gold edge when it can be used). Passive and Chase work on their own, so they are plain lines on the hero's plate; tap or hover to read them.
- **Turn track always visible** (a track: every face stands where its turn bar is, or as near as it can with the faces of a team side by side, your team over the line and the enemy under it; a gold edge marks who acts next, from the log's `order`; whoever acts stands big at the end; a small bar under the round number shows how much of the round is over), and a thin gold turn bar under every HP bar.
- **Combo states clearly animated on screen** (`High Float`, `Low Float`, `Knockdown`, `Knockback`) with chasers dashing/teleporting to the target's live position.
- **Big escalating Combo Counter** during chains (e.g., `16 HITS!`), escalating VFX/audio intensity at **10 hits** and **20 hits**.
- **The counter shows what the stars count**: hits left over when a target falls count too, so after each chase it moves up to the log's `comboCount`.
- **Status icons + turn counters** displayed cleanly above each unit.
- **Controls:** Auto toggle, Focus Target tap (during Auto), 1x / 2x speed (free!), 3x speed with a pass (PRD D-04).
- **Monetization UX rule (from `POLICY_AND_ETHICS.md`):** **NEVER** show a purchase pop-up on defeat! Results screen on victory is a clean contextual moment for Starter Pack (after first win) or Next Stage / Replay.
- **Phone-first:** Thumb-friendly bottom action bar, readable damage/combo text at small mobile screens, safe-area margins for notches/Roblox topbar.

---

## 3. Structured Gaps to Fill

### 3.1 Screen Layout & Safe-Area Zones *(TBD)*
Define the exact spatial map (landscape 16:9 mobile + desktop):
- [ ] **Top Bar:** Wave/Stage indicator, Round counter, Turn Order Strip, Pause/Settings, Speed (`1x/2x/3x`), Auto toggle.
- [ ] **Center Stage (Battlefield):** 4 Player Units (left) vs. 4 Enemy Units (right), slot numbering (`1–4`), foreground/background depth staging, vertical airspace headroom for `HIGH_FLOAT` juggles, horizontal room for `KNOCKBACK`.
- [ ] **Combo Counter & Chain Banner Zone:** Where the giant `16 HITS!` counter + chaser portrait cut-in banner appear without blocking HP bars.
- [ ] **Bottom Action Dock (Manual Mode):** Active unit portrait, 3 action buttons (`Attack`, `Skill` + CD badge, `Ult` + CD badge), chase-link preview indicator ("This move starts a 4-hit chain!").

### 3.2 Targeting & Input Ergonomics *(TBD)*
- [ ] **Manual Targeting Flow:** Tap move → valid targets highlight with **Element Advantage/Disadvantage arrow** AND a **"CHAIN READY (x3)"** badge if the move's combo state links into available ally chases! Tap enemy (or tap move twice for default target) to execute.
- [ ] **Auto Focus-Target Flow:** Single tap on any enemy places a crosshair reticle; tapping again clears it.
- [x] **Inspecting Units Mid-Battle:** hold a fighter (or right-click it) for a card with its HP, moves, cooldowns, chase and passive (`Battle/UnitCard`). A tap anywhere closes it. Hovering only explains status icons and keywords, since the mouse is over fighters all the time while aiming.
- [x] **Star goals:** while a story stage has fewer than three stars, a chip at the top left shows how the two harder goals stand; a tap on it, or PAUSE, shows all three in words (`Screens/Battle/Goals`).
- [x] **Speed** is saved (`settings.battleSpeed`) and used from the next battle on.
- [ ] **Taunt Feedback:** Visual lock icon + dim non-taunt enemies so players instantly understand why they must hit the Tank.

### 3.3 Chase Chain Playback Pacing & Escalation *(TBD)*
| Combo Milestone | Visual / Audio Escalation | Playback Timing Rule |
|---|---|---|
| Chain Start (Hit 1) | Starter move impact + combo-state icon flash (`↑ HIGH FLOAT`) | `TBD ms` |
| Each Chase Link | Brief chaser portrait flash / callout + dash/teleport + hit-sparks | `TBD ms` (scales cleanly at 2x / 3x) |
| 10+ Hits | Combo counter color shift, thin speed-lines at both screen edges, a high chase note; from 16 more of them, orange (`Battle/Rush`, your chains only, no lines with reduced motion) | No extra time |
| 20+ Hits | Gold speed-lines, gold burst behind the counter, screen shake, the note again | No extra time |
| Super Armor Block | Metallic clang + `"SUPER ARMOR"` text pop (no launch) | `TBD` |

### 3.4 Battle Results & Retry / Next Loop *(TBD)*
- [ ] **Victory Screen:** Star rating (`1–3★`?), MVP / Highest Combo achieved badge (gold NEW RECORD! when it beats the player's best ever), Rewards strip (XP, Gold, Gems, Gear drops), **Next Stage** / **Replay** / **Hub** buttons (≤ 1 tap to keep session rolling!).
- [ ] **Defeat Screen:** Zero guilt / zero purchase pop-up. Show *why* you lost + 1 actionable tip ("Level up units", "Try linking High Float → Knockdown", "Watch out for Water vs. Fire") + quick jump to Team/Upgrade screen.
- [ ] **Infinite Waves Continue / Revive UX:** If Revive SKU (49 R, max 3/run, DOORS/APL style) is enabled in Endless/Boss Rush, specify calm non-panicked prompt (≥ 15s, no loss-screen ambush).
- **Built, why you lost:** one line above the tip names the enemy that did the most damage, and its element if that was strong against a hero it knocked out (`Screens/Battle/Beaten.luau`).

---

## 4. Cross-Plan Interfaces

- **Consumes from `combat-system.md`:** `BattleLogEvent` stream, target validity rules, chase-chain preview calculator.
- **Consumes from `move-and-vfx-design.md`:** Exact animation durations, hitstop ms, projectile/dash anchors, and combo-state vertical/horizontal offsets.
- **Consumes from `ui-kit-and-audio.md`:** Pixel HUD frames, element/status/combo icons, font hierarchy, damage-number styles, SFX cues.
- **Outputs to `battle-sim-and-playback.md`:** Client playback state machine (how `1x/2x/3x` fast-forward the deterministic `BattleLog` without desyncing).

---

## 5. Open Questions

- [ ] How does manual input interact with server-authoritative `BattleSim.run()`? (Turn-by-turn client choice → server validates & returns turn's `BattleLog` slice, while full Auto/Async PvP can simulate either per-turn or upfront — coordinate with `battle-sim-and-playback.md`!)
- [ ] Should "Chain Preview" show exact chase count when hovering/selecting a target in Manual Mode? (Huge teaching tool that makes Manual feel rewarding without reading!)
- [x] Render approach: flat 2D side-view in `ScreenGui` (no 3D arena, no BillboardGuis). Locked 2026-12-21 — see [CONTRACTS.md](../CONTRACTS.md) §6.

---

## 6. Planning Definition of Done

- [ ] Annotated wireframe layout completed for 16:9 mobile and desktop safe areas.
- [ ] Manual targeting, Auto focus, Inspect, and Speed state flows fully documented.
- [ ] Timing budget defined for 1x, 2x and (3x) so average stage duration hits target pacing.
- [ ] Results screens (Win / Loss / Endless) checked against `POLICY_AND_ETHICS.md` lines 6 & 10.
