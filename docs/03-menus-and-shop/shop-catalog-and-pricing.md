# Sub-Plan: Shop Catalog, Pricing Ladder & Placement

> **Status:** Built, not yet run in Studio. `Data/Products.luau`, `Domains/Store.luau`, `Meta/Purchases.luau`, `CommerceService`, `Screens/Shop`. The code decides where it differs from this page.  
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

## 3. The Catalogue

Prices below are what to set on Roblox. Players only ever see the live price.

### 3.1 Public Test: 3 SKUs (flag `SHOP_CORE`, on)
| SKU ID | Name | Type | Price (R) | Exact contents |
|---|---|---|---|---|
| `BUNDLE_STARTER` | **Starter Bundle** (one per account) | Dev Product | `99` | 1,000 Gems, double Training XP on the next 5 wins, Midnight Flash skin, Midnight Frame and Trail |
| `PASS_COMBO_SOUND` | **Fanfare Finish** | Pass | `35` | A fanfare when your combo reaches 16 hits. Only you hear it |
| `PRODUCT_XP_5` | **Training Helper x5** | Dev Product | `29` | Double base Training XP on the next 5 wins. Counts wins, never time |

With only these three the shop is one page without tabs. The Starter Bundle holds normal Gems, not Paid Gems, because the paid summon is still off then.

### 3.2 Passes (flag `SHOP_EXPANDED`)
| SKU ID | Name | Price (R) | What it does |
|---|---|---|---|
| `PASS_VIP` | **VIP** | `199` | +25% Gems from playing, 50 Gems a day, gold nameplate, frame, aura and victory pose |
| `PASS_DOUBLE_DROPS` | **2x Drops** | `399` | Double gear and material drops in PvE. Not summons |
| `PASS_SPEED_3X` | **3x Speed** | `149` | 3x battle speed. 1x and 2x are free |
| `PASS_GEAR_BAG` | **Bigger Gear Bag** | `149` | +250 gear slots |
| `PASS_SKIP_SUMMON` | **Quick Summons** | `99` | Skips summon animations. Mythic scenes still play |
| `PASS_PET_BAG` | **More Pet Room** (flag `PETS`) | `149` | +100 pet slots |

- **Daily VIP Gems** arrive in one inbox letter. Days away add up to a week, so a missed day costs nothing.
- **Free trials** are safe for every pass: a trial gives the perk but no daily Gems, and it never counts as owned. If a bag shrinks again nothing is deleted; new gear waits in the inbox.
- **Skipping summons** is refused by the server without the pass.

### 3.3 Developer Products
**Paid Gem packs** (flag `PAID_SUMMON`, never for restricted players). The first purchase of each size is doubled; the card shows the amount this buyer really gets, and the receipt decides.

| SKU ID | Price (R) | Paid Gems | First time |
|---|---|---|---|
| `PRODUCT_GEMS_79` | `79` | 90 | 180 |
| `PRODUCT_GEMS_199` | `199` | 250 | 500 = one paid 10x |
| `PRODUCT_GEMS_399` | `399` | 550 | 1,100 = two |
| `PRODUCT_GEMS_999` | `999` | 1,500 = three | 3,000 = six |

**Bundles** (one per account; contents and gem-free versions in §3.5):

| SKU ID | Price (R) | Contents |
|---|---|---|
| `BUNDLE_HERO` | `499` | 500 Paid Gems, 1,000 Gems, 2,000 Training XP, double XP for 15 wins, Hero Frame and Trail |
| `BUNDLE_LEGEND` | `1,499` | 2,000 Paid Gems, 3,000 Gems, 6,000 Training XP, 600 Forge Ore, Legend Nameplate, Frame and Aura |

Sets of things also sold one by one are in [social-commerce-and-live-offers.md](./social-commerce-and-live-offers.md) §3.2.

**Skins and looks:**

| Kind | Price (R) | What it is |
|---|---|---|
| `SKIN_RECOLOR_*` | `99` | New colours |
| `SKIN_EDITION_*` | `499` | New colours, a glow and coloured finishing hits |
| `SKIN_SHOWPIECE_*` | `599` | An edition with a matching aura and frame |
| `SOUND_DEEP_BOOM` | `35` | A finisher sound |
| `AURA_FIREFLY`, `AURA_STORM`, `AURA_BLOSSOM_RAIN`, `TRAIL_BUBBLES` | `49` | An aura or a trail |

