# Product Requirements Document (PRD) — Anime Combo Quest

> **Status:** Skeleton v0.2 — all 8 root decisions locked · **Last Updated:** 2026-12-22  
> **Seed Document:** [GAME_DESIGN.md](../GAME_DESIGN.md) (Draft v0.6)  
> **Market & Monetization Basis:** `/Users/bisheshkhanal/Desktop/projects/roblox-game-research/` (Dec 2026 dataset)  
> **Planning How-To:** [PLANNING_PROCESS.md](./PLANNING_PROCESS.md) · **Shared Contracts:** [CONTRACTS.md](./CONTRACTS.md)  
> **External Review & Open-Decision Recommendations:** [reviews/gpt-6.3-astra-skeleton-review.md](./reviews/gpt-6.3-astra-skeleton-review.md) *(GPT-6.3 Astra `high`)*

---

## 1. Executive Summary & Pitch

**Anime Combo Quest** is a **pixel-art, turn-based anime gacha RPG** on Roblox combining:
- **Accessible collection & progression meta** proven by *Anime Pixel Legends* (summons, gear, pets, story stages, infinite waves, raids, skins, social hub).
- **Tactical turn-based chase-combo combat** inspired by *Naruto Online* and *Summoners War* (4-unit slots, Speed and turn bars, 4 physical combo states that trigger automatic multi-unit fight-scene chase chains, auto-first / manual-optional).

**Core Differentiator:** Top Roblox anime collectors either play themselves in real-time auto-combat (*Anime Pixel Legends*) or demand heavy 3D action animation (*Blox Fruits*, battlegrounds). We deliver the **visceral thrill of an anime combo chain** inside a **readable, phone-friendly, deterministic turn-based RPG** where team-building around chase links creates lasting strategic depth.

---

## 2. Product Pillars (Non-Negotiable)

All sub-plans must reinforce these six pillars. If a sub-plan conflicts with a pillar, the pillar wins.

| # | Pillar | What It Means |
|---|---|---|
| **P1** | **Chains are the fantasy** | Setting up a 10–20+ hit chase combo and watching units dash, juggle, slam, and finish like an anime fight scene is the core emotional payoff. |
| **P2** | **Simple to read, deep to build** | Every unit fits on one card (5-part kit + chase link arrow). Depth comes from team-building and slot order, never bloated turn rules. |
| **P3** | **Fair turns & fair play** | Speed differs by at most a fifth from the middle, and nothing sold adds to it. Money buys time, convenience, space, cosmetics, and deterministic access—never uncounterable PvP wins. |
| **P4** | **Auto-first, manual-optional, phone-first** | One player starts playing in seconds without reading a wall of text. Auto plays competently; manual gives tactical edge. Every screen works cleanly on a phone. |
| **P5** | **Owned & seen (Social Loop)** | Players keep a growing collection of units, skins, and pets—and *other players see them constantly* in a shared Social Hub, PvP showcases, and co-op modes. |
| **P6** | **Compliant, scalable, swappable** | Built from day 1 for Roblox's 2026–2027 rules: server-authoritative combat/economy, `PolicyService` compliance for paid random items, modular batched pixel art, and hot-swappable unit sprites to manage IP risk. |

---

## 3. Market & Monetization Readiness Assessment

Synthesizing `roblox-game-research` (`PLAYBOOK.md`, `GENRES.md`, `POLICY_AND_ETHICS.md`, `CASE_STUDIES.md`):

### 3.1 Playbook Must-Pass Checks
1. **Can one player start playing within seconds?** → **PASS (by design).** Launch straight into a playable PvE fight; zero lobby wait or matchmaking dependency.
2. **Does a new player understand without reading?** → **DESIGN RISK — MUST SOLVE IN FTUE.** Chase combos can look complex if explained with text. Solution: open Session 1 with a pre-built 4-unit chain demo where visual arrows + big combo counter teach the fantasy in 30 seconds ([quests-and-onboarding.md](./01-gameplay/quests-and-onboarding.md)).

### 3.2 Playbook 16-Point Earning Scorecard (Target ≥ 9/16)

