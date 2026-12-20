# Sub-Plan: Social Commerce, Bundles, Rotating Shop & Season Pass

> **Status:** Skeleton v0.1 · **Planning Wave:** Wave 2B / 2C  
> **Parent:** [03-menus-and-shop/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [shop-catalog-and-pricing.md](./shop-catalog-and-pricing.md), [modes-and-social.md](../01-gameplay/modes-and-social.md), [retention-and-events.md](../04-economy-and-liveops/retention-and-events.md)  
> **Feeds Into:** [environments-and-hub.md](../02-visuals-and-audio/environments-and-hub.md), [persistence-and-commerce-infra.md](../05-technical-architecture/persistence-and-commerce-infra.md), [analytics-and-growth.md](../06-production-and-launch/analytics-and-growth.md)

---

## 1. Purpose & Scope

**Owns:** High-leverage repeat & social monetization systems layered onto the core shop—**Gifting** (84/100 top earners), **Honest Bundles** (including All-Pass & Skin Sets), **VIP Social Perks**, **Whole-Server Treats**, **Rotating Cosmetic Shop**, **Monthly Season Pass** (Phase 4), and **Optional 13+ Rewarded Video** (Phase 3+).  
**Does NOT own:** Core SKU pricing ladder ([shop-catalog-and-pricing.md](./shop-catalog-and-pricing.md)) or Auction House player-to-player trading ([auction-house-and-trading.md](../04-economy-and-liveops/auction-house-and-trading.md)).

---

## 2. Locked Foundations (from `MECHANICS_CATALOG.md` & `POLICY_AND_ETHICS.md`)

- **Gifts (#15 — #1 Most Common Mechanic, 84/100 Top Earners):**
  - Separate Developer Product per giftable item (no native Roblox "gift pass" API).
  - Server checks: receiver doesn't already own it, receiver is allowed (`PolicyService`), receiver's price region isn't higher than sender's (`GetUsersPriceLevelsAsync` prevents cheap-region gifting arbitrage!).
  - Handle receiver leaving mid-purchase gracefully (deliver via persistent Gift Inbox in ProfileStore!).
  - Settings toggle to **refuse gift requests**; NEVER allow players to spam gift-beg pop-ups.
- **Bundles (#18 — 83/100 Top Earners; #1 seller in `Y10`):**
  - Show individual prices + real total + true discount (e.g., 15–25% off).
  - **All-Pass Bundle** (sold as a Dev Product or auto-prorated bundle): huge performer once 5–6 passes exist.
  - Subtract/disallow already-owned items; NEVER bundle a random item inside a non-random bundle (would make the entire bundle a Paid Random Item!).
- **Whole-Server Treats (#16 — Top seller in `Y10`):**
  - Pure positive party treats (e.g., 15-min Server 2x PvE XP/Drops + Hub fireworks), queue with cooldown, buyer hero banner (with opt-out anonymity toggle). Never harmful chaos!
- **Rotating Shop (#10):**
  - Deterministic server-date stock (same for all players, zero paid random refresh!).
  - Honest schedule; let players Wishlist an item and notify them when it returns.
  - Real numbered Limited Editions (e.g., capped stock of 150) allowed ONLY if the cap is 100% truthful and cosmetic-only.
- **Season Pass (#9 — Gate: `D7 ≥ 3%`):**
  - Start small per Roblox guidance: **1 month duration, ~10–15 tiers**, ≥ 1 week rest between seasons, finishable in ~60% of the month via normal free quests.
  - Sold as a **new Developer Product each season** (repeatable + giftable!). Upgrading mid-season retroactively unlocks all reached paid tiers.
  - Free track + Paid track (`299–499 R`), mostly cosmetics/titles/skins/free gems — zero P2W!
- **Rewarded Video (#26 — 13+ Only!):**
  - Strictly check `GetAdAvailabilityNowAsync`; **under-13s NEVER see a dead button** (give them the same small reward via a short play task instead).
  - Cap 3–4/day; fixed reward stated upfront; NEVER replace an existing cheap Robux SKU with an ad (cost one dev 95% of revenue!). Best use: **1-battle Skin Try-On** right next to the skin's buy button!

---

## 3. Structured Gaps to Fill

### 3.1 Gift System UX & Catalog Scope *(TBD — Phase 3)*
- [ ] Complete list of Giftable SKUs (all 5–6 Passes, Starter Pack, all Skins, Skin Sets, Season Pass).
- [ ] Gift flow: Pick friend/server player → Server pre-check (ownership + policy + region level) → Prompt Dev Product → Save to receiver's Gift Inbox + celebratory Hub toast!
- [ ] Edge-case handling: receiver logs off mid-checkout (sits safely in Inbox); receiver buys the item themselves while gift is in flight (convert/refund gracefully).

### 3.2 Bundle Lineup *(TBD — Phase 3+)*
| Bundle Name | Contents | Sum of Parts | Bundle Price (R) | True Savings | Notes |
|---|---|---|---|---|---|
| **All-Pass Bundle** | All launch Passes (e.g., 3x Speed, VIP, 2x Drops, Bigger Bag) | `TBD` | `~799–999 R` | `~15–20%` | Top performer in `Y10`; check already-owned rule |
| **Themed Skin Set** (4–5 Skins) | Seasonal skins for 4–5 popular units (like APL's Snowfall/Frost Set) | `TBD` | `~999–1,299 R` | `~25–35%` | Giftable Dev Product! |
| **Cosmetic Starter Pack** | Recolor + Finisher SFX + Hub Aura | `TBD` | `~99–149 R` | `~25%` | Pure looks, great mid-step |

### 3.3 Whole-Server Boosts & Hub Celebrations *(TBD — Phase 3)*
| Treat SKU | Price (R) | Effect for Entire Hub Server | Duration / Cooldown |
|---|---|---|---|
| **Server Fireworks + 1.5x PvE XP** | `49–99 R` | Celebratory Hub sky + 1.5x XP for all players in server | 15 min (queues cleanly) |
| **Server 2x PvE Gear Drops** | `199–299 R` | Server-wide double PvE gear drop rate + Hero Banner | 20 min (queues cleanly) |

*(Note: Never sell Server Luck Boosts on Paid Random Items — triggers live-odds compliance headaches!)*

### 3.4 Rotating Cosmetic Shop Spec *(TBD — Phase 3, once ≥ 20 cosmetics exist)*
- [ ] Slot count (e.g., 4 daily/bi-daily slots: 1 Recolor, 1 Finisher SFX, 1 Medium Skin, 1 Showpiece Skin).
- [ ] Server-date rotation seed + Wishlist notification UX.
- [ ] Honest messaging: "Rotates out in 2d 4h · Returns in future rotations" (zero false "GONE FOREVER!" claims unless truly retired).

### 3.5 Season Pass Blueprint *(TBD — Phase 4, gated on `D7 ≥ 3%`)*
- [ ] Tier count (10–15 tiers for Season 1, expandable to 25–30 once cadence is proven).
- [ ] Free row vs. Paid row reward table (Headliner Showpiece Skin at max tier, Finisher SFX, Titles, Portraits, Free Gems, Awakening Shards).
- [ ] Optional fair tier-skip price (`39–49 R/tier`, never aggressively pushed).

### 3.6 Rewarded Video & Roblox Plus Integration *(TBD — Phase 3 / Phase 5)*
- [ ] 13+ Skin Try-On ad placement inside Unit Inspector → Skins tab (let players test a 399 R Skin for 1 battle free!).
- [ ] Roblox Plus referral prompt (`PromptRobloxSubscriptionPurchase` — earns up to 750 R per sign-up) in Phase 5 Private Servers / VIP screen.

---

## 4. Cross-Plan Interfaces

- **Consumes from `shop-catalog-and-pricing.md`:** Individual SKU prices (to compute honest bundle discounts) and Pass list.
- **Consumes from `retention-and-events.md`:** Seasonal event calendar and weekly skin drop cadence.
- **Outputs to `persistence-and-commerce-infra.md`:** Persistent Gift Inbox schema, Server Boost queue state, Season Pass XP/claim schema, `GetUsersPriceLevelsAsync` check.
- **Outputs to `environments-and-hub.md`:** Hub visual cues for Whole-Server Boosts & Gift/Mythic celebrations.

---

## 5. Open Questions

- [ ] For the **All-Pass Bundle**, if a player already owns 1 of the 4 passes, do we hide the bundle, offer a dynamically cheaper SKU tier, or grant an equivalent credit? *(Dynamic SKU tier or clear pre-purchase warning avoids buyer regret!)*
- [ ] Should Whole-Server Boosts affect ONLY the current 20-player server, or offer a higher-tier "Global Blessing" (requires MessagingService)? *(Start server-local for MVP simplicity; consider Global in Phase 4+!)*

---

## 6. Planning Definition of Done

- [ ] Gift system edge-case matrix (owned, offline, restricted region, price-region mismatch, opt-out) fully specified.
- [ ] Launch Bundle list with verified true savings and zero random-item contamination.
- [ ] Rotating shop rotation rules + Season 1 skeleton ready behind the `D7 ≥ 3%` gate.
- [ ] Rewarded video 13+ compliance + under-13 equivalent play path defined.
