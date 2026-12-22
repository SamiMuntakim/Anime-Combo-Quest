# Sub-Plan: Shop Catalog, Pricing Ladder & Placement

> **Status:** Skeleton v0.1 · **Planning Wave:** Wave 2B  
> **Parent:** [03-menus-and-shop/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [progression-gear-pets.md](../01-gameplay/progression-gear-pets.md), [currency-and-sinks.md](../04-economy-and-liveops/currency-and-sinks.md), [character-design-batching.md](../02-visuals-and-audio/character-design-batching.md), [summon-and-acquisition.md](./summon-and-acquisition.md)  
> **Feeds Into:** [social-commerce-and-live-offers.md](./social-commerce-and-live-offers.md), [menu-architecture-and-flows.md](./menu-architecture-and-flows.md), [persistence-and-commerce-infra.md](../05-technical-architecture/persistence-and-commerce-infra.md)

---

## 1. Purpose & Scope

**Owns:** The complete **SKU Catalog** (every Game Pass and Developer Product), **Pass vs. Product classification**, **4-step Price Ladder**, **phased launch lineup** (3-item Public Test → Full Launch Shop), **Pass Free Trial rules**, and **Shop tab / placement layout**.  
**Does NOT own:** Gift workflows, Bundles, Whole-Server Treats, Rotating Shop schedule, or Season Pass tracks ([social-commerce-and-live-offers.md](./social-commerce-and-live-offers.md)).

---

## 2. Locked Foundations (from `PLAYBOOK.md`, `PLATFORM_TOOLS.md`, `CASE_STUDIES.md`)

- **Pass Rules:**
  - Keep permanent passes to **~5–7 total** (priced **99–799 R** so Roblox qualifies them for Promoted Passes!).
  - **NEVER save pass benefits permanently into ProfileStore** (because Dec 2026 Pass Free Trials grant 1-session temporary access — always check live via `GetPassOwnershipAsync()`!).
  - Do NOT turn repeatable boosts, skins, or bundles into Passes (`YOUTUBE_ADDENDUM.md`: products earn ~70–88% of revenue!).
- **4-Step Price Ladder (`MECHANICS_CATALOG.md` #19):**
  - Step 1 (Pocket entry): `25–49 R`
  - Step 2 (Core value): `99–199 R`
  - Step 3 (Showpiece / main pass): `299–499 R`
  - Step 4 (Anchor / fan bundle): `799–1,999 R` (1,999 R is the hard ceiling, PRD D-04)
  - End prices in `9` (71% of passes / 60% of products in top 100); never use a `2 R` item as main seller (Floor Race trap).
- **Live Prices & Regional Pricing:** Turn Regional Pricing ON; **never hard-code Robux numbers in UI**—always read live price via MarketplaceService so Plus 10–20% discounts and regional prices render accurately.
- **Roblox Discovery Integration:** Every SKU has custom pixel icon + plain name + exact duration/benefit description; **Roblox Native Shop Icon** switched ON.
- **What We Explicitly NEVER Sell:**
  - Stats or PvP wins (paid summons can still give strong units sooner, PRD D-04)
  - 1x/2x battle speed, Auto, and skipping chain/ult animations in battle (all free)
  - Stacked Luck passes (`MECHANICS_CATALOG.md` #8)
  - Missed-day streak repair (`POLICY_AND_ETHICS.md` line 8)
  - Conflict/steal/nuke items (`POLICY_AND_ETHICS.md` line 4)

---

## 3. Structured Gaps to Fill

### 3.1 Phase 2 Public Test Lineup (3 SKUs Only — `PLAYBOOK.md` Step 3) *(TBD)*
| # | SKU Name | Type | Draft Price (R) | Exact Contents | Placement |
|---|---|---|---|---|---|
| 1 | **Starter Combo Pack** (1/account) | Dev Product | `49–99 R` | Starter resources + 1 exclusive launch Recolor Skin (NO random items!) | Quiet badge after 1st win + Shop |
| 2 | **Combo Finisher Sound / Recolor** | Dev Product | `35 R` | 1 clean pocket-money cosmetic (custom finisher SFX or starter unit colorway) | Shop + Unit Inspector / Settings |
| 3 | **5-Battle 2x Loot Helper** | Dev Product | `29–49 R` | Next 5 PvE battles grant 2x Gold/XP/Gear drops (counts by battle, never ticks in lobby!) | Shop + Stage Prep screen |

### 3.2 Full Launch Shop — Permanent Passes (Target 5–6 Passes, 99–799 R) *(TBD)*
*(Matches APL's shelf, PRD §7.1. Check prices in APL's own shop before setting them.)*

| SKU ID | Pass Name | Draft Price (R) | Permanent Perk | Free Trial Safe? | Gift Product? |
|---|---|---|---|---|---|
| `PASS_3X_SPEED` | **3x Battle Speed** *(1x/2x FREE!)* | `149 R` | Unlocks 3x PvE playback speed (normal speed in future real-time PvP) | Yes (live check) | Yes (`149 R`) |
| `PASS_BIGGER_BAG` | **Expanded Gear Bag** | `149 R` | `+250` gear storage slots | Check carefully! (Don't let trial permanently expand bag!) | Yes (`149 R`) |
| `PASS_VIP` | **VIP Pass** | `199 R` | Gold VIP Hub/Chat tag, VIP Overlook, `+25%` gems from playing, daily gems (restricted players get a gem-free version) | Careful on daily claim during trial | Yes (`199 R`) |
| `PASS_2X_DROPS` | **2x PvE Gear & Material Drops** | `399 R` | Double PvE gear/material drop rate (PvE only; no effect on summons) | Yes (live check) | Yes (`399 R`) |
| `PASS_SKIP_SUMMON` | **Skip Summon Animation** | `99 R` | Skips summon animations; Mythic cutscenes still play | Yes (live check) | Yes (`99 R`) |
| `PASS_PET_BAG` | **Expanded Pet Storage** *(Update 1)* | `149 R` | `+100` pet slots | Disable free trial if bag size | Yes (`149 R`) |
| *(Optional)* | **Auto-Repeat Infinite Waves**? | `TBD` | Evaluate fairness vs. making Auto-Repeat free! | — | — |

### 3.3 Full Launch Shop — Developer Products (Repeatable Revenue Engine) *(TBD)*
Fill exact SKU tables across each fair category:
- [ ] **Cosmetic Skins & FX (Primary Repeatable Pillar):**
  - Small Cosmetics (`35–49 R`): Recolor editions, Combo-Finisher SFX, Hub Trail/Aura.
  - Medium Skins (`149–249 R`): Full themed unit skins (starter/Epic/Legendary units).
  - Showpiece Skins (`399–499 R`): Animated aura + custom VFX tint + custom ult cut-in frame.
- [ ] **Per-Battle / Session Helpers (Repeatable, Never Ticking in Lobby!):**
  - Next 5 / 15 PvE battles 2x XP or 2x Drops (`29 R` / `79 R` — *Practical Basketball* style!).
  - Offline / Idle Bonus Collector? (Only if idle chest exists; e.g., `19–39 R` double collect.)
  - Endless / Boss Rush Revive (`49 R`, max 3/run, calm ≥15s prompt).
- [ ] **Escalating Extra Loadout / Roster Slots (APL Pattern):**
  - `+1 Team Preset` or `+50 Unit/Gear Slots`: escalating steps (`99 R` → `199 R` → `349 R`).
- [ ] **Direct Unit Purchases (Required for restricted players, PRD D-02):**
  - Deterministic fixed prices (with free earnable path shown side-by-side on the card!).
- [ ] **Paid Gem Packs (PRD D-02):** `79 / 199 / 399 / 999 R`, double on first purchase. Not sold to restricted players.
  - Verify bigger packs ALWAYS give *better* value per Robux (never *Blade Ball*'s inverted bulk math!).

### 3.4 Spend Ceiling & Anti-Regret Safeguards *(TBD)*
- [ ] Define optional per-session repeatable spend ceiling / confirmation prompt (`POLICY_AND_ETHICS.md` line 10).
- [ ] Confirm refund rollback behavior for every Dev Product (handled by webhook in `persistence-and-commerce-infra.md`).

---

## 4. Cross-Plan Interfaces

- **Consumes from `summon-and-acquisition.md`:** Direct-Shelf SKU rules & PolicyService compliance flags.
- **Consumes from `character-design-batching.md` & `ui-kit-and-audio.md`:** Skin tier list, SFX pack list, and store thumbnail asset IDs.
- **Outputs to `social-commerce-and-live-offers.md`:** Base SKUs eligible for Gift copies, Bundles, and Rotating Shop slots.
- **Outputs to `persistence-and-commerce-infra.md`:** Complete `ProductDef` manifest (Roblox IDs, Pass vs. Product, Trial eligibility, Refund rollback rules).

---

## 5. Open Questions

- [x] `PASS_3X_SPEED` unlocks 3x; 1x and 2x are free (PRD D-04).
- [ ] Which Passes should enable Roblox **Free Trials** (Dec 2026 feature: +4% spend/buyers), and which MUST keep Free Trials OFF (e.g., storage bag expansion where reverting storage is messy)?
- [ ] Exact price of our Starter Pack (`49 R` per Playbook vs. `99 R` per APL)? *(Recommend `49 R` during Public Test to maximize first-purchase conversion!)*

---

## 6. Planning Definition of Done

- [ ] Every Phase 2 (3-SKU) and Phase 3 (Full Shop) item listed with SKU ID, Type, Price Step, Exact Grants, Trial Flag, Gift Flag, and Refund Behavior.
- [ ] Zero passes exist for items that could reasonably sell more than once.
- [ ] All prices sit cleanly across all 4 ladder steps (`25–49`, `99–199`, `299–499`, `799–1,999`) with honest bulk scaling.
- [ ] Cross-checked against `currency-and-sinks.md` and `compliance-and-risk.md`.
