# Sub-Plan: Social Commerce, Bundles, Rotating Shop & Season Pass

> **Status:** Gifts, sets, the server celebration, the rotating shop and the season pass are built behind flags that are off for players, and not yet run in Studio. Rewarded video is not built. The code decides where it differs from this page.  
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

## 3. As Built

### 3.1 Gifts (flag `GIFTS`)
Everything has a gift version at the same price (`GIFT_…`), except the server celebration. The button is on each item's page.

**Flow:** pick a player in this server → the server checks → it saves who the gift is for → Roblox prompt → the gift waits in the friend's inbox until they open it.

| Case | What happens |
|---|---|
| Friend refuses gifts (Settings) | They aren't in the list |
| Friend already has it, or part of it | Refused before paying |
| Friend doesn't have the unit for a skin | Refused before paying |
| Friend gets it another way before opening | They get vouchers worth at least the same. The buyer reads this before paying |
| Gem pack for a restricted friend | Refused, the same as for buying |
| Restricted buyer, gift with gems | Refused |
| Bundle or VIP for a restricted friend | They get the gem-free version. The buyer is told that some friends get no gems |
| Cheaper price region than the friend's | Refused (`GetUsersPriceLevelsAsync`) |
| Friend leaves, or is on another server | The gift is sent as a saved message and is there next time |
| The game no longer knows who it was for | The buyer gets vouchers |
| Two gift checkouts of one item | One at a time, so a payment can't reach the wrong friend |

- A **gifted pass** is saved as a perk in the profile and works like a bought one.
- A **voucher** is good for one skin of its kind: `RECOLOR`, `EDITION` or `SHOWPIECE`. A Recolor voucher also buys a sound or an aura. The shop then shows a VOUCHERS tab.
- Gem gifts are never doubled.

### 3.2 Sets
| SKU ID | Contents | One by one | Price (R) | Saving |
|---|---|---|---|---|
| `BUNDLE_PASSES` **Five Pass Bundle** | VIP, 2x Drops, 3x Speed, Bigger Gear Bag, Quick Summons | `995` | `799` | ~20% |
| `BUNDLE_FESTIVAL_LANTERN` **Lantern Festival Set** | 5 Lantern editions | `2,495` | `1,999` | ~20% |

The saving is worked out from live prices. A set is hidden if the player has part of it, so nobody pays twice. If a receipt arrives late, the parts already owned become vouchers. The Starter, Hero and Legend bundles are in [shop-catalog-and-pricing.md](./shop-catalog-and-pricing.md) §3.

### 3.3 Server Celebration (flag `SERVER_CELEBRATION`)
`PRODUCT_SERVER_CELEBRATION`, `49 R`: fireworks and 1.5x Training XP for everyone in this server, 15 minutes. More of them queue up to 45 minutes; then it isn't offered. Time a closing server cuts off goes back to the buyer and starts on their next visit. No drop or luck boosts are sold.

### 3.4 Rotating Shop (flag `ROTATING_SHOP`)
- 4 featured skins, changed every 72 hours at 00:00 UTC, the same for everyone (`Meta/Rotation.luau`). Nothing returns before everything has had its turn.
- Being featured changes nothing else: every skin stays in the SKINS tab at its price, and the shelf says so.
- The heart on an item puts it on the wishlist, which has its own tab. There are no reminders.
- No limited editions.

### 3.5 Season Pass (flag `SEASON_PASS`)
`SEASON_1_PREMIUM`, `SEASON_2_PREMIUM`, `299 R`, a new product every season. Premium gives looks only, and tiers already reached open at once. It isn't in the shop, nor can it be given to a friend, before the Season screen is open for that player (`SEASON_LOCKED`, `FRIEND_NO_SEASON`). No tier skips. Bought after its season ended, it becomes vouchers. Dates and tiers: [retention-and-events.md](../04-economy-and-liveops/retention-and-events.md) and `Data/Seasons.luau`.

### 3.6 Rewarded Video & Roblox Plus *(not built)*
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

- [x] A player who already owns a pass doesn't see the pass bundle.
- [x] A celebration covers the current server only.

---

## 6. Planning Definition of Done

- [x] Gift system edge-case matrix (owned, offline, restricted region, price-region mismatch, opt-out) fully specified.
- [x] Launch Bundle list with verified true savings and zero random-item contamination.
- [x] Rotating shop rotation rules + Season 1 skeleton ready behind the `D7 ≥ 3%` gate.
- [ ] Rewarded video 13+ compliance + under-13 equivalent play path defined.
