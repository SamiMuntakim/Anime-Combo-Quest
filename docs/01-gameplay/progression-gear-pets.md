# Sub-Plan: Progression, Gear & Pets

> **Status:** Skeleton v0.1 · **Planning Wave:** Wave 2A  
> **Parent:** [01-gameplay/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [combat-system.md](./combat-system.md), [roster-and-kits.md](./roster-and-kits.md)  
> **Feeds Into:** [currency-and-sinks.md](../04-economy-and-liveops/currency-and-sinks.md), [shop-catalog-and-pricing.md](../03-menus-and-shop/shop-catalog-and-pricing.md), [menu-architecture-and-flows.md](../03-menus-and-shop/menu-architecture-and-flows.md)

---

## 1. Purpose & Scope

**Owns:** Every vertical and horizontal power-progression lever outside raw unit acquisition—unit leveling, awakening, gear (slots, rarities, substats, upgrading, reforging), pets (Update 1), team power calculation, and the progression difficulty curve across Story and Infinite Waves.  
**Does NOT own:** Currency faucet/sink balancing spreadsheet ([currency-and-sinks.md](../04-economy-and-liveops/currency-and-sinks.md)) or Auction House trading mechanics ([auction-house-and-trading.md](../04-economy-and-liveops/auction-house-and-trading.md)).

---

## 2. Locked Foundations

- **Leveling:** Consumes XP items (`UNIT_XP`) + Gold (`GOLD`) to raise base stats smoothly.
- **Awakening:** Upgrades a unit's `Passive` and/or `Ult` without breaking the 5-part kit structure.
- **Gear Stats (NO Speed!):** `HP`, `ATK`, `DEF`, `CRIT_RATE`, `CRIT_DMG` (the 5 canonical stats; no status chance/resist exists). Tradeable on the Auction House later (so every gear instance needs a unique immutable server UUID from day 1!).
- **Pets (Update 1):** Do NOT take one of the 4 combat slots. Each pet provides **1 team-wide passive** + **1 battle-start effect** (e.g., apply status, team shield). Also visible following the player in the Social Hub!
- **Policy Guardrail (from `POLICY_AND_ETHICS.md` §3):** **Upgrades that can fail** and **random stat rerolls bought with Robux (or Robux-buyable currency)** count as **Paid Random Items**! Gear upgrading MUST NOT fail for paid currency, and Gear Reforging must use **free earnable ore only** (or deterministic stat selection) to stay clean!
- **Storage Fair-Limit Rule (from `MECHANICS_CATALOG.md` #21):** Extra Gear/Pet/Unit storage slots are strong, fair sellers (APL sells +250 gear bag / +100 pet bag at 149 R, +1 team/roster slots escalating 99/199/349/499), **provided the free base limit is generous and never punishes early play**.

---

## 3. Structured Gaps to Fill

### 3.1 Unit Leveling & Stat Scaling Curve *(TBD)*
- [ ] Level cap (e.g., Lv. 1–60 at launch; expandable later).
- [ ] Stat scaling formula per level by Role archetype (`TANK`, `DPS`, `SUPPORT`, `HEALER`) and Rarity multiplier.
- [ ] XP & Gold cost curve per level (fast Lv. 1–20 during Session 1 so upgrades feel juicy!).
- [ ] Quick-level UX ("Level +1 / +5 / Max").

### 3.2 Awakening System *(TBD)*
- [ ] Number of Awakening tiers (e.g., `0 → 1 → 2 → 3` or `★1 → ★5`).
- [ ] Exact unlock materials (duplicates/shards + farmable elemental essence so free players can awaken any owned unit over time).
- [ ] Power & visual payoff per tier (stat bump, Passive/Ult upgrade, unit card frame upgrade, Hub aura).

### 3.3 Gear System (MVP Basic → Full) *(TBD)*
- [ ] **Slot Count per Unit:** Decide (`2 slots` like APL: e.g., Weapon + Charm/Relic, OR `4 slots`). *Recommendation: start with 2 clean slots for phone readability & low menu friction.*
- [ ] **Gear Rarities & Main/Substats:** Define fixed main stat per slot + 1–3 substats from the 7 legal stats.
- [ ] **Set Bonuses? (Optional):** Decide whether 2-piece sets exist (e.g., `+15% DEF`, `+15% Crit Rate`) to add team-building counter-play for Async PvP.
- [ ] **Upgrading & Reforging:** Deterministic upgrade levels (+0 to +10, 100% success rate, no failure frustration) + free-ore Reforge rules (explicitly isolated from Robux so it never triggers paid-random-item laws).
- [ ] **Salvage / Auto-Sell:** Converting spare low-rarity gear into upgrade ore/gold; free bag size (e.g., 150–250 slots) vs. paid expansion.

### 3.4 Pets System *(Update 1 Spec Stub)*
- [ ] Pet acquisition routes (earnable boss/wave drops, deterministic craft/hatch, or compliant shelf—NO paid random eggs for restricted regions!).
- [ ] Launch pool of 6–10 Pets with balanced Team Passive + Battle-Start Effect (must NOT break opening-turn 30–40% HP damage cap!).
- [ ] Pet leveling / fusion rules + Hub follower display rules.

### 3.5 Power Curve & Stage Difficulty Alignment *(TBD)*
- [ ] Target Team Power bands for Story Chapters 1–3, Infinite Wave milestones (Wave 10, 25, 50, 100), and Async PvP tiers.
- [ ] Confirm that **good chase-chain team-building beats ~15–25% raw stat deficit** so strategy matters more than mindless grinding!

---

## 4. Cross-Plan Interfaces

- **Consumes from `combat-system.md`:** Stat definitions & balance envelopes.
- **Outputs to `currency-and-sinks.md`:** Exact Gold, XP, Awakening, and Ore consumption curves from Lv. 1 to endgame.
- **Outputs to `shop-catalog-and-pricing.md`:** Storage slot limits/expansions, 2x Drop/XP passes, and material bundles (only fair non-random items).
- **Outputs to `persistence-and-commerce-infra.md`:** Unique gear/pet instance IDs (ready for future Auction House) + inventory caps.

---

## 5. Open Questions

- [ ] 2 gear slots vs. 4 gear slots? (2 slots keeps UI tiny on mobile and matches APL.)
- [ ] Can players freely swap gear between units at 0 cost? *(Strongly recommended: free unequip encourages team experimentation around chase chains!)*
- [ ] Should Awakening require *only* unit-specific dupes, or allow universal farmable shards so F2P players can max a Mythic over weeks? *(Universal shards = huge retention driver and anti-P2W win.)*

---

## 6. Planning Definition of Done

- [ ] Leveling, Awakening, and Gear tables filled with concrete bands and zero paid-random-item violations.
- [ ] Free vs. expanded inventory limits defined and verified fair.
- [ ] Gear instance schema aligned with `CONTRACTS.md` and future Auction House anti-dupe requirements.
- [ ] Pet Battle-Start effects verified not to break combat turn-1 fairness.
