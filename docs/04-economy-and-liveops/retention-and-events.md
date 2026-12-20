# Sub-Plan: Retention Loops, Session Pacing & LiveOps Events

> **Status:** Skeleton v0.1 · **Planning Wave:** Wave 2B  
> **Parent:** [04-economy-and-liveops/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [quests-and-onboarding.md](../01-gameplay/quests-and-onboarding.md), [modes-and-social.md](../01-gameplay/modes-and-social.md), [character-design-batching.md](../02-visuals-and-audio/character-design-batching.md)  
> **Feeds Into:** [social-commerce-and-live-offers.md](../03-menus-and-shop/social-commerce-and-live-offers.md), [06-production-and-launch/OVERVIEW.md](../06-production-and-launch/OVERVIEW.md)

---

## 1. Purpose & Scope

**Owns:** The deliberate design of **Session Length (13–18+ min)**, **Day 1 / Day 7 / Day 28 return habits**, **non-punishing Daily Check-In**, **Update Cadence** (cheap weekly/biweekly drops using our batched art pipeline), **Update Invitations**, and **Seasonal Event Blueprints**.  
**Does NOT own:** Specific quest triggers ([quests-and-onboarding.md](../01-gameplay/quests-and-onboarding.md)) or individual SKU pricing ([shop-catalog-and-pricing.md](../03-menus-and-shop/shop-catalog-and-pricing.md)).

---

## 2. Locked Foundations (from Research)

- **Creator Rewards & Home Algorithm Alignment (`PLATFORM_TOOLS.md` §4 & `x-roblox-guidance` F3):**
  - Creator Rewards pays **5 R/day** per Active Spender who plays **≥ 10 minutes** when your game is one of their **first 3 games of the day**!
  - Roblox Home prioritizes: (1) Play-through rate, (2) Low <60s bounce, (3) Play Days (D1, D2–7, D8–28), (4) Playtime/day (capped at 60 min/day for ranking), (5) **Spend Days**.
- **Daily Check-In Ethics (`POLICY_AND_ETHICS.md` line 8 & `MECHANICS_CATALOG.md` #14):**
  - Count **cumulative days played** (e.g., Day 1 → Day 7 → Day 14 → Day 28 cycle). **NEVER reset a missed day and NEVER sell streak repair!**
  - Daily rewards are a gentle welcome gift, never a replacement for having an *unfinished goal the player cares about*.
- **Update Invitations Work (`Y11` in `CASE_STUDIES.md`):** Sending Roblox Update Events/Invitations brought **3× more returning players** back after a content patch!
- **Rest Between Seasons (`MECHANICS_CATALOG.md` #9):** Include ≥ 1 week rest between monthly Season Passes so players and devs avoid burnout.

---

## 3. Structured Gaps to Fill

### 3.1 Ideal Daily Session Pacing Arc (Target: 15–20 Minutes) *(TBD)*
Design the natural rhythm that makes our game one of a player's **first 3 games of the day** and cleanly passes the 10-min Creator Rewards & 13-min monetization thresholds:
- **Minute 0–1:** Join Hub → Claim non-punishing Daily Check-In + see rotating Skin pedestal / Server Boosts.
- **Minute 1–5:** Push 2–3 Story stages or 1 quick Infinite Waves run (hits 3 Daily Quests).
- **Minute 5–10:** Upgrade units/gear, tweak 4-slot chase order on Training Dummy, do 1–2 Async PvP Arena matches (Update 1).
- **Minute 10–15+:** Claim Daily Quest Milestone Chest → Pull on Summon Altar with earned Gems → Test new unit / set tomorrow's goal ("20 more shards to Awaken!", "10 pulls to Legendary Pity!").

### 3.2 Non-Punishing Cumulative Daily Check-In Calendar *(TBD)*
- [ ] Define 7-day Newcomer Welcome track (highlights: Day 2 Epic Chase Extender, Day 4 Gear Set, Day 7 Featured Legendary/Selector — huge D7 hook!).
- [ ] Define repeating 14-day or 28-day cumulative Veteran Check-In track (pauses on missed days; never resets).

### 3.3 Sustainable Weekly / Biweekly LiveOps Cadence *(TBD)*
Prevent small-team burnout by separating **Cheap Weekly Drops** from **Major Monthly Beats**:
| Cadence | What Ships | Art / Engineering Effort |
|---|---|---|
| **Weekly (Lightweight)** | 1–2 Batched Skins/Recolors + Rotating Shop refresh + 1 Balance/QoL fix + Featured Banner swap | Low (uses existing sprite templates!) |
| **Biweekly** | 1–2 New Units (from pre-batched queue) OR New Challenge Stage / Hard Chapter + Roblox Update Event invite | Medium |
| **Monthly (Phase 4+)** | New Season Pass track + Themed Mini-Event (isolated `EVENT_TOKEN`) + PvP Season reset + 4-Skin Event Bundle | High (planned 3–4 weeks ahead) |

### 3.4 Seasonal Event Template (Reusable Blueprint) *(TBD)*
Standardize holiday/themed events (e.g., Frost Festival, Eclipse Tournament, Crimson Moon) so every event reuses the exact same code:
- [ ] 1 re-tinted Event Arena backdrop + 5–10 event stages / wave modifier.
- [ ] Dedicated `EVENT_TOKEN` currency earned by playing event stages + event quests (isolated from core Gems/Gold!).
- [ ] Fixed Event Store (1 earnable Event Skin, Awakening Mats, Portrait Frame, Title — zero paid random boxes!).
- [ ] Optional Event Skin Set Bundle + Event Currency starter pack (matching *Dandy's World*'s clean reusable seasonal pattern!).

---

## 4. Cross-Plan Interfaces

- **Consumes from `quests-and-onboarding.md`:** Daily/Weekly quest timing & rewards.
- **Consumes from `character-design-batching.md`:** Realistic weekly skin & biweekly unit production capacity.
- **Outputs to `social-commerce-and-live-offers.md`:** Rotating Shop schedule, Season Pass calendar, and Event Bundle dates.
- **Outputs to `analytics-and-growth.md`:** Retention milestones (`D1 ≥ 10%`, `D7 ≥ 3%`, `Session ≥ 13m`) and Roblox Event/Update notification cadence.

---

## 5. Open Questions

- [ ] Should we include a light **Offline / Idle Training Chest** (e.g., caps at 8 hours of modest Gold/XP, collected on login, with optional 19–39 R "Double Collect" Dev Product per `Y4`/`Y7`), OR keep all earning active-play? *(Idle chest adds a gentle daily login hook without punishing missed days—verify it doesn't inflate the Gold/XP curve!)*
- [ ] What exact Newcomer Day-7 milestone reward maximizes D7 ≥ 3% (needed to unlock the Season Pass gate)?

---

## 6. Planning Definition of Done

- [ ] 15-minute daily session arc validated against mode durations and quest counts.
- [ ] 7-day Newcomer + 28-day Cumulative Check-In tables finalized (zero streak punishment).
- [ ] Weekly/Biweekly/Monthly LiveOps calendar verified against actual team art capacity.
- [ ] Reusable Seasonal Event template locked with strict `EVENT_TOKEN` isolation.
