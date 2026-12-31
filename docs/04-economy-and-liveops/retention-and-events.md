# Sub-Plan: Retention Loops, Check-In & LiveOps Cadence

> **Status:** Draft v0.3 (**Active MVP: Daily Session + Cumulative Check-In (`M3`)** · Seasonal Events Deferred to `M4–M5`)  
> **Built (2026-12-22), not yet run in Studio.** Quests and check-in are live. Events exist behind a flag; dates are in [liveops-calendar.md](./liveops-calendar.md). The code decides where it differs from this page.  
> **Parent:** [04-economy-and-liveops/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [quests-and-onboarding.md](../01-gameplay/quests-and-onboarding.md), [modes-and-social.md](../01-gameplay/modes-and-social.md), [character-design-batching.md](../02-visuals-and-audio/character-design-batching.md)  
> **Feeds Into:** [social-commerce-and-live-offers.md](../03-menus-and-shop/social-commerce-and-live-offers.md), [06-production-and-launch/OVERVIEW.md](../06-production-and-launch/OVERVIEW.md)

---

## 1. Purpose & Scope

**Owns:** The 12–18 minute voluntary daily session rhythm, non-punishing 7-day Newcomer & 28-day Veteran check-in calendars, realistic biweekly update cadence, and the reusable `M4–M5` earn-only seasonal event blueprint.

---

## 2. Daily Session Rhythm & No Offline Chest (`M3`)

- **Target Voluntary Daily Loop (~12–18 min):** Claim cumulative check-in (`100` Gems = 1 pull!) → push 2–3 Story or Hard Mode stages, or an Infinite Waves run from a checkpoint → tweak formation/gear on Combo Dummy → claim 3-of-5 Daily Quests → set next clear goal (next Awakening tier, Shard Exchange unit, or Wave milestone). Never artificially pad fight durations to chase engagement minutes!
- **NO Offline Earnings Chest in MVP:** Keeps progression active, avoids idle-game XP inflation, and eliminates an unnecessary paid double-collect temptation.

---

## 3. Non-Punishing Cumulative Check-In Schedules (`M3` — Never Resets!)

*Daily `100` Gems is already accounted for in [currency-and-sinks.md](./currency-and-sinks.md); milestones below are one-time Newcomer bonuses:*

| Cumulative Active Day | Newcomer Milestone Bonus |
|---:|---|
| Day 1 | Starter Portrait Frame |
| Day 2 | **Choice of an Epic** (the ones they don't have come first) |
| Day 3 | `250` Training XP |
| Day 4 | Refined Weapon + Refined Charm |
| Day 5 | `25` Awakening Shards |
| Day 6 | `50` Forge Ore |
| **Day 7** | **Guaranteed Legendary Selector** (any Legendary; the ones they don't have come first) |

- **Veteran Cycle (Post-Day 7):** Repeating **28-active-day** cumulative cycle (never resets on missed days!) keeping the steady `100` Gems/active-day check-in plus a cosmetic every 7th active day. Three cycles have looks of their own (`VETERAN` in `Data/CheckIn.luau`); after that the third repeats and pays gold, XP, ore and shards instead.
- **Where it is announced:** from the win of 1-1 on, a gift or a hero of choice that waits is the goal on the hub and on Quests, before every other one, until it is taken (`View.gift` in `Meta/Domains/Quests.luau`). The guide's arrow points at it too. From the second check-in on, Check-in also opens by itself, once a day, when the player comes to the hub and the gift is waiting (`App/DailyGift.luau`, decided 2026-12-31).

---

## 4. Sustainable Small-Team Update Cadence & Seasonal Event Stub (`M4–M5`)

- **Realistic Cadence (Aligned with Measured Art Capacity):**
  - **Weekly (Internal/Light):** Balancing tweaks, bugfixes, telemetry review.
  - **Biweekly Public Update:** Genuine content drop (new skin, challenge stage, Combo Trial, or QoL) paired with 1 honest Roblox Update Event invitation. Maintain **1 complete update in reserve**!
  - **Every 4 Weeks (Post-Expansion):** 1 new original/vetted character (increase pace ONLY after real art throughput proves faster!).
- **Reusable Seasonal Event Blueprint (`M4–M5`):** 1 backdrop of its own + 5 stages + 1 fixed event store + 1 earnable costume. **`EVENT_TOKEN`** is **earn-only**, strictly isolated from core currencies, expires cleanly **7 days after event end** with clear notice, and has **NO Gold conversion**.
- **Something to push for** (what we aim for; check it against real players):
  - *First day:* chapter 1, then the new world, Hard Mode and waves open at once.
  - *First two weeks:* chapter 2, wave 20 to 30, the first Hard stages.
  - *First month and after:* Hard Mode of chapter 2, wave 40 to 60, Arena, Raids. Hard stages and boss waves pay Forge Ore and Awakening Shards every time, so a short session always moves something.

---

## 5. Planning Definition of Done (`M3` Exit)
- [ ] 7-day Newcomer + 28-day Veteran UTC cumulative check-in tables locked and verified non-resetting.
- [ ] Confirmed zero offline chest and zero Robux-purchasable event tokens in `M3`.
