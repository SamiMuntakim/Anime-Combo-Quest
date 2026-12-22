# Domain 03: Menus, Navigation & Monetization Shop — Overview

> **Status:** Built, not yet run in Studio. The code decides where it differs from this page; how the parts fit is in [meta-architecture.md](../05-technical-architecture/meta-architecture.md).  
> **Parent:** [PRD.md](../PRD.md) · **Shared Contracts:** [CONTRACTS.md](../CONTRACTS.md)  
> **Research Basis:** `PLAYBOOK.md`, `MECHANICS_CATALOG.md`, `POLICY_AND_ETHICS.md`, `CASE_STUDIES.md` (*Anime Pixel Legends*, *RIVALS*, *Dandy's World*, *Tower Defense Simulator*)

---

## 1. Domain Charter

Own the **complete non-combat UI/menu experience AND the entire monetization storefront**—making every menu effortless on phones (≤ 3 taps from intent to action) and building a fair, high-converting, Roblox-compliant shop that turns strong retention into sustainable ARPDAU (`2–5 R` healthy, `10+ R` scale).

### Inherited Monetization & Ethics Non-Negotiables
1. **Products over Passes (`PLAYBOOK.md` & `YOUTUBE_ADDENDUM.md`):** Keep Passes to ~5–7 genuinely permanent perks (priced `99–799 R` so Roblox promotes them). Make everything repeatable, giftable, or cosmetic-edition a **Developer Product**.
2. **Four-Step Price Ladder:** `25–49 R` → `99–199 R` → `299–499 R` → `799–1,999 R` (1,999 R is the hard ceiling, PRD D-04).
3. **Gifts on Core SKUs (84/100 top earners & APL):** Every core pass, skin, and bundle gets a separate gift Developer Product with ownership check, `GetUsersPriceLevelsAsync` region check, and receiver opt-out toggle.
4. **Zero Regret / Policy-Clean UX (`POLICY_AND_ETHICS.md`):**
   - **No pop-ups on join or defeat.**
   - **No pushy wording to minors** ("View Item" / "See Price", never "Last Chance!" or fake restarting countdowns).
   - **Live prices only** (fetched via Roblox API at runtime so Plus 10–20% discounts & Regional Pricing show accurately).
   - **Every item has a clear custom picture, plain name, and exact contents description**, and **Roblox's built-in Shop icon is switched ON**.
   - **Paid Random Items strictly gated** by `PolicyService` with live 100% odds AND a **Direct-Purchase / Deterministic Shelf** for restricted regions (Australia, UK <18, Brazil <18/unverified, Belgium/Netherlands).
   - **Never sell PvP wins or invent pain to sell the cure** (1x/2x battle speed and in-battle animation skip stay free; 3x speed and summon skip are paid, PRD D-04).

---

## 2. Phased Shop Rollout (Synced to `PRD.md` §5)

| Rollout Phase | Gate | What's Live in the Shop |
|---|---|---|
| **Phase 1 (Prototype)** | None | **Nothing on sale** (receipt, refund, PolicyService & gift infra tested end-to-end) |
| **Phase 2 (Public Test)** | Playtest loop fun | **3 SKUs only** (flag `SHOP_CORE`): Starter Bundle `99 R`, Fanfare Finish sound `35 R`, Training Helper x5 `29 R` |
| **Phase 3 (Full Launch Shop)** | `D1 ≥ 8%`, `Session ≥ 8–10m` | Everything else, behind its own flag: `SHOP_EXPANDED` (passes, bundles, skins, revive), `PAID_SUMMON` (Paid Gems), `DIRECT_UNLOCK` (units), `GIFTS`, `SERVER_CELEBRATION`, `ROTATING_SHOP` |
| **Phase 4 (Seasons)** | `D7 ≥ 3%`, weekly cadence | Monthly Season Pass (`299 R`, flag `SEASON_PASS`) + Seasonal Skin Sets |
| **Phase 5 (Scale)** | `ARPDAU ≥ 4 R` | Private Servers, Membership / Plus prompts, Earnings-based Roblox Ads |

---

## 3. Sub-Plan Tree

| Sub-Plan | Planning Wave | Owns | Depends On | Feeds Into | Status |
|---|---|---|---|---|---|
| [menu-architecture-and-flows.md](./menu-architecture-and-flows.md) | Wave 2C | Complete screen graph, Hub HUD, Team Builder UX (chase-link highlighter!), Inventory/Gear/Pet menus, 3-tap phone rule | `01-gameplay/*`, `shop-catalog-and-pricing` | `ui-kit-and-audio`, `analytics-and-growth` | `Skeleton` |
| [summon-and-acquisition.md](./summon-and-acquisition.md) | Wave 2B | Banners, rates, pity counter, live 100% odds UI, `PolicyService` branching, Direct-Purchase Shelf for restricted regions | `roster-and-kits`, `currency-and-sinks` | `shop-catalog-and-pricing`, `compliance-and-risk`, `persistence-and-commerce-infra` | `Skeleton` |
| [shop-catalog-and-pricing.md](./shop-catalog-and-pricing.md) | Wave 2B | Full SKU matrix (Passes vs. Dev Products), 4-step price ladder, contextual placement (+ sign, Hub walk-path, Roblox Shop icon), Free Trials | `progression-gear-pets`, `currency-and-sinks`, `character-design-batching` | `social-commerce-and-live-offers`, `persistence-and-commerce-infra`, `compliance-and-risk` | Built |
| [social-commerce-and-live-offers.md](./social-commerce-and-live-offers.md) | Wave 2B / 2C | Gift flow, All-Pass / Skin Bundles, VIP perks, Whole-Server treats, Rotating Skin Shop, Season Pass, Rewarded Video (13+ only) | `shop-catalog-and-pricing`, `modes-and-social`, `retention-and-events` | `environments-and-hub`, `persistence-and-commerce-infra`, `analytics-and-growth` | Built |

---

## 4. Domain-Level Open Decisions

- [x] **PRD D-02** locked: the APL model.
- [x] Pass list: `VIP`, `2x Drops`, `3x Speed`, `Bigger Gear Bag`, `Skip Summon Animation`, plus `Pet Storage` in Update 1.
- [ ] Rewarded Video is not built. Confirm whether it (13+ only, capped 3–4/day, fixed non-required reward like cosmetic try-on or free daily gem bonus) comes in Phase 3 or later.

---

## 5. Domain Planning Gate (Ready for Implementation)
- [ ] Every screen passes the **≤ 3 taps on a phone** test.
- [x] Every SKU has a complete `ProductDef` in `Data/Products.luau`: type, price to set, exact contents, gift version, flag, gem-free version. `tests/content/products` checks them.
- [ ] Shop passes 100% of `POLICY_AND_ETHICS.md` §8 Pre-Launch Compliance Check.
