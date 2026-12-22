# Sub-Plan: Quests & Onboarding (FTUE)

> **Status:** Skeleton v0.1 · **Planning Wave:** Wave 2A  
> **Parent:** [01-gameplay/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [fight-screen.md](./fight-screen.md), [roster-and-kits.md](./roster-and-kits.md), [progression-gear-pets.md](./progression-gear-pets.md)  
> **Feeds Into:** [retention-and-events.md](../04-economy-and-liveops/retention-and-events.md), [currency-and-sinks.md](../04-economy-and-liveops/currency-and-sinks.md), [analytics-and-growth.md](../06-production-and-launch/analytics-and-growth.md)

---

## 1. Purpose & Scope

**Owns:** The First-Time User Experience (first 60 seconds, first 5 minutes, first 15 minutes), gradual feature unlock schedule, Story progression quests, Daily/Weekly quests, Milestone/Achievement quests, and Season Pass quest hooks.  
**Does NOT own:** Reward economy totals ([currency-and-sinks.md](../04-economy-and-liveops/currency-and-sinks.md)), Season Pass pricing ([social-commerce-and-live-offers.md](../03-menus-and-shop/social-commerce-and-live-offers.md)), or visual tutorial pop-up styling ([ui-kit-and-audio.md](../02-visuals-and-audio/ui-kit-and-audio.md)).

---

## 2. Locked Foundations (from Research & `GAME_DESIGN.md`)

- **First-60s Bounce Rule (`x-roblox-guidance` F3):** Sessions under 60 seconds count as a negative bounce on Roblox Home. Players MUST see action within **5–10 seconds** of joining—no wall-of-text intro, no long loading cutscene!
- **Pre-Roll Ad Safety (`PLATFORM_TOOLS.md` §4):** Hold joining players safely via `Player.Presence` until loaded before starting the FTUE sequence.
- **"Understand without reading" Must-Pass (`PLAYBOOK.md` Step 1):** Over two-thirds of newcomers quit broken tutorials on phones (`Y14`). Teach by doing (glowing tap targets, visual arrows, short 3–6 word callouts).
- **10–15 Min Session Target:** Creator Rewards triggers at **10 min**; monetization conversion lifts sharply past **13 min**. Session 1 must naturally flow through multiple bite-sized goals without hitting an artificial paywall!
- **First Shop Exposure Rule (`POLICY_AND_ETHICS.md` line 6):** **ZERO purchase pop-ups** on join, on loss, or before the player has experienced real fun and their first meaningful win. Starter Pack appears calmly *after* the first success.
- **Season Quest Fairness Rule (`MECHANICS_CATALOG.md` #9):** Quests must **NEVER** require spending paid currency or Robux.
- **Non-Punishing Habit Loop (`POLICY_AND_ETHICS.md` line 8):** Daily rewards/quests count progress and pause cleanly; never reset a streak to punish a missed day.

---

## 3. Structured Gaps to Fill

### 3.1 The First 15 Minutes Beat Sheet *(TBD — Critical Retention Lever)*
*Note: Reconcile `GAME_DESIGN.md` §6.8 (which unlocked chases at Stage 15–20) with Pillar P1 ("Chains are the fantasy")! Showing a juicy pre-built chase chain in Minute 1 hooks players immediately, while teaching manual team-building of chains can still unlock gradually around Stage 5–10.*

| Time Window | Player Action | What They Learn (No Reading) | Reward / Hook |
|---|---|---|---|
| **0:00 – 0:15** | Join → Safe presence check → Instant playable prologue fight (pre-built 4-unit chain team!) | Watch a **16-hit chase combo** erupt on screen (`HIGH FLOAT → KNOCKDOWN → KNOCKBACK → LOW FLOAT`) | Pure dopamine; proves core fantasy before 60s bounce window! |
| **0:15 – 1:30** | Win prologue → Arrive at Social Hub → Tap glowing Summon Altar (free guaranteed 1st multi/starter units) | How summoning & unit cards work | Own first 3–4 units + see other players flexing in Hub |
| **1:30 – 4:00** | Clear Story Stages 1–3 on Auto → Equip newly pulled unit → Notice chase-link glow on Team screen | Core loop: Fight → Earn → Upgrade → Push | First level-up + first Quest claim + Starter Pack quietly unlocked |
| **4:00 – 10:00** | Clear Stages 4–6 → Try Manual targeting (Element arrow + `"CHAIN READY!"` badge) → Beat Chapter 1 Mid-Boss | Manual play beats tougher fights; chase links matter | First Gear drop + Epic unit milestone |
| **10:00 – 15:00+** | Unlock Infinite Waves or Chapter 1 Boss → Complete 3 Daily Quests → Pull again with earned Gems | Unfinished goal to return tomorrow (Chapter 2, Arena, next unit) | Hits Creator Rewards 10-min & Playbook 13-min mark |

*(Replace draft beats above with exact scripted steps, camera cues, and fallbacks if player disconnects mid-FTUE!)*

### 3.2 Gradual Feature Unlock Schedule *(TBD)*
| Milestone / Stage | Feature Unlocked | Guided Highlight? |
|---|---|---|
| Join (0:00) | Prologue Chain Battle + Auto-Battle | Yes (1-tap) |
| Stage 1–2 | Summon Altar + Team Equip + Unit Leveling | Yes (guided arrow) |
| Stage `TBD (4–5)` | Manual Targeting + Focus Target + Element Triangle cues | Short visual cue |
| Stage `TBD (6–8)` | Team Chase-Link Builder highlight (build your own 4-chain) | Short interactive puzzle stage! |
| Stage `TBD (10)` | Gear Equipping & Upgrading + Infinite Waves | Yes |
| Mid-Game (`TBD`) | Awakening, Gear Upgrading, Pets (Update 1) | Contextual unlock |
| Endgame (`TBD`) | Async PvP Arena, Raids (Update 2), Auction House (Update 2+) | Contextual unlock |

### 3.3 Quest Taxonomy & Structures *(TBD)*
Define the four quest tracks and their exact trigger hooks (for `05-technical-architecture`):
- [ ] **Main / Story Quest Track (Linear Breadcrumbs):** Always shows 1 active goal banner in Hub/Menu ("Clear Stage 1-4", "Level a unit to Lv. 5", "Trigger a 10+ hit combo") — eliminates "what do I do next?" confusion!
- [ ] **Daily Quests (5–6 bite-sized tasks, 10–15 min total):** e.g., Win 3 battles, Trigger 3 chase chains, Level a unit once, Clear 5 Infinite Waves, Play 1 Arena match. Milestone chests at 2/4/6 completed (drives 10+ min daily return!).
- [ ] **Weekly Quests (5 longer tasks):** Drives D7 retention and feeds Season Pass XP (Phase 4).
- [ ] **Combo Mastery / Milestone Achievements (One-time):** "Land a 15-hit combo", "Land a 20-hit combo", "Collect 10 units", "Beat Ch. 1 without losing a unit" — teaches system depth and gives clear free-gem goals.

### 3.4 Quest Trigger Catalog *(TBD — Contract with Tech)*
List canonical server-tracked counters (`BATTLES_WON`, `MAX_COMBO_REACHED`, `CHASES_TRIGGERED`, `UNITS_LEVELED`, `SUMMONS_PERFORMED`, `WAVES_CLEARED`, `ARENA_PLAYED`, `GEAR_UPGRADED`) so adding new quests/events is 100% data-driven.

---

## 4. Cross-Plan Interfaces

- **Consumes from `fight-screen.md`:** Tutorial overlays, forced first-battle script, combo-counter callouts.
- **Outputs to `currency-and-sinks.md`:** Exact free Gem, Gold, and XP faucet from Main, Daily, Weekly, and Milestone quests.
- **Outputs to `analytics-and-growth.md`:** Step-by-step FTUE funnel telemetry events (`ftue_step_1_join` through `ftue_step_10_ch1_clear`) to diagnose drop-offs on real phones!

---

## 5. Open Questions

- [ ] Can a returning/alt player skip the guided FTUE arrows after Prologue, or keep it so fast (<90 seconds) that nobody needs a skip button?
- [ ] Should "Combo Trial" mini-stages (puzzle fights with preset units where you discover a 16-hit chain) be a recurring quest type for each chapter?
- [ ] How many free summons should a new player earn in their first 15 minutes (e.g., 10 pulls?) so the collection hook lands immediately?

---

## 6. Planning Definition of Done

- [ ] Minute-by-minute FTUE beat sheet finalized and disconnect-safe (resumes cleanly on rejoin).
- [ ] Full unlock schedule reconciled between `PRD.md`, `roster-and-kits.md`, and `menu-architecture-and-flows.md`.
- [ ] Complete Daily / Weekly / Main / Achievement quest tables written with canonical server trigger IDs.
- [ ] Zero quests require spending Robux; zero punishing streak resets.
