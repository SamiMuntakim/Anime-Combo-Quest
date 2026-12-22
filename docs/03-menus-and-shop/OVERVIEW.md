# Domain 03: Menus, Navigation & Monetization Shop — Overview

> **Status:** Draft v0.3 (**Active MVP · `M2–M3`** · Social Commerce/Seasons Deferred to `M4–M5`)  
> **Built (2026-12-22), not yet run in Studio.** All screens and the shop exist; see [meta-architecture.md](../05-technical-architecture/meta-architecture.md). The code decides where it differs from this page.  
> **Parent:** [PRD.md](../PRD.md) · **Authoritative Contracts:** [CONTRACTS.md](../CONTRACTS.md)

---

## 1. Domain Charter

Thin index for non-combat mobile UX (4-tab HUD + Team Builder), earnable summons + deterministic shard exchange, the 3-SKU Public Test Shop (`M3`), and deferred `M4–M5` social commerce. All monetization red lines (`C2`, `C3`), continuous price bands, and `M0–M5` gates live in [PRD.md](../PRD.md) and [CONTRACTS.md](../CONTRACTS.md).

### Key Architectural Corrections Applied
- **Zero Transitive Paid-to-Random Paths (`Option A`):** No `PAID_GEMS`, no VIP/Season `FREE_GEMS`, no paid random-drop multipliers, no paid random gear reforges.
- **Roblox Pass vs. Product Alignment:** Use **Passes** for permanent one-time account privileges (`PASS_STARTER_STYLE`, `PASS_COMBO_SOUND`), and **Developer Products** for repeatable consumables (`PRODUCT_XP_5`) or state-managed grants—respecting Roblox's Pass/Product semantics over arbitrary product-ratio targets.
- **Roblox Shop Surface Safety:** Passes are always listed on native Roblox Shop surfaces; contextual, gift, and state-dependent Developer Products MUST be **`robloxShopListed = false`** so players cannot bypass in-game state checks.

---

## 2. Sub-Plan Index

| Sub-Plan | Scope Status | Active Milestone | Owns |
|---|---|---|---|
| [menu-architecture-and-flows.md](./menu-architecture-and-flows.md) | **Active MVP** | `M2–M3` | 4-destination HUD, Team Builder UX (chase visualizer + Test Team), D–S filters, ≤3-tap audit |
| [summon-and-acquisition.md](./summon-and-acquisition.md) | **Active MVP** | `M3` | Option A 10-unit banner (`60/30/9/1%`), 3-counter pity (`10/30/75`), Universal Shard Exchange (`25/75/200/500`), `M4` direct-unlock test |
| [shop-catalog-and-pricing.md](./shop-catalog-and-pricing.md) | **Active MVP** | `M3–M4` | 3-SKU Public Test catalog, `M4` expansion catalog, `robloxShopListed` rules, spend safeguards (`299/999 R`), refund policy |
| [social-commerce-and-live-offers.md](./social-commerce-and-live-offers.md) | **Deferred Stub** | `M4–M5` | Cosmetic Gifts, Skin Bundles, Server Celebration, Rotating Shop (≥30 skins), Cosmetic Season Pass, 13+ Rewarded Video |

---

## 3. Domain Exit Gate (`M3` Public MVP)
- [ ] All 8 core tasks verified at **≤ 3 game-UI taps** on physical phones.
- [ ] Complete transitive resource-flow audit passes with **zero** Robux-to-random path.
- [ ] All 3 Public Test SKUs (`49 R`, `35 R`, `29 R`) pass receipt durability, refund reversal, live price fetch, and Player Emulator tests.
