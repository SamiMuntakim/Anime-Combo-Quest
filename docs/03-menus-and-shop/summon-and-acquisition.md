# Sub-Plan: Summon System & Compliant Acquisition

> **Status:** Skeleton v0.1 · **Planning Wave:** Wave 2B  
> **Parent:** [03-menus-and-shop/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [PRD.md](../PRD.md) (Decision D-02!), [roster-and-kits.md](../01-gameplay/roster-and-kits.md), [currency-and-sinks.md](../04-economy-and-liveops/currency-and-sinks.md)  
> **Feeds Into:** [shop-catalog-and-pricing.md](./shop-catalog-and-pricing.md), [compliance-and-risk.md](../06-production-and-launch/compliance-and-risk.md), [persistence-and-commerce-infra.md](../05-technical-architecture/persistence-and-commerce-infra.md)

---

## 1. Purpose & Scope

**Owns:** How players acquire units—Standard & Featured Banners, pull costs (1x / 10x), exact rarity odds & pity mechanics, live odds disclosure UI, duplicate conversion, AND the **mandatory Roblox Paid-Random-Item compliance path** (Direct-Purchase / Deterministic Shelf for restricted players in Australia, UK <18, Brazil <18/unverified, Belgium, Netherlands).  
**Does NOT own:** Non-unit Shop passes/skins ([shop-catalog-and-pricing.md](./shop-catalog-and-pricing.md)) or combat unit kits ([roster-and-kits.md](../01-gameplay/roster-and-kits.md)).

---

## 2. Locked Foundations (from `POLICY_AND_ETHICS.md` §3 & `GAME_DESIGN.md` §6.2)

- **Hard Legal/Platform Rule (`POLICY_AND_ETHICS.md` §3):**
  - **Paid Random Item Definition:** Anything bought with Robux *OR with a currency that can be bought with Robux* whose result is random (banners, rate-ups, pity counters, luck boosts, random refreshes, bundles containing even 1 random item).
  - **Free-Only Exemption:** A banner/chest that can **ONLY** be earned and opened by playing (zero Robux path into that currency) is **NOT** a paid random item!
  - **Mandatory Requirements if Paid Random Items Exist:**
    1. Live odds shown before purchase for every outcome, summing to **exact 100.00%** (dynamically updating when pity triggers or ownership changes).
    2. **No empty result** (duplicates raise the unit's grade, then become a tradable copy or Gold, see [CONTRACTS.md](../CONTRACTS.md) §2.1).
    3. Server calls `PolicyService:GetPolicyInfoForPlayerAsync()` on join (`pcall`, safe-default = restricted on error!) and enforces `ArePaidRandomItemsRestricted` **on the server** (not just hidden in UI!).
    4. Declare paid random items accurately in the Roblox Maturity Questionnaire (if declared without implementing the check, the game disappears in restricted countries; note Australia IARC ratings from Feb 2027 push paid chance to M!).
- **Paid Summon-Skip (PRD D-04, copied from APL):** Skipping summon animations is a 99 R pass. Mythic cutscenes still play. Keep the normal reveal short so it isn't a chore without the pass.
- **Server-First Roll (`MECHANICS_CATALOG.md` #7):** The server rolls, saves the unit/pity to ProfileStore, and THEN sends the reveal animation to the client (disconnecting mid-animation never loses a pull).

---

## 3. Structured Gaps to Fill

### 3.1 Acquisition Model *(Locked 2026-12-22, PRD D-02)*
Copies Anime Pixel Legends:
- **Normal banners** cost `FREE_GEMS`: earned by playing, and also included in Robux bundles and VIP.
- **Paid 10x summon** costs `PAID_GEMS`, which are only sold for Robux. Better odds than normal banners (APL: 1% Mythic, 20% Legendary).
- **All banners count as paid random items**, because Gems come in Robux bundles. Every banner shows full odds.
- **Restricted players** (`ArePaidRandomItemsRestricted == true`) can't buy `PAID_GEMS` or the paid 10x. Their bundles and VIP contain no gems, gifts containing gems are refused, and they can buy units directly at fixed prices (§3.3). They can still summon with earned Gems.

### 3.2 Banner Structure, Odds & Pity Table *(TBD)*
| Rarity | Base Pull Rate | Pity Guarantee | Duplicate Yield |
|---|---|---|---|
| `RARE` | `TBD%` (e.g., 70%) | — | Grade +1, up to +5, then `TBD` Gold |
| `EPIC` | `TBD%` (e.g., 23%) | Guaranteed ≥1 Epic per 10-pull (`TBD`) | Grade +1, up to +5, then `TBD` Gold |
| `LEGENDARY` | `TBD%` (e.g., 6%) | Guaranteed at `N` pulls (`TBD`, e.g., 40–50) | Grade +1, up to +5, then a tradable copy |
| `MYTHIC` | `TBD%` (e.g., 1%) | Hard pity at `N` pulls (`TBD`, e.g., 100–120); carries across featured banners? | Grade +1, up to +5, then a tradable copy |
| **Total** | **100.00%** | Live counter always visible on banner | Never empty! |

- [ ] **Standard Banner vs. Featured Rate-Up Banner:** Rotation cadence (e.g., biweekly featured Mythic + 2 Legendaries), 50/50 vs. 100% featured pity rule.
- [ ] **First-Session Starter Summon:** Guaranteed helpful chain-enabler on first 10-pull so new players immediately feel powerful (clearly labeled as fixed starter gift, not fake random odds!).

### 3.3 Direct-Purchase / Deterministic Shelf Spec *(TBD)*
*(For restricted players; whether everyone else can use it too is open.)*
- [ ] Exact pricing table for `RARE`, `EPIC`, `LEGENDARY`, `MYTHIC` units (show both free earnable route AND direct Robux early-unlock option on the same card per `MECHANICS_CATALOG.md` #22!).
- [ ] Rotating direct featured unit shelf (honest schedule, zero fake scarcity timers).
- [ ] Universal Pity Exchange Shop (earn 1 Token per free pull → deterministically buy ANY featured unit after `N` pulls, eliminating bad-luck despair!).

### 3.4 Summon Presentation & Social Hype *(TBD)*
- [ ] 1x and 10x reveal flow (snappy <3 seconds; **Skip toggle** on screen for pass owners).
- [ ] Server-wide Hub announcement banner + Summon Altar VFX burst when any player pulls a `LEGENDARY` or `MYTHIC` (huge social proof!).

---

## 4. Cross-Plan Interfaces

- **Consumes from `roster-and-kits.md`:** Complete launch unit pool by rarity + featured banner schedule.
- **Consumes from `currency-and-sinks.md`:** Pull cost (`FREE_GEMS` per 1x/10x) vs. weekly free-gem income so F2P players hit pity at a satisfying cadence.
- **Outputs to `persistence-and-commerce-infra.md`:** Server-side RNG roll, atomic ProfileStore save, pity counter schema, and `PolicyService` server gate.
- **Outputs to `compliance-and-risk.md`:** Exact live-odds formula + Player Emulator test cases for AU, UK (<18), BR (<18), BE, NL.

---

## 5. Open Questions

- [x] **PRD D-02:** the APL model (Option B). See §3.1.
- [ ] Should Featured Banner pity carry over to the next Featured Banner? *(Strongly recommended: huge player goodwill and zero buyer regret!)*
- [ ] Should we include a free daily single pull (or ad-free daily login pull) to bring players back to the Summon Altar every day?

---

## 6. Planning Definition of Done

- [x] Summon model locked (§3.1).
- [ ] Exact rarity rates (summing to 100.00%), pity rules, and duplicate conversion tables finalized.
- [ ] Direct-Purchase / Exchange Shelf prices & free routes specified for every rarity tier.
- [ ] Verified in `compliance-and-risk.md` against all 5 restricted markets.