| Criterion | Score | Rationale & Required Design Backing |
|---|---|---|
| Session length (target 13–18+ min) | 2 / 2 | Stage clears + team tweaks + summons + infinite waves naturally sustain 15–30 min sessions (also hits 10-min Creator Rewards threshold). |
| Reason to return tomorrow | 2 / 2 | Unfinished story chapters, awakening/gear builds, daily quests, arena seasons, rotating skins. |
| Who can pay (16+ first audience) | 2 / 2 | Turn-based anime RPGs skew 13–18+. Fits Roblox's 16+ launch gate and unlocks the **+42% US 18+ DevEx rate ($0.0054/R)** if we avoid R6 (we show no 3D avatar at all and leave the experience on R15). |
| What do I own? | 2 / 2 | Growing roster of units, skins, gear, pets, titles, hub cosmetics. |
| Who sees what I own? | 2 / 2 | **Only if we build the Social Hub** (follower unit/pet, Mythic summon server announcements, VIP tags, Arena podiums). *Without a hub, this drops to 0.* |
| Fair friction / pacing | 2 / 2 | Multiple fair sinks: unit leveling, gear crafting/upgrading, storage space, battle speed, cosmetic collecting. |
| Better with friends? | 1 / 2 | Hub flexing, gifting, whole-server boosts, async PvP rivalries at launch; rises to 2/2 with Co-op Raids in Update 2. |
| Cheap weekly sellables? | 1 / 2 | **Needs batched art pipeline.** Unit skins/recolor editions, VFX/kill sounds, and seasonal bundles make weekly drops cheap once sprite templates exist. |
| **Total** | **14 / 16** | **Strong earning potential**, contingent on solving the three structural risks below. |

### 3.3 The Three Structural Risks (and Architectural Mitigations)

Why `GENRES.md` warned solo devs away from Anime RPGs (47/100 owner score despite 14/16 earning score)—and how our plan neutralizes each risk:

| Risk | Evidence from Research | Mandatory Architectural Mitigation | Sub-Plan Owner |
|---|---|---|---|
| **1. Art & Animation Bottleneck** | Anime RPGs need large rosters (APL advertises 90+); hand-animating unique frames per move breaks small teams. | **Batched modular pixel-art pipeline:** shared humanoid pixel base rig/template, limited canonical pose sheets (idle, attack, hit, float, knockdown, dash), procedural motion (tweens, hitstop, smears, screen shake), and a reusable elemental VFX library. | [character-design-batching.md](./02-visuals-and-audio/character-design-batching.md), [move-and-vfx-design.md](./02-visuals-and-audio/move-and-vfx-design.md) |
| **2. Paid Random Item (Gacha) Regulation & Backlash** | Paid chance is blocked for **all of Australia**, **under-18 UK**, **under-18/unverified Brazil**, regulated in **Belgium/Netherlands**; Roblox Home (Aug 2026) penalizes buyer regret; APL's 99R summon-skip drew top player complaints. | **Same model as APL, with the required checks (D-02):** server-enforced `PolicyService` checks, live 100% odds, and for restricted players no paid summons, gem-free versions of bundles and VIP, and a direct-purchase unit shelf. **Accepted risk:** APL's paid summon-skip is copied even though it drew complaints there (D-04). | [summon-and-acquisition.md](./03-menus-and-shop/summon-and-acquisition.md), [shop-catalog-and-pricing.md](./03-menus-and-shop/shop-catalog-and-pricing.md), [compliance-and-risk.md](./06-production-and-launch/compliance-and-risk.md) |
| **3. Anime IP / DMCA Exposure** | Roblox prohibits unauthorized IP; takedowns (*Vox Seas*, alleged *Anime Adventures*) disrupt live games for weeks or permanently. | **Swappable sprite architecture + parody art rules ([CONTRACTS.md](./CONTRACTS.md) §7):** recognizable homage designs drawn 100% by us (no tracing), mandatory fallback sprite per unit, zero franchise names/logos/symbols/move names, 1-to-1 swappable sprite-sheet manifest per unit ID so any flagged design can be swapped in minutes without touching code. | [02-visuals-and-audio/OVERVIEW.md](./02-visuals-and-audio/OVERVIEW.md), [compliance-and-risk.md](./06-production-and-launch/compliance-and-risk.md) |

