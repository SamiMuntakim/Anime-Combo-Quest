# Sub-Plan: Auction House & Trading Economy (Conditional Future)

> **Status:** Conditional Future Stub v0.3 (**NOT Promised for Launch — `M2` Preserves Data Hooks Only!**)  
> **Parent:** [04-economy-and-liveops/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [progression-gear-pets.md](../01-gameplay/progression-gear-pets.md), [currency-and-sinks.md](../04-economy-and-liveops/currency-and-sinks.md)  
> **Feeds Into:** [persistence-and-commerce-infra.md](../05-technical-architecture/persistence-and-commerce-infra.md), [compliance-and-risk.md](../06-production-and-launch/compliance-and-risk.md)

---

## 1. Purpose & Scope

A healthy game can operate permanently without player-to-player trading. This stub freezes ONLY the **Day-1 inventory provenance hooks** required in `M2` and sets the strict **scale & safety gate** before any Auction House engineering is ever authorized.

---

## 2. Day-1 Hooks Preserved in `M2` ProfileStore Schema
- Every `GearInstance` carries: immutable server-generated `itemInstanceId` (UUID), `createdAt`, `originSource`, `ownerId`, `paidDerived: boolean`, `bound: boolean` (**default `true` for all items!**), and `itemVersion`. *(Preserve `paidDerived` across upgrades & salvaging!)*
- Reserve a schema-versioned optional `pendingTransactions` reference slot in ProfileStore (no active escrow code written in `M1–M4`).

---

## 3. Hard Release Gate & High-Level Blueprint (`M5+` Conditional Only)
- **Mandatory Authorization Gate:** Sustained **`≥ 10,000 DAU` for 30 days** + **60 consecutive days with zero unresolved inventory duplication** + **named customer support owner** + tested cross-profile crash recovery drills.
- **If Ever Built:**
  - **Tradeable Scope:** Earned, unequipped, unbound Gear ONLY (NO units, pets, paid cosmetics, currencies, or `paidDerived` gear!).
  - **Format & Fees:** **Fixed-price buyout ONLY** (no bid sniping); Gold only; **`2%` listing fee (min 10 Gold)** + **`8%` sale tax**; 24-hour duration; max 5 active listings.
  - **Eligibility & Policy:** Account age `≥ 30 days`, Chapter 2 cleared, `≥ 10` active gameplay days, AND server-enforced `IsPaidItemTradingAllowed` (`PolicyService`).
  - **Multi-Profile Escrow:** Remember ProfileStore session locks do NOT give atomic cross-profile commits—requires a durable listing state machine with unique transaction ID, idempotent seller/buyer debits, ownership handoff, and reconciliation worker tested against crashes at every transition.
