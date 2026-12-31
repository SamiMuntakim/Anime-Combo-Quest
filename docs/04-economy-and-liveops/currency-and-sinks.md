# Sub-Plan: Currencies, Faucets & Sinks Ledger

> **Status:** Built, not yet run in Studio. Numbers live in `Data/Economy.luau`; `lune run tools/economy_sim` checks them. The code decides where it differs from this page.  
> **Parent:** [04-economy-and-liveops/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [PRD.md](../PRD.md) (Decision D-02), [progression-gear-pets.md](../01-gameplay/progression-gear-pets.md), [quests-and-onboarding.md](../01-gameplay/quests-and-onboarding.md), [modes-and-social.md](../01-gameplay/modes-and-social.md)  
> **Feeds Into:** [summon-and-acquisition.md](../03-menus-and-shop/summon-and-acquisition.md), [shop-catalog-and-pricing.md](../03-menus-and-shop/shop-catalog-and-pricing.md), [persistence-and-commerce-infra.md](../05-technical-architecture/persistence-and-commerce-infra.md)

---

## 1. Purpose & Scope

**Owns:** The unified **Economy Ledger**—defining every currency & upgrade material, enforcing strict Free vs. Paid currency walls, balancing every Faucet (Story, Infinite Waves, Quests, Daily Check-In, Arena, Codes) against every Sink (Summons, Leveling, Awakening, Gear Upgrading/Reforging, AH Taxes), and preventing inflation.  
**Does NOT own:** Real-Robux SKU pricing ([shop-catalog-and-pricing.md](../03-menus-and-shop/shop-catalog-and-pricing.md)) or combat stat scaling ([progression-gear-pets.md](../01-gameplay/progression-gear-pets.md)).

---

## 2. Locked Foundations

- **Single Server Ledger (`MECHANICS_CATALOG.md` #6):** Every currency grant and spend routes through ONE authoritative server module with structured audit logs.
- **Compliance Currency Wall (`POLICY_AND_ETHICS.md` §3):** Any currency purchasable with Robux makes *any* random mechanic it can buy a **Paid Random Item**! Under PRD D-02, `PAID_GEMS` and `FREE_GEMS` (sold inside bundles) both count, so restricted players must never receive either through Robux, gifts or trades. `GEAR_ORE` can be in bundles only because gear upgrades aren't random.
- **Event Currency Isolation (`PLAYBOOK.md` Mistake #6):** Seasonal events MUST mint and spend their own temporary `EVENT_TOKEN` so holiday events never cause permanent `FREE_GEMS` / `GOLD` hyperinflation.
- **Transparent Real Cost (`POLICY_AND_ETHICS.md` line 7):** Where an in-game paid currency sits between Robux and an item, show clear pricing and avoid awkward leftover bundle traps.

---

## 3. Structured Gaps to Fill

### 3.1 Master Currency & Material Matrix
| Currency ID | Buyable w/ Robux? | Sources (Faucets) | Sinks | Soft Cap / Anti-Inflation Valve |
|---|---|---|---|---|
| `GOLD` | No | Story, Waves, Quests, Gear Salvage, extra Rare/Epic copies | Leveling, Awakening, Gear Upgrade, AH Listing/Tax | High gear levels; later a cosmetic Gold shop |
| `FREE_GEMS` | Only inside bundles and VIP | Prologue, Check-in, Daily and Weekly tracks, Story bosses, every 25th wave, Arena, Combo Trials (300, once), Hero Stories (280, once), Codes | Summon banners only | Copies: +1 each, or Gold from the auction |
| `PAID_GEMS` | Yes | Robux Packs, Bundles | Paid 10x summon only | Can't be earned or traded |
| `UNIT_XP` | Indirect / 2x Boost | Story, Waves, Quests | Unit Leveling (Lv. 1–80, the cap grows with the story) | Raising multiple chase-team builds |
| `AWAKEN_MAT` | No | Weekly Quests, Story, Star Chests, every 10th wave, Achievements | Unit Awakening tiers | Full roster awakening |
| `GEAR_ORE` | Only inside bundles | Story, Weekly Quests, Star Chests, Boss Waves, Salvage | Gear Upgrading, Crests (fixed results) | Crests: 4,400 for each unit |
| `SUMMON_POINTS` | No | 1 for every summon with Gems | Point shop: missing units, extra copies, Gold, Training XP, Gems, Arena tickets | Weekly limits; copies stop at +5 |
| `EVENT_TOKEN` | No | Seasonal Event Stages/Quests | Fixed Event Shop | Leftovers are gone when the event ends |

### 3.2 Income of a Free Player

What `tools/economy_sim` measures: 20 battles on day 1, then 12 a day, all quests claimed. No events, seasons, Arena or codes, which come on top. Totals since the start:

| | Gems | Pulls | Gold | Training XP | Shards | Ore | Team |
|---|---:|---:|---:|---:|---:|---:|---|
| **Session 1** | 1,250 | 12 | 4,600 | 2,000 | 44 | 110 | Chapter 1 mid-boss |
| **Day 1** | 2,000–2,750 | 20–27 | 19,400 | 7,000 | 310 | 970 | Lv 21, Chapter 2 won, waves open |
| **Day 7** | 3,860 | 38 | 90,700 | 27,900 | 1,070 | 2,700 | Lv 27, gear +7, Chapter 3 won |
| **Day 14** | 5,770 | 58 | 163,500 | 49,900 | 1,640 | 4,200 | Lv 31, gear +9, Chapter 5 won |
| **Day 21** | 7,690 | 77 | 260,000 | 76,000 | 2,470 | 5,800 | Lv 36, gear +10, Chapter 6 won |
| **Day 30** | 10,030 | 100 | 366,000 | 108,000 | 3,230 | 7,300 | Lv 40, 3 awakenings each, Chapter 8 won |
| **Day 45** | 14,500 | 145 | 566,000 | 162,000 | 4,420 | 9,900 | Lv 48, 4 awakenings, nearly all Legendary +10, Chapter 10 won |
| **Day 60** | 18,170 | 181 | 767,000 | 215,000 | 5,770 | 13,400 | Lv 54, 4 to 5 awakenings each |

- The Legendary promise (35 pulls) falls in week 1, and day 7 adds a Legendary of the player's choice.
- The Mythic promise (90 pulls) falls around day 27.
- **Where Gems come from:** prologue 1,000; check-in 100 a day; daily track 50; weekly track 600; Chapter 1 600; Chapter 2 400; Chapters 3 to 9 150 each; Chapter 10 400; every 25th wave 50. The later chapters pay few Gems so that a month stays near 10,000. A normal week is 1,650.
- **Combo Trials** aren't in the table either. All 40 pay once: 300 Gems, 16,000 Gold, 2,000 XP, 104 Shards, 280 Ore.
- **Hero Stories** aren't either. All 14 pay once: 280 Gems, 18,200 Gold, 2,100 XP, 70 Shards, 210 Ore. Most of it needs the hero, so it comes in slowly.
- **The Margins** pay up to 30 pages a week: 7,500 Gold, 1,800 XP, 120 Ore, 30 Shards in all. Milestones, once: 21,000 Gold, 800 XP, 120 Ore, 80 Shards. No Gems.
- **Errands** of the townsfolk aren't either. All 41 pay once, over ten chapters: 59,200 Gold, 14,100 XP, 135 Shards, 450 Ore, no Gems.
- **Shards:** 10 for each weekly quest and 40 for the weekly track. The rest are one-time rewards from Story, chests, waves and achievements. Duplicates give none.
- **What things cost:** one unit to level 30 is 19,110 Gold and 7,325 XP. To level 50 it is 101,000 Gold and 36,000 XP, to 70 240,000 and 85,000. Three awakenings are 375 Shards and 3,500 Gold, all five 1,175 and 20,500. One item to +5 is 100 Ore and 500 Gold, to +10 it is 400 Ore and 3,500 Gold; an Legendary one costs twice that.
- **Repeats:** the first 50 wins a day on something already won pay in full, the next 50 pay half and no gear, and after that nothing until 00:00 UTC. First wins and new waves always pay, and quests go on counting. Without this a script could earn a month of Gold in half an hour. The numbers (`REPEATS_FULL`, `REPEATS_HALF`) are a proposal; a normal day has 12 to 20 battles.
- **Crests** (from chapter 5) take the Ore that gear no longer needs: 8 free players had about 530 left on day 60 instead of about 5,200. Chapter 10 stayed where it was (day 34, before 32: within the luck of 8 players).
- **Grades are never needed:** a player whose grades never count can clear the same story, chapter 10 about 8 days later (2 of 6 needed more than 60 days).

- **Fight XP** isn't in the table: units get it directly (see [progression](../01-gameplay/progression-gear-pets.md)). In `tools/economy_sim` with 4 free players it moved the median day of chapter 10 from 35 to 26, of team level 40 from 29 to 21 and of 50 from 49 to 35. `Economy.FIGHT_XP` is the dial; at 0.5 chapter 10 falls on day 28.

### 3.3 What Passes Change

Same simulation, day 30:

| | Pulls | Gold | Ore | Team gear +10 |
|---|---:|---:|---:|---|
| Free | 100 | 366,000 | 7,300 | about day 21 |
| VIP | 141 | 389,000 | 7,400 | about day 21 |
| VIP + 2x Drops | 140 | 407,000 | 11,800 | about day 5 |
| VIP, restricted player | 99 | 484,000 | 7,600 | about day 14 |

- VIP adds 25% to Gems from playing and 50 Gems a day. A restricted player gets Gold and materials instead, and never a Gem that Robux paid for.
- 2x Drops doubles gear and Ore from battles, nothing else.
- Every bonus is logged apart from normal income, so balance is always judged on the free numbers.

### 3.4 Promo Codes & Compensation Guidelines *(TBD)*
- [x] At most 200 Gems from ordinary codes in 28 days (`CODE_GEMS_PER_28_DAYS`).

---

## 4. Cross-Plan Interfaces

- **Consumes from `progression-gear-pets.md`:** Upgrade cost curves (Gold, XP, Ore, Shards).
- **Consumes from `quests-and-onboarding.md` & `modes-and-social.md`:** Every reward faucet trigger.
- **Outputs to `summon-and-acquisition.md`:** Exact cost per 1x/10x pull and pity targets.
- **Outputs to `persistence-and-commerce-infra.md`:** Server currency ledger functions, overflow/negative-balance guards, and separate `normal_earned` vs. `boosted_earned` analytics tags.

---

## 5. Open Questions

- [x] A second `PAID_GEMS` currency is used, as in APL (PRD D-02).
- [x] One pull costs 100 Gems, ten cost 1,000. The paid summon costs 500 Paid Gems for ten.

---

## 6. Planning Definition of Done

- [x] Master Currency Matrix (§3.1).
- [x] Day 1 / Week 1 / Month 1, free and boosted (§3.2, §3.3).
- [ ] Promo code & Event Currency isolation rules locked.
- [ ] Zero unbounded faucets or missing endgame sinks identified.