---

## 4. Target Audience, Platform & KPIs

| Metric | Target | Notes (from `NUMBERS.md` & `PLAYBOOK.md`) |
|---|---|---|
| **Launch Audience** | 16+ first (Roblox default) → Kids & Select after 100 Highly Engaged Players | No 3D avatar (fully 2D); experience Avatar setting left on R15 so US 18+ purchases can earn **$0.0054/R** (+42%) — re-verify before launch. |
| **First-60s Bounce** | Minimize (<25% target) | Gameplay video on game page (+39% RFY playtime); instant playable battle. |
| **Average Session** | **13–18+ min** (minimum 10 min for Creator Rewards) | Below 7 min, shops barely convert. |
| **D1 / D7 Retention** | **D1 ≥ 10%** (public test gate: 8%+) · **D7 ≥ 3%** (Season Pass gate) | Middle top game is 10.3% D1 / 1.6% D7. |
| **Payer Conversion** | **1–2%** of daily players | Need a 25–49 R entry SKU + clear shop visibility + Roblox Shop icon on. |
| **ARPDAU** | 1 R at launch → **2–5 R** healthy → **10+ R** scale | Track **Spend Days** (Home discovery signal since Aug 2026). |
| **Products vs. Passes** | 5–7 permanent Passes (99–799 R); majority revenue from repeatable **Developer Products** + **Gifts** | 84/100 top earners sell gifts; products drive ~70–88% of revenue in dev reports. |

---

## 5. Product Phasing (Aligned to Playbook Order of Operations)

We align feature scope directly with the proven monetization rollout gates from `PLAYBOOK.md`:

| Phase | Playbook Stage | Gameplay & Content Scope | Shop & Monetization Scope | Exit Gate |
|---|---|---|---|---|
| **Phase 0: Full Plan** | Stage 0 (Idea) | Lock this entire PRD tree + `CONTRACTS.md` | Monetization thesis & ethics red lines locked | All Wave 1–3 sub-plans marked `Locked` |
| **Phase 1: Vertical Slice / Prototype** | Stage 1 (Prototype) | `BattleSim` pure engine + unit tests, Fight Screen playback, Auto/Manual, 6–10 starter units, 10 Story stages, basic Hub, ProfileStore + Receipt/Refund/Policy infra | **Nothing on sale yet** (commerce & policy infra built and Emulator-tested) | Playtesters ask to play again; zero data/receipt bugs |
| **Phase 2: Small Public Test (Soft Launch)** | Stage 2–3 (Test & Fix First Minutes) | Full MVP loop: 12 launch units, Summons (with pity + compliance shelf), Leveling/Awakening, Basic Gear, Story Ch.1–2 + Infinite Waves, Daily Quests, basic Social Hub | **3 items only:** Starter Pack (49–99 R), 1 Small Cosmetic (35 R), 1 Repeatable Helper (25–49 R) | Tested on real phones; first-3-min FTUE fixed; **D1 ≥ 8%**, **Session ≥ 8–10 min** |
| **Phase 3: Launch Shop & Growth** | Stage 4–5 (Full Shop & Repeat Levers) | Expanded roster (~20–30 units), Unit Skins, Pets, Async PvP Arena, Hub showcase & server announcements | **Full Core Shop:** 6 Passes (VIP, 2x Drops, Gear Bag, Pet Storage, 3x Speed, Skip Summon Animation), Paid Gem packs + paid 10x summon, Price Ladder (25–1,999 R), Skins, Bundles, **Gift copies**, Whole-server boosts, Rotating Skin Shelf | **D1 ≥ 10%**, **1%+ buyers**, **Session ≥ 13 min** |
| **Phase 4: Seasons & LiveOps** | Stage 6 (Season) | Monthly themed events (isolated event currency), PvP Seasons, Battle Pass track (10+ tiers to start) | Season Pass (299–499 R), Event Bundles, Cosmetic Editions | **D7 ≥ 3%**, sustainable weekly/biweekly drop cadence |
| **Phase 5: Endgame & Scale** | Stage 7 (Scale) | Co-op Raids / Guild Bosses, **Auction House** (built last!), Real-time Draft PvP | Private Servers, Membership/Plus links, Earnings-based Roblox Ads (≤4% reinvestment) | **ARPDAU ≥ 4 R**, zero dupe/exploit incidents |

