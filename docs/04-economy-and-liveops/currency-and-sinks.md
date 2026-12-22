# Sub-Plan: Currencies, Faucets & Sinks Ledger

> **Status:** Draft v0.3 (**Active MVP · `M2–M3`** — Aligned with `GAME_DESIGN.md` v0.8 + Astra Review)  
> **Built (2026-12-22), not yet run in Studio.** Numbers live in `Data/Economy.luau`; `lune run tools/economy_sim` checks them. The code decides where it differs from this page.  
> **Parent:** [04-economy-and-liveops/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [PRD.md](../PRD.md) (`D-02`, `D-05`), [progression-gear-pets.md](../01-gameplay/progression-gear-pets.md), [quests-and-onboarding.md](../01-gameplay/quests-and-onboarding.md), [modes-and-social.md](../01-gameplay/modes-and-social.md)  
> **Feeds Into:** [summon-and-acquisition.md](../03-menus-and-shop/summon-and-acquisition.md), [shop-catalog-and-pricing.md](../03-menus-and-shop/shop-catalog-and-pricing.md), [persistence-and-commerce-infra.md](../05-technical-architecture/persistence-and-commerce-infra.md)

---

## 1. Purpose & Scope

**Authoritative owner** of the 5-resource MVP balance sheet, free Gem pacing (calibrated to avoid immediate 10-unit roster exhaustion!), farming throughput, promo code caps, and inflation monitoring.

---

## 2. Five MVP Resources (`PAID_GEMS` Deleted — Direct Robux Pricing Throughout)

Two permanent HUD counters (`GOLD`, `FREE_GEMS`) + three Team/Inventory upgrade materials (`UNIT_XP`, `AWAKEN_MAT`, `GEAR_ORE`). Every grant and spend executes through ONE server ledger function recording `amount`, `balance`, `source`, `resourceId`, and `boostContribution`.

- **Gold Sinks:** Leveling (`20 + 10L`), Awakening (`500 / 1,000 / 2,000`), Gear Upgrades (`50 × nextLevel`), Deterministic Reforge (`250`), later cosmetic Gold shop.
- **Gem Sinks:** **Summons ONLY during MVP** (`100` Gems = 1 pull, `1,000` Gems = 10 pulls; zero alternate uses so economy interpretation stays crystal clear).
- **Paid Accelerators Bound:** Zero VIP XP bonus; zero permanent loot multiplier. Paid XP helpers (`PRODUCT_XP_5` / `PRODUCT_XP_15`) double **base fixed XP on eligible PvE victories only** (always balanced around the unboosted F2P curve!).

---

## 3. Exact `M3` Resource & Summon Budget (Calibrated for 10-Unit Pool!)

*Why 20 Week-1 pulls instead of 40–50:* Mathematical modeling on a 10-unit pool (`4/3/2/1`) shows 40 pulls already reach `9.03/10` unique units with `87%` duplicates! Pacing early pulls keeps collection exciting while leaning on Universal Awakening Shards & Exchange choices:

- **Exact Ordinary Gem Faucets:** Prologue (`300`), Stage 5 (`100`), Ch. 1 Clear (`500`), Daily Check-In (`100`/active day = 1 free pull/day), Completed Weekly Track (`400`/wk) → **Steady-State = `1,100` Gems/week (`11` pulls/week)**. *(Future first-clear chapters & real outage compensation budgeted separately.)*

| Horizon | Cumulative Earned Gems | Random Pulls | Cumulative Gold Target | Cumulative Training XP | Expected Team Milestone |
|---|---:|---:|---:|---:|---|
| **First 15 min** | `500` | **5** *(+4 starters)* | `2,400` | `1,200` | 4 starters + first pulls + Stage 5–6 + first gear |
| **Day 1** | `1,000` | **10** | `5,000` | `2,500` | Ch. 1 cleared + Infinite Waves unlocked |
| **Day 7** | `2,000` | **20** | `18,000` | `9,000` | Developed main 4-unit squad + first Awakenings |
| **Day 30** | `5,500` | **55** | `65,000` | `32,500` | Multiple built squads + Shard Exchange targets |

### Baseline Farming Throughput (No Stamina — Balanced per Minute!)
- **Normal Story Repeat:** ~`100` Gold / `50` Training XP per win.
- **Infinite Waves:** ~`40` Gold / `20` XP per ordinary wave; **Boss Waves (every 5)** grant `5×` normal wave (`200` Gold / `100` XP) + fixed Forge Ore & Gear drops. **Gems ONLY on designated first clears.**
- **Promo Codes Cap:** Maximum **`200` Gems per 28 days** across ordinary promo codes (prefer titles/cosmetics so codes never destabilize banner pacing; real outage compensation restores exact lost items separately).

---

## 4. Roster Saturation & Inflation Monitoring (`M3` Mandatory Telemetry)

1. **5 Mandatory Saturation Probes (`M3`):** Track (a) duplicate pull frequency, (b) % of players spending Universal Shards on Awakening, (c) % using Deterministic Shard Exchange, (d) days until a player perceives their collection as complete, (e) % building alternate formations (including non-chain squads!).
2. **Spender Sensitivity Cohorts:** Compare F2P vs. `49 R` cosmetic buyer vs. weekly `29 R` XP-helper buyer vs. regular helper buyer.
3. **Inflation Alert Rule:** Trigger economy review if median 7-day resource income exceeds spending by **`> 30%`** for **2 consecutive weeks** on active non-capped accounts.

---

## 5. Planning Definition of Done (`M2–M3`)
- [ ] All reward tables in `Data/Stages.luau` & `Data/Quests.luau` sum cleanly to the Day 1 / Day 7 / Day 30 targets above.
- [ ] Single authoritative server ledger implemented with retry-safe economy logging and inflation queries.
