# Sub-Plan: Auction House & Trading Economy (Post-MVP / Phase 5)

> **Status:** Skeleton v0.1 (Deferred Implementation — Data Hooks Locked Early) · **Planning Wave:** Post-MVP (Data Hooks Wave 3A)  
> **Parent:** [04-economy-and-liveops/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [progression-gear-pets.md](../01-gameplay/progression-gear-pets.md), [currency-and-sinks.md](./currency-and-sinks.md)  
> **Feeds Into:** [persistence-and-commerce-infra.md](../05-technical-architecture/persistence-and-commerce-infra.md), [compliance-and-risk.md](../06-production-and-launch/compliance-and-risk.md)

---

## 1. Purpose & Scope

**Owns:** The high-level rules, sinks, anti-duplication invariants, and compliance gates for the **Phase 5 Auction House** (built LAST per `GAME_DESIGN.md` §6.6 and `MECHANICS_CATALOG.md` #12).  
**Why this stub exists in the skeleton NOW:** Even though the Auction House ships in Phase 5, **Item UUIDs, Trade-Eligibility Flags, and Session-Locked ProfileStore schemas MUST be designed cleanly in Wave 3A** so we don't have to rewrite player inventory persistence later!

---

## 2. Locked Foundations

- **Built LAST (`GAME_DESIGN.md` §6.6 & `GENRE_MONETIZATION_MAP.md`):** Item duplication bugs kill trading economies, and trading needs thousands of active players + support bandwidth (`MECHANICS_CATALOG.md` #12).
- **Separate Policy Flag (`POLICY_AND_ETHICS.md` §3):** Server MUST check `IsPaidItemTradingAllowed` from `PolicyService` separately from `ArePaidRandomItemsRestricted`!
- **Copies from paid summons:** these are paid items, so players without `IsPaidItemTradingAllowed` can't sell or buy them. Check each copy's `originSource`.
- **Atomic Server-Only Execution:** Never trust client trade state; every listing, bid, escrow hold, and payout runs server-side with session-locked data (`ProfileStore`) + cross-server atomic coordination.
- **Currency Sinks:** Non-refundable listing fee + sale tax % (e.g., `5–10%`) remove `GOLD` from circulation on every trade.
- **Anti-Scam & Anti-RMT:** Full immutable trade ledger/audit trail, clear value-mismatch warnings, no off-platform RMT tolerance, and Paid Random items are only traded between players whose policy allows it.

---

## 3. Structured Gaps to Fill (Pre-Launch Hooks vs. Phase 5 Full Spec)

### 3.1 Hooks Required in MVP / Wave 3A *(Lock Before Implementation!)*
- [ ] Every tradeable item instance (Gear, spare Legendary/Mythic unit copies, future Pets, Tradeable Skins?) gets an immutable **UUID (`itemInstanceId`)**, `createdAt`, `originSource`, and `isTradeable` boolean on creation.
- [ ] Every ProfileStore save includes a `tradeLedger` / `pendingEscrow` slot reservation so migrating to Phase 5 requires zero schema breaks.

### 3.2 Full Auction House Spec *(Fill Only After Phase 3–4 Traction Gate!)*
- [x] **Units (Locked 2026-12-22, PRD D-05):** Only spare **Legendary and Mythic** copies can be listed, and only once the seller's own unit is at +5. The unit in use, and all Rare and Epic units, can't be traded.
- [ ] **What Else Can Be Listed:** Crafted/dropped Gear (main MVP candidate per `GAME_DESIGN.md` §6.3), Pets, Limited Skins? Explicitly decide what stays soulbound (e.g., Starter units, Achievement titles, Free Gems).
- [ ] **Auction Currency & Fees:** Trade currency (`GOLD` recommended. APL uses Gems, but then restricted players could receive Robux-bought gems through sales), listing fee (`TBD%`), sale tax (`TBD%`), listing duration (`24h / 48h`), max active listings per player (with optional fair extra listing slots!).
- [ ] **Buyout vs. Bidding:** Fixed Buyout only (simpler, fewer cross-server race conditions!) vs. Bid + Buyout.
- [ ] **Anti-Dupe & Rollback Architecture:** Escrow-first state machine (item removed from seller profile & committed BEFORE entering global AH MemoryStore/DataStore listing; idempotent claim receipts!).
- [ ] **Account Eligibility Gate:** Minimum account age + story clear threshold (e.g., beat Ch. 2) to prevent burner bot accounts & trade-scam alts.

---

## 4. Cross-Plan Interfaces

- **Consumes from `progression-gear-pets.md`:** Tradeable gear/pet instance properties.
- **Outputs to `persistence-and-commerce-infra.md`:** Day-1 `itemInstanceId` UUID requirement + reserved escrow profile fields.
- **Outputs to `compliance-and-risk.md`:** `IsPaidItemTradingAllowed` enforcement & anti-RMT/scam moderation plan.

---

## 5. Open Questions

- [ ] Fixed-price Buyout Board (clean, fast, zero bid-sniping bugs) vs. timed Auction bidding? *(Buyout-only marketplace is dramatically safer and simpler to engineer on Roblox DataStores/MemoryStore!)*
- [ ] Gate Auction House launch on a hard scale metric (e.g., `≥ 1,000+ concurrent players` or `≥ 10,000 DAU` and zero ProfileStore rollback bugs for 60 days)?

---

## 6. Planning Definition of Done

- [ ] **Wave 3A Gate (MVP):** UUID + `isTradeable` + ProfileStore escrow reservation locked in `data-models-and-content-pipeline.md`.
- [ ] **Phase 5 Gate (Pre-AH Implementation):** Full escrow state machine, dupe-resistance test suite, fee/tax model, and `IsPaidItemTradingAllowed` test cases locked.