---

## 6. Master Plan Tree (Single-Source Index)

Every branch below inherits from this PRD and shares [CONTRACTS.md](./CONTRACTS.md).

```text
docs/
├── PRD.md                                  [You are here]
├── PLANNING_PROCESS.md                     Top-down methodology, wave order & gates
├── CONTRACTS.md                            Shared taxonomy, currencies & data contracts
│
├── 01-gameplay/                            CORE GAME, COMBAT, PROGRESSION & MODES
│   ├── OVERVIEW.md
│   ├── combat-system.md                    Turn order, 5-part kit, 4 combo states, chases, AI
│   ├── fight-screen.md                     Battle UX, targeting, combo counter, mobile HUD
│   ├── roster-and-kits.md                  Launch roster matrix, chase links, roles, dupes
│   ├── progression-gear-pets.md            XP, awakening, gear stats/slots, pets, power curve
│   ├── quests-and-onboarding.md            First 60s FTUE, story pacing, daily/weekly quests
│   └── modes-and-social.md                 Story, Infinite Waves, Async PvP, Hub, Raids (later)
│
├── 02-visuals-and-audio/                   ART DIRECTION, BATCHING PIPELINES & AUDIO
│   ├── OVERVIEW.md
│   ├── character-design-batching.md        Shared rigs, sprite templates, skins, IP-safe workflow
│   ├── move-and-vfx-design.md              Combo-state motion specs, hitstop, reusable VFX library
│   ├── environments-and-hub.md             Social Hub layout (show-off spots) & battle arenas
│   └── ui-kit-and-audio.md                 Cards, chase link badges, pixel UI kit, SFX/music
│
├── 03-menus-and-shop/                      NAVIGATION, SUMMONS & MONETIZATION STORE
│   ├── OVERVIEW.md
│   ├── menu-architecture-and-flows.md      Screen graph, 3-tap phone rule, team builder UX
│   ├── summon-and-acquisition.md           Banners, pity, live odds, restricted-region shelf
│   ├── shop-catalog-and-pricing.md         Passes vs. products, 4-step ladder, placement rules
│   └── social-commerce-and-live-offers.md  Gifts, bundles, VIP, server treats, rotating shop, season
│
├── 04-economy-and-liveops/                 CURRENCIES, SINKS, EVENTS & TRADING
│   ├── OVERVIEW.md
│   ├── currency-and-sinks.md               Free vs. paid currency wall, sources/sinks ledger
│   ├── retention-and-events.md             Session pacing, non-punishing daily check-in, cadence
│   └── auction-house-and-trading.md        [Post-MVP] Session-locked AH, taxes, anti-dupe/scam
│
├── 05-technical-architecture/              ENGINE, SCHEMAS, PERSISTENCE & COMMERCE TECH
│   ├── OVERVIEW.md
│   ├── data-models-and-content-pipeline.md ModuleScript schemas & hot-swap asset manifests
│   ├── battle-sim-and-playback.md          Deterministic BattleSim, BattleLog protocol, tests
│   └── persistence-and-commerce-infra.md   ProfileStore, ProcessReceipt, refunds, PolicyService
│
└── 06-production-and-launch/               DELIVERY, COMPLIANCE & GROWTH
    ├── OVERVIEW.md
    ├── compliance-and-risk.md              Policy/ethics checklist, IP protocol, Kids & Select
    └── analytics-and-growth.md             Telemetry schema, KPI dashboard, video, ads & tests

└── reviews/                                EXTERNAL REVIEWS & DECISION RECOMMENDATIONS
    └── gpt-6.3-astra-skeleton-review.md    GPT-6.3 Astra (high) critique + full open-item register
```

