# Sub-Plan: Persistence, Commerce & Platform Infrastructure

> **Status:** Built, not yet run in Studio. `SessionService`, `CommerceService`, `Lib/Receipts`, `PolicyGate`, `LiveConfig`, `Meta/Types`, `Meta/Purchases`. The refund webhook and the pre-roll ad hold (§2.8) are not built. The code decides where it differs from this page.  
> **Parent:** [05-technical-architecture/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [currency-and-sinks.md](../04-economy-and-liveops/currency-and-sinks.md), [shop-catalog-and-pricing.md](../03-menus-and-shop/shop-catalog-and-pricing.md), [social-commerce-and-live-offers.md](../03-menus-and-shop/social-commerce-and-live-offers.md), [auction-house-and-trading.md](../04-economy-and-liveops/auction-house-and-trading.md)  
> **Feeds Into:** [compliance-and-risk.md](../06-production-and-launch/compliance-and-risk.md), [analytics-and-growth.md](../06-production-and-launch/analytics-and-growth.md)

---

## 1. Purpose & Scope

**Owns:** Player save persistence (**ProfileStore** session-locking, schema versioning, migrations), **Commerce Infrastructure** (single granting module, idempotent `ProcessReceipt`, live `GetPassOwnershipAsync` for Free Trials, Gift Inbox, Refund webhook rollback, `PolicyService` & `GetUsersPriceLevelsAsync`), **Async PvP Matchmaking & Leaderboards** (`MemoryStoreService`), and **Pre-Roll Ad safe-join (`Player.Presence`)**.  
**Does NOT own:** Gameplay rules ([01-gameplay/](../01-gameplay/OVERVIEW.md)) or SKU pricing decisions ([shop-catalog-and-pricing.md](../03-menus-and-shop/shop-catalog-and-pricing.md)).

---

## 2. Locked Foundations (from `PLATFORM_TOOLS.md` §3 & §8, `PLAYBOOK.md`, `GAME_DESIGN.md` §7.2)

Every single line below is a **hard launch requirement** (built in Phase 1 BEFORE the first SKU goes live!):
1. **ProfileStore Session-Locking:** Prevents double-login item duplication across servers.
2. **One Server Granting Module (`CommerceService`):** Clients only request prompts; `ProcessReceipt` validates, mutates ProfileStore, stores `receiptId` in a bounded ledger, triggers save flush, and ONLY THEN returns `Enum.ProductPurchaseDecision.PurchaseGranted`!
3. **Zero Duplicate Grants:** Repeated `receiptId` returns `PurchaseGranted` immediately without re-granting.
4. **Live Pass Ownership (Free Trial Safe!):** Always query `GetPassOwnershipAsync()` (distinguishing `Owned` vs. `Active`). **NEVER persist bought or tried-out passes in ProfileStore**, so 1-session Dec 2026 Free Trials never become permanent freebies. Only passes from a gift or a bundle are saved, as `commerce.perks`, because Roblox doesn't know about them.
5. **Transaction Refunded Webhook (Sept 2026 Roblox Feature):** Server/bridge handles refund notifications and revokes refunded Dev Product items/currencies cleanly (defined per SKU!).
6. **PolicyService on Join:** Call `PolicyService:GetPolicyInfoForPlayerAsync(player)` once on join inside `pcall`. If the call errors, assume **restricted (`ArePaidRandomItemsRestricted = true`, `IsPaidItemTradingAllowed = false`)**! Enforce on the server on every summon/shop/trade call.
7. **Live Prices & Regional Gift Guard:** Fetch live prices via `MarketplaceService` (never hard-code prices in UI). Check `GetUsersPriceLevelsAsync` before allowing gift prompts so cheap regions cannot gift expensive regions.
8. **Pre-Roll Ad Hold (`Player.Presence`):** Keep arriving players safely in a non-combat, non-timed Hub loading state until `Player.Presence` confirms they finished loading/pre-roll ad (Feb 15, 2027 expansion).

---

## 3. As Built

### 3.1 The Save
The exact shape is `Profile` in `src/shared/Meta/Types.luau`; new players and migrations are in `Meta/Profile.luau`. `schemaVersion` counts up, and a profile from a newer version is refused rather than damaged.

| Part | Holds |
|---|---|
| `wallet` | every resource in [CONTRACTS.md](../CONTRACTS.md) |
| `roster`, `copies`, `gear`, `pets` | units by id; copies, gear and pets by uid, with where each came from |
| `cosmetics`, `equipped`, `teams`, `settings` | what is owned with its `purchaseId`, what is worn, presets |
| `story`, `waves`, `pity`, `counters`, `checkIn`, `codes`, `event`, `season`, `arena`, `raid`, `auction`, `hub`, `ftue` | progress |
| `commerce` | below |

| `commerce.` | What |
|---|---|
| `receipts` | the last 200 purchases, with what each one really gave. Older ones are in the archive |
| `perks` | passes from a gift or a bundle |
| `bought` | how often: for one-per-account bundles and the doubled first gem pack |
| `robuxGems` | has ever had gems that Robux paid for |
| `gemDebt` | gems a refund took back after they were spent |
| `vipDay` | last day the VIP gift was sent |
| `xpHelper`, `revives`, `vouchers` | bought and not used yet |
| `inbox`, `wishlist` | |

**DataStores outside the profile:** `Purchases` (one record per purchase, kept forever), `GiftIntents` (the open gifts of each buyer and product), `Refunds` (written by the webhook), `CelebrationCredits`, `LiveConfig`. In Studio they get the prefix `Studio`.

### 3.2 Purchases
**A receipt** (`Lib/Receipts.process`; every step can fail and be repeated):
1. Wait for the save to load. If the product has a gem-free version, wait for `PolicyService` too. If it holds passes, ask Roblox which ones the player has.
2. Read the archive. Already granted or refunded → `PurchaseGranted`, done.
3. Run `Store.grantPurchase`. The profile knows the purchase id, so a repeat gives nothing.
4. Wait until a save holds the receipt.
5. Mark the archive `GRANTED`, then return `PurchaseGranted`. Anything else returns `NotProcessedYet` and Roblox sends it again.

**A gift:** the friend is saved in `GiftIntents` before the prompt opens and copied into the archive before anything is handed over, so every retry goes to the same friend. A receipt doesn't say which gift it is for: with several of one product open it claims a paid one first, then the newest, so late receipts still reach everybody. The buyer's profile notes it, then `ProfileStore:MessageAsync` carries it to the friend's inbox, online or not. With no friend on record the buyer gets vouchers.

**What is decided when:**

| Question | Decided |
|---|---|
| May it be bought or given? | Before the prompt, by `Store.canBuy` / `Store.canGift`. The client asks the same functions for its buttons |
| Gems or the gem-free version? First pack doubled? | At the receipt. For a gift: when it is opened, by the friend's own policy |
| Already owned after all? | At the receipt or opening: looks and passes become vouchers, a unit counts as a duplicate |

**Passes** are asked for live on join, every 5 minutes, after a pass purchase, and before a receipt with passes in it. No answer changes nothing. Perks count together with them.

**A refund** arrives through `Refunds`, applies on join or within 5 minutes, and is safe to run twice or before the purchase itself arrives. The player gets a note in the inbox. Nothing earned is ever removed.

| Bought | Taken back | If it is used already |
|---|---|---|
| Gems and other resources | the amount this purchase gave | Gems: the rest is `gemDebt`, settled from the next Gems of that kind. The wallet never goes below 0. Others: logged |
| Pass from Roblox | Roblox takes it; its looks go at the next check | |
| Pass from a gift or bundle | the perk and its looks | |
| Skin, aura, frame, sound | if this purchase gave it | |
| Unit | a spare copy, else a grade, else the unit if it was never trained | a trained unit stays, logged |
| Helper wins, revives | what is left | logged |
| Voucher given instead | the voucher | logged |
| Season premium | the track, its looks and uncollected paid rewards | |
| Gift not opened yet | the inbox item | |

"Logged" is the `review` field of `purchase_refunded`, for a person to look at.

**Analytics:** `shop_prompt`, `purchase_granted`, `purchase_refunded` and `gift_sent` carry the SKU and the placement: `shop`, `summon`, `units`, `gear`, `pets`, `season`, `profile`, `waves`, `gift`, `other`, or `unknown` for a purchase the game didn't prompt for.

### 3.3 Arena & Leaderboards
- **Arena:** defences and ratings are in DataStores (`Lib/ArenaBoard.luau`), so nobody has to be online to be attacked. See [modes-and-social.md](../01-gameplay/modes-and-social.md).
- **Leaderboards:** `waves`, `stars` and `arena` in ordered DataStores, written at most once per change (`Lib/Boards.luau`). Never Robux spent.
- **Auction house:** see §3.5.

### 3.4 Security
- Every request has a rate limit for each player (`Lib/Requests.luau`), and `Meta.run` checks the type of every argument. Internal actions can't be called by a client.
- Actions run on a copy of the profile; a refusal or an error changes nothing.
- Battles are replayed on the server and pay out from its own result.
- The placement a client sends is checked against a fixed list.

### 3.5 Auction House

| Where | What |
|---|---|
| `auction` in the save | items for sale (`escrow`), the one open purchase (`order`), today's limits |
| DataStore `AuctionListings` | one record per listing, kept forever. The only truth about who got it |
| DataStore `AuctionPrices` | the last 20 sales of each unit and gear kind |
| MemoryStore `Auction:<kind>:<id>` | sorted by price, for browsing only. May be lost or out of date |

A record is only written after the save behind it is confirmed, the same rule as for receipts. The steps and what happens after a crash are in [auction-house-and-trading.md](../04-economy-and-liveops/auction-house-and-trading.md) §3.4.

---

## 4. Cross-Plan Interfaces

- **Consumes from `shop-catalog-and-pricing.md` & `social-commerce-and-live-offers.md`:** Complete SKU list, gift pairs, trial flags, and refund behaviors.
- **Consumes from `auction-house-and-trading.md`:** Day-1 UUID & escrow reservation requirements.
- **Outputs to `compliance-and-risk.md`:** Concrete engineering tests for restricted regions, under-13 ad hiding, free-trial revocation, crash-during-purchase recovery, and refund webhooks.
- **Outputs to `analytics-and-growth.md`:** Structured purchase/economy/funnel logging hooks emitted on every server transaction.

---

## 5. Open Questions

- [x] Offline gifts and refunds use ProfileStore's `MessageAsync`.
- [x] 200 receipts in the profile; all of them in the `Purchases` DataStore.
- [ ] Who hosts the refund webhook? See the [studio checklist](../06-production-and-launch/studio-checklist.md).

---

## 6. Planning Definition of Done

- [x] Full ProfileStore `v1` schema locked with zero missing gameplay/shop fields and Phase 5 AH UUID hooks intact.
- [x] `ProcessReceipt`, Gift Inbox, Free Trial, refund and `PolicyService` state machines diagrammed and edge-case verified.
- [ ] Crash recovery is tested step by step (`tests/meta/receipts`, `tests/server/commerce`). Player Emulator runs in Studio are still to do.