Every unit with its own art has at least a recolor and an edition. Units on borrowed art (`Data/StandInArt.luau`) get neither skins nor a direct unlock. A skin needs its unit first; the card says so and leads to the summon screen. The exception is the Starter Bundle, whose skin waits for its unit.

**Units at a fixed price** (`UNLOCK_*`): Epic `149`, Legendary `399`, Mythic `799`. Restricted players always have this shelf; everyone else gets it with flag `DIRECT_UNLOCK`. The card shows the free way too. Not offered again once owned; a duplicate from a gift raises the grade like any other.

**Helpers:** `PRODUCT_XP_5` `29`, `PRODUCT_XP_15` `79`, and the revive:
- `PRODUCT_REVIVE` `49`: go on in Infinite Waves from the wave you just lost. At most 3 in one run (`Domains/Revive.luau`).
- It is a quiet button on the result, never a pop-up, and only there if that wave isn't a free start anyway.
- What is bought is a credit. If the purchase arrives late, it waits for the next lost wave.
- Leaving a wave on purpose ends the run. A crash or a lost connection doesn't.

**Not built:** paid team-preset or unit slots, offline collectors, 2x-drop helpers. **Not for sale:** see §2.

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

### 3.4 Safeguards
- **Spending guard, per session:** from `799 R` on the server asks once more before each purchase; at `2,999 R` it stops offering. It can't see purchases on Roblox's own pages.
- **Prices:** none until Roblox answers, and then no buy button either, only "try again".
- **Listing:** passes and plain helpers are listed on Roblox's own shop page. Everything with a condition (one per account, needs a unit, a gift, contains gems) must be **unlisted** there; `listed` in the catalogue says which.
- **Taking something off sale:** `disabledProducts` in the live config, without a release.
- **Refunds:** the full table is in [persistence-and-commerce-infra.md](../05-technical-architecture/persistence-and-commerce-infra.md) §3.2.
- Every offer says exactly what is inside, and that the game can be played without buying anything.
- Players see what they have (passes, helpers, revives, vouchers, Gems owed) in **Profile → OWNED**.

### 3.5 Players barred from paid random items
Gems lead to summons, so Robux may never give these players gems. The server picks the version when it hands the product over, and the card shows that same version.

| Product | Instead of gems |
|---|---|
| Gem packs | Not shown and refused. If one is paid for on Roblox's own page: Gold, Training XP and Forge Ore |
| VIP | +25% **Gold** from playing, and Gold, Training XP and Forge Ore every day |
| Starter Bundle | 10,000 Gold, 2,000 Training XP, 200 Forge Ore; the rest is the same |
| Hero Bundle | 25,000 Gold, 6,500 Training XP, 450 Forge Ore; the rest is the same |
| Legend Bundle | 90,000 Gold, 22,000 Training XP, 2,200 Forge Ore; the rest is the same |

Until Roblox has answered, a player counts as restricted, and a receipt for anything with two versions waits.

---

## 4. Cross-Plan Interfaces

- **Consumes from `summon-and-acquisition.md`:** Direct-Shelf SKU rules & PolicyService compliance flags.
- **Consumes from `character-design-batching.md` & `ui-kit-and-audio.md`:** Skin tier list, SFX pack list, and store thumbnail asset IDs.
- **Outputs to `social-commerce-and-live-offers.md`:** Base SKUs eligible for Gift copies, Bundles, and Rotating Shop slots.
- **Outputs to `persistence-and-commerce-infra.md`:** Complete `ProductDef` manifest (Roblox IDs, Pass vs. Product, Trial eligibility, Refund rollback rules).

---

## 5. Open Questions

- [x] `PASS_SPEED_3X` unlocks 3x; 1x and 2x are free (PRD D-04).
- [ ] Which passes get a Roblox **Free Trial**? The code is safe with all of them (§3.2), so this is only a business choice.
- [x] The Starter Bundle costs `99 R`, like APL's.

---

## 6. Planning Definition of Done

- [x] Every Phase 2 (3-SKU) and Phase 3 (Full Shop) item listed with SKU ID, Type, Price Step, Exact Grants, Trial Flag, Gift Flag, and Refund Behavior.
- [x] Zero passes exist for items that could reasonably sell more than once.
- [x] All prices sit cleanly across all 4 ladder steps (`25–49`, `99–199`, `299–499`, `799–1,999`) with honest bulk scaling.
- [ ] Cross-checked against `currency-and-sinks.md` and `compliance-and-risk.md`.