### Domain Status Tracker

| # | Domain | Overview | Sub-Plans | Current Status |
|---|---|---|---|---|
| 01 | Gameplay Mechanics | [01-gameplay/OVERVIEW.md](./01-gameplay/OVERVIEW.md) | 6 sub-plans | `Skeleton` |
| 02 | Visuals & Audio | [02-visuals-and-audio/OVERVIEW.md](./02-visuals-and-audio/OVERVIEW.md) | 4 sub-plans | `Skeleton` |
| 03 | Menus & Shop | [03-menus-and-shop/OVERVIEW.md](./03-menus-and-shop/OVERVIEW.md) | 4 sub-plans | `Skeleton` |
| 04 | Economy & LiveOps | [04-economy-and-liveops/OVERVIEW.md](./04-economy-and-liveops/OVERVIEW.md) | 3 sub-plans | `Skeleton` |
| 05 | Technical Architecture | [05-technical-architecture/OVERVIEW.md](./05-technical-architecture/OVERVIEW.md) | 3 sub-plans | `Skeleton` |
| 06 | Production & Launch | [06-production-and-launch/OVERVIEW.md](./06-production-and-launch/OVERVIEW.md) | 2 sub-plans | `Skeleton` |

---

## 7. Executive Decisions (Wave 0) — All Locked

Chosen by Sami. If another doc disagrees with this section, this section wins.

- [x] **D-01 Title & World — LOCKED 2026-12-22:** The title is **Anime Combo Quest**. The world is set up like Anime Pixel Legends: no overarching story, just a series of worlds, each a pixel parody of a famous anime setting with its own enemies and boss. One world = one Story chapter. World names are our own ([CONTRACTS.md](./CONTRACTS.md) §7 applies to places too). Thumbnail hook: "Build a team of 4 and unleash a 20-hit anime combo."
- [x] **D-02 Gacha & Monetization — LOCKED 2026-12-22: copy Anime Pixel Legends** (the old Option B).
  - **Gems** are earned by playing and pay for normal summons. They also come in Robux bundles and VIP.
  - **Paid Gems** are a separate balance sold for Robux, and only pay for a **paid 10x summon** with better odds. Gems can't be turned into Paid Gems.
  - Robux also buys passes, bundles, skins and small helpers. Every Robux item has a gift version at the same price, except the server celebration, which is for everyone anyway. Prices are in §7.1.
  - **Required by Roblox, so not optional:** because Gems come in Robux bundles, *every* banner counts as a paid random item. All banners show full odds. Players flagged `ArePaidRandomItemsRestricted` can't buy Paid Gems or the paid 10x, get gem-free versions of bundles and VIP, and can buy units directly at fixed prices. They can still summon with Gems they earned.
- [x] **D-03 Art & Roster — LOCKED 2026-12-22:** Art is made in-house. Sprites are **200 px tall in 448×448 cells**, changed from 128×128 on 2026-12-23 ([CONTRACTS.md](./CONTRACTS.md) §6). Launch with **12 units**:
  - **1 Mythic:** Limitless Frost.
  - **3 Legendary:** Yellow Flash, Shrine Tyrant, Lightning Avenger.
  - **4 Epic:** Orange Fox Ninja, Crimson Crow, Tidebreaker, Cherry Blossom Medic.
  - **4 Rare:** Iron Monk, Gale Ronin, Venom Shade, Lotus Sage.
  - **Free starter team (changed 2026-12-30):** Orange Fox Ninja, Crimson Crow, Tidebreaker, Lightning Avenger. Before, it was the four Rares.
  - Still to draw: the 4 Rares and the Medic. They wear recoloured enemy art until then.
  - **To confirm (Bishesh and Sami):** the build has a 13th unit, the Legendary Jade Empress, added on `main` after this was locked.
- [x] **D-04 Red Lines — LOCKED 2026-12-22: same limits as Anime Pixel Legends.**
  - **Free:** 1x and 2x battle speed, and Auto.
  - **Paid:** 3x battle speed and skipping summon animations.
  - **Never sold:** stats, or wins in PvP. Paid summons can still get a player strong units sooner; that is accepted.
  - **Highest price for one item:** 1,999 R.
