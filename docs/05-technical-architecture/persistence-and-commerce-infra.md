# Sub-Plan: Persistence, Commerce & Platform Infrastructure

> **Status:** Skeleton v0.1 · **Planning Wave:** Wave 3A  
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
4. **Live Pass Ownership (Free Trial Safe!):** Always query `GetPassOwnershipAsync()` (distinguishing `Owned` vs. `Active`). **NEVER persist pass ownership into ProfileStore** so 1-session Dec 2026 Free Trials never become permanent freebies!
5. **Transaction Refunded Webhook (Sept 2026 Roblox Feature):** Server/bridge handles refund notifications and revokes refunded Dev Product items/currencies cleanly (defined per SKU!).
6. **PolicyService on Join:** Call `PolicyService:GetPolicyInfoForPlayerAsync(player)` once on join inside `pcall`. If the call errors, assume **restricted (`ArePaidRandomItemsRestricted = true`, `IsPaidItemTradingAllowed = false`)**! Enforce on the server on every summon/shop/trade call.
7. **Live Prices & Regional Gift Guard:** Fetch live prices via `MarketplaceService` (never hard-code prices in UI). Check `GetUsersPriceLevelsAsync` before allowing gift prompts so cheap regions cannot gift expensive regions.
8. **Pre-Roll Ad Hold (`Player.Presence`):** Keep arriving players safely in a non-combat, non-timed Hub loading state until `Player.Presence` confirms they finished loading/pre-roll ad (Feb 15, 2027 expansion).

---

## 3. Structured Gaps to Fill

### 3.1 ProfileStore Player Data Schema (`v1`) *(TBD)*
Define exact top-level profile structure (with explicit `schemaVersion` for safe future migrations):
- [ ] `meta`: `schemaVersion`, `createdAt`, `lastLoginUtc`, `cumulativeDaysPlayed`, `ftueStep`, `settings` (audio, vfxQuality, refuseGiftRequests, autoSkipDefault)
- [ ] `currencies`: exact canonical map from `CONTRACTS.md` (with single-entry audit ledger helper)
- [ ] `roster`: map of `unitId -> { level, xp, awakeningTier, grade (0–5), equippedGearIds, equippedSkinId }`
- [ ] `spareCopies`: map of `copyId (UUID) -> { unitId, createdAt, originSource }`, Legendary/Mythic only ([CONTRACTS.md](../CONTRACTS.md) §2.1)
- [ ] `teams`: saved 4-slot loadouts (`slots[1..4]`, `petId`, `showcaseUnitId`) + `pvpDefenseSnapshot`
- [ ] `inventory`:
  - `gear`: map of `itemInstanceId (UUID) -> { gearDefId, rarity, level, substats, createdAt, originSource, isTradeable }` *(Phase 5 AH-ready!)*
  - `pets` *(Update 1)*: UUID instances
  - `skins`, `sfxPacks`, `titles`, `banners`: owned sets
- [ ] `progression`: `storyClears` (stars per stage), `bestInfiniteWave`, `pityCounters` (per banner type), `quests` (active daily/weekly/main progress + claim flags), `claimedCodes`
- [ ] `commerce`:
  - `processedReceipts`: ring-buffer / map of recent `receiptId -> { skuId, pricePaid, timestamp, grantedPayload }`
  - `oneTimePurchases`: `{ starterPackBought, purchasedEscalatingSlotTiers }`
  - `activeHelpers`: `{ doubleDropsBattlesLeft, doubleXpBattlesLeft }` *(battle-counted, never ticking in lobby!)*
  - `giftInbox`: pending gifts delivered while offline/in-combat
  - `seasonPass`: `{ seasonId, xp, hasPremium, claimedFreeTiers, claimedPaidTiers }` *(Phase 4)*
  - `pendingRefundAdjustments`: queue for offline refund revocation!
  - `pendingEscrow`: reserved empty table for Phase 5 Auction House

### 3.2 Commerce & Receipt Flow State Machines *(TBD)*
- [ ] **Standard Dev Product Flow:** Prompt → `ProcessReceipt` → Policy/Eligibility check → Idempotency check → Mutate Profile → Save confirmation → Log telemetry → Return `PurchaseGranted`.
- [ ] **Gift Purchase Flow:** Sender picks recipient → Server checks (recipient not refusing gifts, doesn't already own item, `PolicyService` allows, `GetUsersPriceLevelsAsync` matches/lower) → Save pending gift intent keyed to `(senderId, giftSkuId)` → `ProcessReceipt` → Atomically push to recipient's live Profile OR offline Gift Inbox (DataStore/UpdateAsync) → Confirm `PurchaseGranted`!
- [ ] **Refund Rollback Matrix:** Define exact revocation policy per SKU category if Roblox fires a Transaction Refunded webhook (e.g., remove Skin/Slots; deduct refunded Gems/Currency—clamping or flagging negative debt cleanly; revoke unspent Helpers).

### 3.3 Async PvP & Leaderboard Infrastructure (`MemoryStoreService`) *(TBD — Update 1)*
- [ ] `MemoryStoreSortedMap` buckets for Elo matchmaking (fast nearest-rating opponent lookup) + persistent DataStore snapshot of player Defense Teams.
- [ ] Safe fallback when MemoryStore hits rate limits or cold starts (seed bot defenses + DataStore cache).
- [ ] Global Leaderboards (`Top Combo`, `Deepest Wave`, `Arena Rank`) updated on throttled intervals (never Robux spent!).

### 3.4 Security, Rate Limiting & Anti-Exploit Guards *(TBD)*
- [ ] Per-player RemoteEvent rate limits + strict argument type validation on every client-to-server call.
- [ ] Server-side sanity bounds on battle durations, quest claims, and promo code brute-forcing.

---

## 4. Cross-Plan Interfaces

- **Consumes from `shop-catalog-and-pricing.md` & `social-commerce-and-live-offers.md`:** Complete SKU list, gift pairs, trial flags, and refund behaviors.
- **Consumes from `auction-house-and-trading.md`:** Day-1 UUID & escrow reservation requirements.
- **Outputs to `compliance-and-risk.md`:** Concrete engineering tests for restricted regions, under-13 ad hiding, free-trial revocation, crash-during-purchase recovery, and refund webhooks.
- **Outputs to `analytics-and-growth.md`:** Structured purchase/economy/funnel logging hooks emitted on every server transaction.

---

## 5. Open Questions

- [ ] For offline Gift delivery when the receiver leaves mid-checkout: use **ProfileStore `GlobalUpdates`** (ProfileService/ProfileStore's built-in atomic cross-server inbox messaging!)? *(YES — ProfileStore's message queue / UpdateAsync inbox handles offline gifts & offline refund webhooks cleanly!)*
- [ ] Exact retention size of `processedReceipts` inside ProfileStore (e.g., keep last 200 receipts inline + archive older ones / rely on Roblox receipt expiration window).

---

## 6. Planning Definition of Done

- [ ] Full ProfileStore `v1` schema locked with zero missing gameplay/shop fields and Phase 5 AH UUID hooks intact.
- [ ] `ProcessReceipt`, Gift Inbox, Free Trial, Refund Webhook, and `PolicyService` state machines diagrammed and edge-case verified.
- [ ] Crash-recovery & Player Emulator test scripts specified for Phase 1 exit gate.
