# Sub-Plan: Currencies, Faucets & Sinks Ledger

> **Status:** Skeleton v0.1 · **Planning Wave:** Wave 2B  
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
- **Compliance Currency Wall (`POLICY_AND_ETHICS.md` §3):** Any currency purchasable with Robux makes *any* random mechanic it can buy a **Paid Random Item**! Keep `GEAR_ORE` (if Reforging is random) strictly non-purchasable, and enforce PRD D-02 cleanly on `FREE_GEMS` vs. `PAID_GEMS`.
- **Event Currency Isolation (`PLAYBOOK.md` Mistake #6):** Seasonal events MUST mint and spend their own temporary `EVENT_TOKEN` so holiday events never cause permanent `FREE_GEMS` / `GOLD` hyperinflation.
- **Transparent Real Cost (`POLICY_AND_ETHICS.md` line 7):** Where an in-game paid currency sits between Robux and an item, show clear pricing and avoid awkward leftover bundle traps.

---

## 3. Structured Gaps to Fill

### 3.1 Master Currency & Material Matrix *(TBD)*
| Currency ID | Buyable w/ Robux? | Sources (Faucets) | Sinks | Soft Cap / Anti-Inflation Valve |
|---|---|---|---|---|
| `GOLD` | No *(Recommended)* | Story, Waves, Quests, Gear Salvage | Leveling, Awakening, Gear Upgrade, AH Listing/Tax | High-tier gear upgrading + cosmetic gold shop (`TBD`) |
| `FREE_GEMS` | **No** (if Option A) | First-clears, Daily/Weekly Quests, Achievements, Arena Seasons, Codes | Summon Banners (1x/10x), Minor QoL | Banner rotation + Pity Exchange |
| `PAID_GEMS` *(Only if Option B)* | Yes | Robux Packs, Bundles | Direct Shelf, Skins, Unrestricted Banners | Direct SKU pricing |
| `UNIT_XP` | Indirect / 2x Boost | Story, Waves, Quests | Unit Leveling (Lv. 1–60) | Raising multiple chase-team builds |
| `AWAKEN_MAT` | No / Direct Shelf `TBD` | Duplicate units, Boss Waves, Weekly Quests | Unit Awakening tiers | Full roster awakening |
| `GEAR_ORE` | **No** (if Reforge is random!) | Gear Salvage, Infinite Waves, Quests | Gear Upgrading & Reforging | Endgame substat optimization |
| `EVENT_TOKEN` | Optional fixed event packs | Seasonal Event Stages/Quests | Fixed Event Shop (expires/converts to small Gold after event) | Automatic post-event sunset |

### 3.2 F2P Income & Spending Simulation (Day 1 / Week 1 / Month 1) *(TBD)*
Fill the target F2P budget to ensure Session 1 feels exciting and Week 1 hits meaningful milestones:

| Horizon | Target `FREE_GEMS` Earned | Equivalent Pulls | Target `GOLD` / `UNIT_XP` | Expected Team Milestone |
|---|---|---|---|---|
| **Session 1 (15 min)** | `TBD` | `TBD (e.g., 10–15 pulls)` | `TBD` | 4-unit chain team Lv. 10+, Ch. 1 mid-boss |
| **Day 1 (Total)** | `TBD` | `TBD` | `TBD` | Ch. 1 cleared, Infinite Waves unlocked |
| **Week 1 (Daily Play)** | `TBD` | `TBD (e.g., 40–50 pulls)` | `TBD` | 1st Legendary pity hit! Ch. 2 cleared, basic geared team |
| **Month 1 (Steady)** | `TBD` | `TBD (e.g., 100–120 pulls)` | `TBD` | 1st Mythic pity hit! Competitive Async PvP team |

### 3.3 Paid Accelerator & VIP Impact Bounds *(TBD)*
- [ ] Model **VIP (+20% Gold/XP + daily gems)** and **2x Drops Pass** side-by-side against F2P so:
  - Paid perks feel genuinely rewarding (never nerfed later!).
  - Normal F2P curve is balanced for **non-boosted players** (`MECHANICS_CATALOG.md` #3: log boosted and normal earnings separately so economy never silently shifts against F2P!).

### 3.4 Promo Codes & Compensation Guidelines *(TBD)*
- [ ] Cap free promo-code gem payouts so milestone/launch codes generate social hype without breaking the monthly pull budget.

---

## 4. Cross-Plan Interfaces

- **Consumes from `progression-gear-pets.md`:** Upgrade cost curves (Gold, XP, Ore, Shards).
- **Consumes from `quests-and-onboarding.md` & `modes-and-social.md`:** Every reward faucet trigger.
- **Outputs to `summon-and-acquisition.md`:** Exact cost per 1x/10x pull and pity targets.
- **Outputs to `persistence-and-commerce-infra.md`:** Server currency ledger functions, overflow/negative-balance guards, and separate `normal_earned` vs. `boosted_earned` analytics tags.

---

## 5. Open Questions

- [ ] Can we avoid a second `PAID_GEMS` currency completely in Phase 2–3 (selling Skins, Bundles, Direct Unlocks, VIP, and Boosts directly in **Robux**, while `FREE_GEMS` stay 100% earnable)? *(Playbook Step 2 & `MECHANICS_CATALOG.md` #6 explicitly recommend **direct Robux prices** for new games—clearest for young audiences, zero EU leftover-currency friction, and cleanest loot-box separation!)*
- [ ] What is the exact gem cost of 1 pull (e.g., `100` or `150` or `200` Gems — clean mental math like `100 Gems = 1 pull, 1,000 Gems = 10 pulls` is easiest for players)?

---

## 6. Planning Definition of Done

- [ ] Master Currency Matrix finalized with strict compliance walls verified.
- [ ] Day 1 / Week 1 / Month 1 F2P vs. Boosted economy table balanced in a companion sheet or markdown tables.
- [ ] Promo code & Event Currency isolation rules locked.
- [ ] Zero unbounded faucets or missing endgame sinks identified.
