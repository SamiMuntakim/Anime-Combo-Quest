# Sub-Plan: Auction House & Trading Economy (Post-MVP / Phase 5)

> **Status:** Auction house built behind the flag `AUCTION` (off in live games), not yet run in Studio. Direct player-to-player trading is not built. The code decides where it differs from this page.  
> **Parent:** [04-economy-and-liveops/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [progression-gear-pets.md](../01-gameplay/progression-gear-pets.md), [currency-and-sinks.md](./currency-and-sinks.md)  
> **Feeds Into:** [persistence-and-commerce-infra.md](../05-technical-architecture/persistence-and-commerce-infra.md), [compliance-and-risk.md](../06-production-and-launch/compliance-and-risk.md)

---

## 1. Purpose & Scope

**Owns:** The high-level rules, sinks, anti-duplication invariants, and compliance gates for the **Phase 5 Auction House** (built LAST per `GAME_DESIGN.md` §6.6 and `MECHANICS_CATALOG.md` #12).

---

## 2. Locked Foundations

- **Built LAST (`GAME_DESIGN.md` §6.6 & `GENRE_MONETIZATION_MAP.md`):** Item duplication bugs kill trading economies, and trading needs thousands of active players + support bandwidth (`MECHANICS_CATALOG.md` #12).
- **Separate Policy Flag (`POLICY_AND_ETHICS.md` §3):** Server MUST check `IsPaidItemTradingAllowed` from `PolicyService` separately from `ArePaidRandomItemsRestricted`!
- **Copies from paid summons:** these are paid items, so players without `IsPaidItemTradingAllowed` can't sell or buy them. Check each copy's `originSource`.
- **Atomic Server-Only Execution:** Never trust client trade state; every listing, bid, escrow hold, and payout runs server-side with session-locked data (`ProfileStore`) + cross-server atomic coordination.
- **Currency Sinks:** Non-refundable listing fee + sale tax % (e.g., `5–10%`) remove `GOLD` from circulation on every trade.
- **Anti-Scam & Anti-RMT:** Full immutable trade ledger/audit trail, clear value-mismatch warnings, no off-platform RMT tolerance, and Paid Random items are only traded between players whose policy allows it.

---

## 3. As Built

Numbers are in `src/shared/Data/Auction.luau`, player rules in `src/shared/Meta/Domains/Auction.luau`. They are starting values, not yet tested with players.

### 3.1 What Can Be Sold

| Item | Can be sold when |
|---|---|
| Spare Legendary and Mythic copies | always. Copies only exist once the owner's unit is at grade 5 |
| Gear | it is not bound, not worn and has no heart |
| Units in use, Rare and Epic units, pets, looks, gems | never |

- **Bound gear:** gear from Infinite Waves, event battles and raids can be sold. All other gear is bound for good: story, check-in, event shop, star chests, bundles, and anything that came through the inbox. The rule is `SELLABLE` in `Meta/Ledger.luau`. Bought gear stays unbound and can be sold again.
- **Paid items:** every copy and piece of gear keeps its paid mark (`paid`, `paidDerived`) and where it came from when it changes hands. The extra gear from the 2x Drops pass counts as paid. Gear upgraded with bought ore does not.
- **What a bought copy does:** a new unit, one grade more, or a spare copy at grade 5. The screen says which before the player pays.

### 3.2 Prices, Fees & Limits

| Rule | Value |
|---|---|
| Sale | fixed price, Gold only, no bids |
| Time up | 24 hours, 5 listings at once |
| Listing fee | 2% of the price, at least 10 Gold, never given back |
| Sale tax | 8%, taken from what the seller gets |
| Price range | 50% to 300% of the item's worth |
| Worth | Legendary copy 10,000, Mythic copy 40,000, gear 150 / 500 / 1,500 by quality plus its upgrades |
| Suggested price | the middle of the last 20 sales, or the worth with fewer than 3 sales |
| Who may trade | stage 2-10 cleared and 5 days played. Newer players may look |
| Each day | 10 listings, 10 purchases, 2 purchases from the same seller |
| Asked twice | 20,000 Gold or more, half of the player's Gold, or no use to their team |

The price range and daily limits are there to make moving Gold between accounts slow.

### 3.3 Policy
- **Selling** a paid item needs `IsPaidItemTradingAllowed`.
- **Seeing or buying** one needs that too, and paid random items must not be restricted for the player.
- The server checks both. Without an answer from Roblox, a player counts as not allowed.

### 3.4 Nothing Lost, Nothing Twice
The order of steps is in `src/server/Lib/AuctionFlow.luau`, the record in `Lib/AuctionBook.luau`.

**Where things are:** an item for sale is in `auction.escrow` in the seller's save. A buyer's Gold is in `auction.order` in the buyer's save. The listing's record, one key in the DataStore `AuctionListings`, is the only truth about how a listing ended. MemoryStore only helps people browse; losing it loses nothing.

```
(nothing) -> ACTIVE -> SOLD | CANCELLED | EXPIRED -> settled (sellerDone, buyerDone)
```

| Step | Selling | Buying |
|---|---|---|
| 1 | Item goes from the bag to escrow, fee is paid | Gold goes from the wallet to the order |
| 2 | Wait until that is saved | Wait until that is saved |
| 3 | Write the record as `ACTIVE` | Claim the record with `UpdateAsync`. One order can win |
| 4 | When it has ended: Gold or item out of escrow, in one change | Won: item out of the order. Lost: Gold back. In one change |
| 5 | Once saved, note `sellerDone` | Once saved, note `buyerDone` |

- **After a crash** the same step runs again and gives the same answer. This happens on join, when the screen opens, and every minute for anything half done.
- **An unclear answer** from the DataStore leaves the order open. It is never guessed.
- **Records are never deleted** and never go back to `ACTIVE`, so a late call can't reopen a listing.
- **The seller can be offline.** The sale waits in My Stalls.
- **Tests:** `tests/server/auctionflow` stops the server at every step, and plays random markets with failures while counting every item and all Gold.

### 3.5 Running It
- **Closing the market:** turn off `AUCTION_OPEN` in LiveConfig. Nobody can list or buy, but everyone can still collect Gold and take items back. Don't use `AUCTION` for this: it hides the whole screen, though purchases already started are still finished.
- **Busy servers:** each server limits how many sales and purchases start and how often it reads the index. A refusal says so before anything has moved. Lists can be 30 seconds old.
- **Support:** every step prints one `[Auction]` line with the listing, item, price, both players and the order. The record in `AuctionListings` stays for good.
- **Never roll back a save** to before a sale without checking the player's records. The item or Gold would exist twice, or be gone.
- **Analytics:** `auction_listed`, `auction_paid`, `auction_returned`, `auction_bought`, `auction_missed`.

---

## 4. Cross-Plan Interfaces

- **Consumes from `progression-gear-pets.md`:** Tradeable gear/pet instance properties.
- **Outputs to `persistence-and-commerce-infra.md`:** The `auction` part of the save, and the DataStores `AuctionListings` and `AuctionPrices`.
- **Outputs to `compliance-and-risk.md`:** `IsPaidItemTradingAllowed` enforcement & anti-RMT/scam moderation plan.

---

## 5. Open Questions

- [x] Fixed price, no bidding.
- [ ] Gate Auction House launch on a hard scale metric (e.g., `≥ 1,000+ concurrent players` or `≥ 10,000 DAU` and zero ProfileStore rollback bugs for 60 days)?
- [ ] Are the worths, fee and tax right? Look at real sales first.

---

## 6. Planning Definition of Done

- [x] Item ids, origin, paid mark and escrow are in the save.
- [x] Escrow state machine, tests against lost and doubled items, fee and tax, policy test cases.
- [ ] Two-server run in Studio or a private live test: list, buy, stop a server halfway, collect.
- [ ] Check the MemoryStore quota with real player numbers.
