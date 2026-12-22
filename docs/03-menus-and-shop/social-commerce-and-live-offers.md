# Sub-Plan: Social Commerce, Bundles, Rotating Shop & Seasons

> **Status:** Deferred Stub v0.3 (**`M4–M5` Conditional Scope — NOT Built for `M3` Public MVP!**)  
> **Built (2026-12-22), not yet run in Studio.** Gifts, bundles, the rotating shop, the server celebration and the season pass exist behind flags that are off for players. The code decides where it differs from this page.  
> **Parent:** [03-menus-and-shop/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [shop-catalog-and-pricing.md](./shop-catalog-and-pricing.md), [modes-and-social.md](../01-gameplay/modes-and-social.md), [retention-and-events.md](../04-economy-and-liveops/retention-and-events.md)  
> **Feeds Into:** [persistence-and-commerce-infra.md](../05-technical-architecture/persistence-and-commerce-infra.md)

---

## 1. Purpose & Scope

**Deferred commercial levers** unlocked strictly in stages *after* `M3` proves core retention & reliable transactions—preserving clean compliance contracts without bloating MVP development.

---

## 2. Gated Post-MVP Feature Blueprints

### 2.1 Cosmetic Gifting (`M4` — After Core Commerce Reliability Proven)
- **Initial Scope:** Separately managed **Edition (`199 R`) and Showpiece (`399 R`) cosmetics ONLY** (exclude boosts, Starter, subscriptions, and permanent Roblox Passes initially to avoid entitlement/refund chaos!). All Gift Dev Products MUST be **`robloxShopListed = false`**.
- **Pre-Prompt & Pre-Claim Checks:** Validate recipient doesn't already own item, recipient hasn't enabled "Refuse Gifts", `PolicyService` allows, and `GetUsersPriceLevelsAsync` permits cross-region gifting (revalidate before claim!).
- **Offline & Already-Owned Handling:** Persist an immutable durable gift delivery record keyed by purchase ID + deliver via ProfileStore **`MessageAsync()`** into a Gift Inbox (leaving mid-checkout never loses a gift!). If the recipient already acquired the item before claim, deliver an **equal-value selectable cosmetic voucher** (disclosed clearly upfront before purchase!).

### 2.2 Honest Bundles (`M4`)
- **No All-Pass Bundle initially** (avoids prorating/native-surface conflicts); hide any bundle if the player already owns a component.
- **Cosmetic Starter Bundle (`99 R`):** Recolor `49 R` + SFX `35 R` + Hub Aura `49 R` = `133 R` separate (~`25.6%` true saving; offer only once all components exist).
- **Festival Skin Bundle (`799 R`):** 4 themed Editions sold separately for `996 R` (~`19.8%` true saving; compute localized savings from live regional prices!).

### 2.3 Current-Server Celebration Boost (`M4`)
- **`PRODUCT_SERVER_CELEBRATION` (`49 R`, `robloxShopListed = false`):** Current Hub server ONLY (no global purchase!) — fireworks + fixed `15`-min `1.5x` PvE XP boost. One active boost; identical purchases queue duration up to **`45` minutes max** (prompt disabled when full; persist remaining credit on unexpected server shutdown).

### 2.4 Rotating Cosmetic Shop (`M4–M5` — Gate: ≥ 30 Owned-Catalog Cosmetics!)
- Keep a clean full catalog initially; enable rotation ONLY once ≥ 30 cosmetics exist: **4 featured items rotating every 72 hours** on a published deterministic UTC schedule + optional in-game Wishlist reminder (zero false scarcity timers; **no numbered limited editions**).

### 2.5 Cosmetic Season Pass (`M5` — Gate: `D7 ≥ 3%` + Content Reserve)
- **Structure:** **28 active days + 7 rest days**, **10 tiers**, **`299 R`** Premium track (retroactive unlock on upgrade; **no paid tier skips**; finishable in **17 ordinary active days**).
- **Strict Option A Compliance Split:**
  - *Free Track:* Gold, Training XP, Forge Ore, Awakening Shards, Portrait, 1 Recolor.
  - *Premium Track (`299 R`):* **Fixed cosmetics ONLY** (Sound, Title, Aura, Frame, Showpiece Costume) — **ZERO `FREE_GEMS` or random rewards!**

### 2.6 Rewarded Video (`M4–M5` — 13+ Only) & Private Servers (`M5`)
- **Rewarded Video:** Check `GetAdAvailabilityNowAsync` live at offer time; offer **1-battle cosmetic Skin try-on** (max `3/day`), with an equivalent free play route for under-13 / unavailable players (never show dead buttons!).
- **Private Servers & Roblox Plus:** `M5` only, strictly after Co-op Raids create a genuine reason for private sessions (do not forecast referral revenue beforehand).
