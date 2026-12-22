# Sub-Plan: Game Modes & Social Loop

> **Status:** Skeleton v0.1 · **Planning Wave:** Wave 2A  
> **Parent:** [01-gameplay/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [combat-system.md](./combat-system.md), [progression-gear-pets.md](./progression-gear-pets.md)  
> **Feeds Into:** [environments-and-hub.md](../02-visuals-and-audio/environments-and-hub.md), [social-commerce-and-live-offers.md](../03-menus-and-shop/social-commerce-and-live-offers.md), [retention-and-events.md](../04-economy-and-liveops/retention-and-events.md)

---

## 1. Purpose & Scope

**Owns:** The gameplay rules, pacing, rewards structure, and social loops of every playable mode: **Story Chapters**, **Infinite Waves**, **Social Hub**, **Async PvP Arena** (Update 1 / Phase 3), and post-MVP hooks for **Co-op Raids / Guild Bosses** and **Real-Time Draft PvP** (Update 2+).  
**Does NOT own:** Hub 2D visual layout ([environments-and-hub.md](../02-visuals-and-audio/environments-and-hub.md)) or Matchmaking infrastructure internals ([persistence-and-commerce-infra.md](../05-technical-architecture/persistence-and-commerce-infra.md)).

---

## 2. Locked Foundations

- **Solo-start guarantee (`PLAYBOOK.md`):** Story and Infinite Waves require **1 player** and start instantaneously.
- **Social Visibility is mandatory (`PRD.md` P5):** Games without visible collections earn weakly. The **Social Hub** is where players show off summoned units/skins/pets, VIP tags, high-combo titles, summon Mythics publicly, gift friends, and trigger whole-server boosts.
- **Async PvP Arena (`GAME_DESIGN.md` §6.7):** Defender opens (tempo advantage vs. attacker's counter-pick info advantage); defense run by AI; daily attack tickets; Elo matchmaking; monthly seasons with rank rewards & soft reset.
- **Fair Competition Line (`POLICY_AND_ETHICS.md` line 5):** Paid combat boosts (like 2x drops/XP) NEVER grant extra stats or damage inside PvP.
- **Phased Delivery:**
  - *Phase 1–2 (MVP):* Story (10–20 stages across 1–2 chapters) + Infinite Waves + Basic Social Hub.
  - *Phase 3 (Update 1):* Async PvP Arena + Seasons + Expanded Hub Showcases + Pets.
  - *Phase 5 (Update 2+):* Co-op Raids / World Bosses + Auction House + Real-Time Draft PvP.

---

## 3. Structured Gaps to Fill

### 3.1 Story Mode (Chapters & Stages) *(TBD — MVP)*
**In the game now:** chapter 1, "Redwake Harbor", 10 stages against the Redwake Pirates (mid-boss Cinder at 5, Captain Rosa at 10). Stages are in `src/shared/Data/Stages.luau`, enemies in `Mobs.luau` and `MobMoves.luau`. All stages are open, with no rewards or saved progress yet. Check difficulty with `lune run tools/stage_check`.

- [ ] Chapter structure (e.g., 10 stages per chapter; Stage 5 = Mid-Boss; Stage 10 = Chapter Boss with signature chase team).
- [ ] Launch chapter count (e.g., Ch. 1–2 = 20 stages; Hard Mode toggle for replayability without new art!).
- [ ] Star Rating rules (`1★` Clear, `2★` No unit defeated, `3★` Clear within N rounds OR land X-hit combo) + Chapter Star milestone chests.
- [ ] Enemy composition rules (teaching specific mechanics per chapter: e.g., Ch. 1 = Elements & Chains; Ch. 2 = Taunt, Poison & Shields; Ch. 3 = Super Armor & Silence counters).

### 3.2 Infinite Waves (Farming Mode) *(TBD — MVP)*
- [ ] Wave structure: continuous waves with **Boss Wave every 5 or 10 waves**; scaling enemy stats and chase synergies.
- [ ] Checkpoint / Skip-to-Best-Milestone rule (so veteran players don't slog through Wave 1–30 every run).
- [ ] Drop table structure (Gold, XP, Gear drops, Wave milestone Gems — first-clear vs. repeat-farm balance).
- [ ] Auto-Repeat / AFK-friendly loop rules (remember Creator Rewards caps playtime value at 60 min/day and wants active engagement, not dead AFK servers).
- [ ] Optional Revive integration (max 2 per run, rising price or fixed 49 R, only if fair and non-predatory — confirm in Wave 2B).

### 3.3 Social Hub Loop ("Owned & Seen") *(TBD — MVP → Expanded)*
Define the **non-combat social gameplay** that makes players care about skins, Mythics, and VIP:
- [ ] **Equipped Follower(s):** Player walks around the 2D Hub plaza *as* their favorite unit's pixel sprite (in equipped Skin!), with their Pet following behind them (no 3D avatar — fully 2D).
- [ ] **Interactive Hub Stations:** Summon Altar (global/server celebration banner + VFX burst when someone pulls Legendary/Mythic!), Battle Portal, Training Dummy (test your 4-unit team's max chase combo live in the Hub and broadcast your record!), Leaderboard Podiums (Top Combo, Deepest Wave, Top Arena Rank — **NEVER top Robux spent** per `POLICY_AND_ETHICS.md` line 10!), Shop / Showcase Pedestals.
- [ ] **Hub Social Events:** Whole-server boosts (2x Drops / +25% XP / Confetti Party for 15 min) with buyer spotlight banner (opt-out toggle).

### 3.4 Async PvP Arena *(Update 1 Spec)*
- [ ] Defense team setup & test-fight ("Spar against your own Defense"!).
- [ ] Daily ticket allocation (e.g., 5–10 free/day; optional small ticket refresh SKU? Check fairness vs. Elo climb!).
- [ ] Matchmaking brackets (Elo range, anti-repeat opponent rules, starter bots for low-population launch).
- [ ] Season cadence (4-week seasons), rank tiers, end-of-season rewards (exclusive cosmetics/titles + Free Gems), soft reset formula.
- [ ] Anti-stall / Sudden Death rule + balance telemetry hook (track attacker win rate vs. 55–70% target).

### 3.5 Post-MVP Modes *(High-Level Hooks Only)*
- [ ] **Co-op Raids / Boss Rush (Update 2+):** 2–4 players tackle a giant boss (either shared HP pool turns or synchronized raid rounds) — lifts "Better with friends" score to 2/2 and enables heroic "Revive Team" / VIP raid-tag flexing.
- [ ] **Real-Time Draft PvP (Update 2+):** Pick/ban draft, 15s turn timer, coin flip for draft vs. opener, identical `BattleSim` rules.

---

## 4. Cross-Plan Interfaces

- **Outputs to `environments-and-hub.md`:** Exact list of physical Hub stations, Training Dummy pad, Podiums, and Battle Arena themes needed.
- **Outputs to `currency-and-sinks.md`:** Reward drop rates for Story first-clears, Story repeats, Infinite Waves, and Arena seasons.
- **Outputs to `social-commerce-and-live-offers.md`:** Where VIP tags, skins, gifts, and server boosts appear visibly to other players.
- **Outputs to `persistence-and-commerce-infra.md`:** Async PvP Defense snapshot storage + MemoryStore leaderboard hooks.

---

## 5. Open Questions

- [ ] Does the **Hub Training Dummy** (test your 4-unit chase combo right in front of other players in the Hub!) earn a dedicated MVP slot? *(Massive viral/video/social potential for very low engineering cost!)*
- [ ] Should Story stages cost "Stamina/Energy", or be **zero-stamina / unlimited play** (matching APL and Roblox's preference for frictionless play)? *(Strongly recommend NO stamina bar — Roblox players hate energy gates!)*
- [ ] Should Async PvP show replay logs of defenses so players can tune their defense team?

---

## 6. Planning Definition of Done

- [ ] Launch Story chapter/stage outline (at least 10–20 stages) and Infinite Wave scaling structure defined.
- [ ] Social Hub feature list locked with clear MVP vs. Update 1 split.
- [ ] Async PvP Elo, ticket, reward, and fair-play rules fully specified.
- [ ] Confirmed zero pay-to-win advantages in competitive leaderboards/PvP.
