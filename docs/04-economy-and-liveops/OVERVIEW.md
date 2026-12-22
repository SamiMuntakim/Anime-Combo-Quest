# Domain 04: Economy, Retention & LiveOps — Overview

> **Status:** Draft v0.3 (**Active MVP · `M2–M3`** · Events/Trading Deferred to `M4–M5`)  
> **Built (2026-12-22), not yet run in Studio.** Numbers live in `Data/Economy.luau`; `lune run tools/economy_sim` checks them. The code decides where it differs from this page.  
> **Parent:** [PRD.md](../PRD.md) · **Authoritative Contracts:** [CONTRACTS.md](../CONTRACTS.md)

---

## 1. Domain Charter

Thin index for the **5-resource MVP economy ledger**, 10-unit saturation-aware summon budget, daily/weekly retention cadence, and conditional post-MVP trading. All canonical resource IDs & Option A walls live in [CONTRACTS.md](../CONTRACTS.md).

---

## 2. Sub-Plan Index

| Sub-Plan | Scope Status | Active Milestone | Owns |
|---|---|---|---|
| [currency-and-sinks.md](./currency-and-sinks.md) | **Active MVP** | `M2–M3` | 5-resource ledger, exact 5/10/20/55 pull budget, farming rates/min, saturation metrics, inflation alerts |
| [retention-and-events.md](./retention-and-events.md) | **Active MVP** *(Events `M4–M5`)* | `M3` | 12–18m daily loop, 7-day Newcomer & 28-day Veteran check-in, biweekly update cadence, earn-only seasonal event template |
| [auction-house-and-trading.md](./auction-house-and-trading.md) | **Conditional Future Stub** | `M5` *(UUID hooks in `M2`)* | Day-1 item provenance/binding hooks + conditional high-scale fixed-buyout AH blueprint |

---

## 3. Domain Exit Gate (`M3` Public MVP)
- [ ] Day 1 / Day 7 / Day 30 free-player balance sheet reconciled with Lv.1–30 leveling (`9,860 XP / 19,720 Gold` per 4-unit squad), 3-tier Awakening, and 2-slot `+0..+5` Gear.
- [ ] Verified **zero** transitive Robux path into `FREE_GEMS`, Forge Ore, or random rewards.
- [ ] All 5 roster-saturation telemetry probes instrumented for `M3` public test.
