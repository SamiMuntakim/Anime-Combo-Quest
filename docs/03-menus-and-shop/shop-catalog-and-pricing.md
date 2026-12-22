# Sub-Plan: Shop Catalog, Pricing & Platform Listing Rules

> **Status:** Draft v0.3 (**Active MVP: 3-SKU Public Test (`M3`)** · Expansion Catalog (`M4`) — Aligned with `GAME_DESIGN.md` v0.8 + Astra Review)  
> **Built (2026-12-22), not yet run in Studio.** `Data/Products.luau`, `Domains/Store.luau`, `CommerceService`. Only the three `M3` products are live; the rest is on in Studio. The code decides where it differs from this page.  
> **Parent:** [03-menus-and-shop/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [progression-gear-pets.md](../01-gameplay/progression-gear-pets.md), [currency-and-sinks.md](../04-economy-and-liveops/currency-and-sinks.md), [character-design-batching.md](../02-visuals-and-audio/character-design-batching.md)  
> **Feeds Into:** [social-commerce-and-live-offers.md](./social-commerce-and-live-offers.md), [persistence-and-commerce-infra.md](../05-technical-architecture/persistence-and-commerce-infra.md), [compliance-and-risk.md](../06-production-and-launch/compliance-and-risk.md)

---

## 1. Purpose & Scope

**Authoritative owner** of the live SKU catalog, Pass vs. Developer Product classification, `robloxShopListed` visibility rules, continuous price bands, repeat-spend safeguards, and refund policy mapping.

---

## 2. Public Test Catalog (`M3` — Exactly 3 SKUs!)

*Follows `PLAYBOOK.md` Step 3 + Roblox Pass/Product semantics (Passes for permanent one-time entitlements; Developer Product for repeatable consumables). Cosmetic-only Starter avoids one-time consumable grant bugs during initial live commerce testing!*

| SKU ID | Roblox Type | Band | Base Price | Exact Benefit | Free Trial | Roblox Shop Listed? |
|---|---|---|---:|---|---|---|
| `PASS_STARTER_STYLE` | **Pass** | `BAND_ENTRY` | **`49 R`** | Permanent launch starter unit Recolor Skin + Starter Portrait Frame + Hub Showcase Trail | Off | Yes *(Passes always listed)* |
| `PASS_COMBO_SOUND` | **Pass** | `BAND_ENTRY` | **`35 R`** | Permanent previewable alternate 16-hit finisher sound (personal playback) | Off | Yes *(Passes always listed)* |
| `PRODUCT_XP_5` | **Dev Product** | `BAND_ENTRY` | **`29 R`** | Double base **fixed Training XP** on the next **5 eligible PvE victories** (counted by win; never ticks in lobby; zero random-drop boost!) | N/A | **Yes** *(safe standalone repeatable)* |

*(Commercial reality note: At ~40 R average order value and 1–2% daily conversion, `M3` expects `~0.40–0.80 R` gross ARPDAU—its job is validating commerce stability and buyer willingness before expanding to `M4`!)*

---

## 3. Commercial Validation Expansion Catalog (`M4` — Unlock Only After `M3` Exit Gate!)

| SKU ID | Roblox Type | Band | Base Price | Exact Benefit | Free Trial | Roblox Shop Listed? |
|---|---|---|---:|---|---|---|
| `PASS_PRESETS` | Pass | `BAND_CORE` | **`99 R`** | `+3` additional saved Team Presets (6 total) | Off | Yes |
| `PASS_GEAR_BAG` | Pass | `BAND_CORE` | **`149 R`** | `+250` additional Gear Bag slots (400 total; add only when players hit 150 cap!) | Off | Yes |
| `PASS_VIP` | Pass | `BAND_SHOWPIECE` | **`299 R`** | **Pure cosmetic/social status:** Gold Nameplate, Profile Frame, Hub Aura, Victory Pose (**ZERO daily Gems, ZERO XP/drop boosts!**) | Enable **only after testing** (`GetPassOwnershipAsync`) | Yes |
| `PRODUCT_XP_15` | Dev Product | `BAND_CORE` | **`79 R`** | Double base fixed Training XP on next **15 eligible PvE victories** | N/A | Yes |
| `SKIN_RECOLOR_*` | Permanent Entitlement | `BAND_ENTRY` | **`49 R`** | One clearly chosen unit Recolor | Off | **Unlisted** if unit-ownership-gated |
| `SKIN_EDITION_*` | Permanent Entitlement | `BAND_CORE` | **`199 R`** | One clearly chosen themed Costume + portrait + VFX tint | Off | **Unlisted** if unit-ownership-gated |
| `SKIN_SHOWPIECE_*` | Permanent Entitlement | `BAND_SHOWPIECE` | **`399 R`** | Chosen Costume + Aura + Ult frame + original SFX | Off | **Unlisted** if unit-ownership-gated |
| `BUNDLE_FESTIVAL_*` | One-Time Bundle | `BAND_ANCHOR` | **`799 R`** | 4 themed Editions individually sold for `996 R` (~`19.8%` honest saving; hidden if any item owned) | Off | **Unlisted** *(state-dependent)* |
| `PRODUCT_SERVER_CELEBRATION` | Dev Product | `BAND_ENTRY` | **`49 R`** | Current-server Hub fireworks + fixed `15`-min `1.5x` PvE XP boost (queued up to 45m) | N/A | **Unlisted** *(queue-capped)* |

---

## 4. Platform Listing, Pricing & Anti-Regret Rules

- **Native Roblox Shop Surface Rule:** Passes are always visible on Roblox's native Shop & external pages; Developer Products can be set **unlisted**. Any contextual, gift, ownership-gated, or queue-capped Developer Product MUST be **`robloxShopListed = false`** unless `ProcessReceipt` can fulfill it safely with zero prior custom-UI checkout state!
- **Live Prices & Regional Pricing:** Never hard-code Robux text in UI; always read live price from `MarketplaceService` (handles Plus discounts & Regional Pricing accurately).
- **Hard Single-SKU Ceiling:** **`1,299 R`** (continuous positioning bands in [CONTRACTS.md](../CONTRACTS.md) §3).
- **Session Repeat-Spend Safeguard (`POLICY_AND_ETHICS.md` line 10):** Show an extra clear confirmation step at **`299 R`** of prompted repeat purchases within one session, and stop prompting repeat purchases at **`999 R`** per session *(note: cannot block independent purchases on native Roblox pages)*.
- **Explicitly Removed from Launch Plan (Zero Ambiguity):**
  - **No Paid `3x` Battle Speed** (1x/2x/0.4s summary stay free; add 3x free later if wanted).
  - **No Paid `2x` Random Drops** (leaks paid money into random gear drops—replaced by deterministic XP helpers!).
  - **No Paid Revives, Paid Arena Tickets, Paid Currency Packs (`PAID_GEMS`), Offline Earnings Chest, Pet Bag, Escalating Slot Products, or All-Pass Bundle.**
- **Refund Policy (`persistence-and-commerce-infra.md` §28.3):** Every SKU declares exact reversal behavior (disable pass/cosmetic entitlement, put excess bag/presets read-only without deleting items, remove unused XP-helper wins—never confiscate unrelated earned property!).

---

## 5. Planning Definition of Done (`M3` Exit)
- [ ] All 3 `M3` SKUs configured in `Data/Products.luau` with custom icons, plain descriptions, live price fetches, and refund handlers.
- [ ] Confirmed zero paid path into `FREE_GEMS`, Gear Drops, or randomized outcomes.
- [ ] Confirmed every state-dependent future Dev Product is marked `robloxShopListed = false`.