- [x] **D-05 Duplicates — LOCKED 2026-12-22:** Changed 2026-12-30: extra copies go in the bag, and the player chooses to spend up to 5 on the unit for +1 each, a small stat bonus (starting value +2%, +10% at most). They are a bonus, never needed: all content must be beatable without them, and awakening doesn't use them. Extra **Legendary and Mythic** copies can be sold on the auction house at any time. Rare and Epic copies with no use left turn into Gold. Changed 2026-12-31: Summon Points also buy a copy, only of a unit that can still use it. Details: [CONTRACTS.md](./CONTRACTS.md) §2.1.
- [x] **D-06 Social Hub Scope for MVP — LOCKED 2026-12-21:** The **whole game is 2D**, Anime Pixel Legends-style. The Hub is a 2D side-view pixel plaza where every player appears as their showcase unit sprite, with Summon Altar, Battle Gate, Shop and Leaderboard stations (also on HUD buttons). No 3D world or avatar. See [CONTRACTS.md](./CONTRACTS.md) §6.
- [x] **D-07 Gear & Pets — LOCKED 2026-12-22:** 2 gear slots per unit, with fixed stats and fixed upgrades (no random stat rolls). Changed 2026-12-25: bosses drop unique items by chance, in a random quality ([power systems §5](./01-gameplay/power-systems.md)). Pets ship in Update 1. Changed 2026-12-31: every unit can wear one **crest**, chosen by the player and raised with Ore, never rolled ([progression](./01-gameplay/progression-gear-pets.md) §3.6).
- [x] **D-08 Platform — LOCKED 2026-12-22:** Landscape, phone first, computer supported. Aim for 60 FPS and never drop below 30 on a 4 GB Android phone.

### 7.1 Anime Pixel Legends price reference

From fan guides read on 2026-12-22, not the game itself. **They disagree on several prices, so check the in-game shop before setting ours.** Prices are in Robux.

| Item | APL price | Notes |
|---|---:|---|
| VIP pass | 199 | +25% gems from playing, daily gems, gold tag |
| 3x Speed pass | 149 | 2x is free in most guides |
| Bigger Bag pass | 149 | +250 gear slots |
| More Pet Storage pass | 149 | +100 pet slots (ours: with pets in Update 1) |
| Skip Summon Animation pass | 99 | Mythic cutscenes still play |
| 2x Drops pass | 399 | Gear drops only, not summons |
| Paid Gem packs | 79 / 199 / 399 / 999 | Double on first purchase; gem amounts differ between guides |
| Paid 10x summon | 500 Paid Gems (one guide says 800) | 1% Mythic, 20% Legendary; no pity mentioned |
| Starter / Hero / Legend bundles | 99 / 499 / 1,499 | One per account; from one guide only |
| Skins | 399–599 | |
| Skin bundle | 1,999 | Their most expensive item |
| Revive | 49 | PvE only, 3 per run; from one guide only |

Not copied: Instant Crest Roll. Our crests are chosen, never rolled (D-07).

Sources: [Paid Gems](https://allthings.how/anime-pixel-legends-paid-gems-prices-bundles-and-paid-x10-summons/) · [Passes](https://www.animepixel-legends.wiki/game-passes/) · [Shop](https://www.u7buy.com/blog/anime-pixel-legends-shop-guide/) · [Auction house](https://www.u7buy.com/blog/anime-pixel-legends-auction-house-guide/) · [Worlds](https://animepixellegendstierlist.site/wiki/)

---

## 8. Explicitly Parked / Out of Scope

Carried forward from [GAME_DESIGN.md](../GAME_DESIGN.md) §10 and reinforced by research:
- Custom player avatar fighter / main character skill tree
- Energy/mana/skill-point gauges
- Position-based targeting or grid movement
- Paid-only units with no free earnable route
- Conflict sales (steal/nuke other players), fake countdown timers, missed-day streak punishments
- Auction House before post-launch scale & battle-tested data locking
