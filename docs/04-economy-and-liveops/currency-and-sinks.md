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
| `FREE_GEMS` | Only inside bundles and VIP | Prologue, Check-in, Daily and Weekly tracks, Story bosses, every 25th wave, Arena, Codes | Summon banners only | Grades, then spare copies |
| `PAID_GEMS` | Yes | Robux Packs, Bundles | Paid 10x summon only | Can't be earned or traded |
| `UNIT_XP` | Indirect / 2x Boost | Story, Waves, Quests | Unit Leveling (Lv. 1–30) | Raising multiple chase-team builds |
| `AWAKEN_MAT` | No | Weekly Quests, Story, Star Chests, every 10th wave, Achievements | Unit Awakening tiers | Full roster awakening |
| `GEAR_ORE` | Only inside bundles | Story, Weekly Quests, Star Chests, Boss Waves, Salvage | Gear Upgrading (fixed results) | High upgrade levels |
| `SUMMON_POINTS` | No | 1 for every summon with Gems | Point exchange for a missing unit | Runs out when the roster is complete |
| `EVENT_TOKEN` | Optional fixed event packs | Seasonal Event Stages/Quests | Fixed Event Shop (expires/converts to small Gold after event) | Automatic post-event sunset |

### 3.2 Income of a Free Player

What `tools/economy_sim` measures: 20 battles on day 1, then 12 a day, all quests claimed. No events, seasons, Arena or codes, which come on top. Totals since the start:

| | Gems | Pulls | Gold | Training XP | Shards | Ore | Team |
|---|---:|---:|---:|---:|---:|---:|---|
| **Session 1** | 1,250 | 12 | 4,000 | 2,200 | 40 | 130 | Lv 12, Chapter 1 mid-boss |
| **Day 1** | 2,000–2,400 | 20–24 | 15,000 | 7,000 | 240 | 780 | Chapter 1 won, waves open |
| **Day 7** | 3,700 | 37 | 54,000 | 23,000 | 740 | 2,400 | Lv 30, gear +5, Chapter 2 won |
| **Day 30** | 9,300 | 93 | 130,000 | 53,000 | 1,400 | 4,000 | Fully awakened, gear +10 |

- The Legendary promise (30 pulls) falls in week 1, and day 7 adds a Legendary of the player's choice.
- The Mythic promise (75 pulls) falls on day 24 at the latest.
- **Where Gems come from:** prologue 1,000; check-in 100 a day; daily track 50; weekly track 600; Chapter 1 600; Chapter 2 400; every 25th wave 50. A normal week is 1,650.
- **Shards:** 10 for each weekly quest and 40 for the weekly track. The rest are one-time rewards from Story, chests, waves and achievements. Duplicates give none.
- **What things cost:** one unit to level 30 is 4,930 Gold and 2,465 XP. Awakening it fully is 175 Shards and 3,500 Gold. One item to +5 is 100 Ore and 500 Gold, to +10 it is 400 Ore and 3,500 Gold.
- **Repeats:** the first 50 wins a day on something already won pay in full, the next 50 pay half and no gear, and after that nothing until 00:00 UTC. First wins and new waves always pay, and quests go on counting. Without this a script could earn a month of Gold in half an hour. The numbers (`REPEATS_FULL`, `REPEATS_HALF`) are a proposal; a normal day has 12 to 20 battles.
- **Grades are never needed:** a player whose grades never count clears the same story. Hard Mode's last chapter takes some players longer.

### 3.3 What Passes Change

Same simulation, day 30:

| | Pulls | Gold | Ore | Team gear +10 |
|---|---:|---:|---:|---|
| Free | 93 | 130,000 | 4,000 | about day 25 |
| VIP | 130 | 136,000 | 4,000 | about day 25 |
| VIP + 2x Drops | 130 | 138,000 | 6,000 | about day 20 |
| VIP, restricted player | 93 | 171,000 | 4,300 | about day 30 |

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
