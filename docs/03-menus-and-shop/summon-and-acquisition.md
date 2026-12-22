# Sub-Plan: Summon System & Compliant Acquisition

> **Status:** Draft v0.3 (**Active MVP · `M3`** — Aligned with `GAME_DESIGN.md` v0.8 + Astra Review)  
> **Built (2026-12-22), not yet run in Studio.** `Domains/Summon.luau`, `Data/Banners.luau`, `Screens/Summon`. The code decides where it differs from this page.  
> **Parent:** [03-menus-and-shop/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [PRD.md](../PRD.md) (`D-02`, `D-05`), [roster-and-kits.md](../01-gameplay/roster-and-kits.md), [currency-and-sinks.md](../04-economy-and-liveops/currency-and-sinks.md)  
> **Feeds Into:** [shop-catalog-and-pricing.md](./shop-catalog-and-pricing.md), [compliance-and-risk.md](../06-production-and-launch/compliance-and-risk.md), [persistence-and-commerce-infra.md](../05-technical-architecture/persistence-and-commerce-infra.md)

---

## 1. Purpose & Scope

**Owns:** Option A **Earnable-Only Summon Banners**, exact 10-unit odds & 3-counter pity math, live Details odds disclosure, duplicate Universal Shard conversion, Deterministic Unit Exchange Shop, free summon-skip UX, and the deferred `M4` Direct Robux Early-Unlock shelf.

---

## 2. Option A Clean Separation (Locked Baseline `D-02`)

- **Zero Robux-to-Random Path:** Summons spend ONLY earnable **`FREE_GEMS`** (`100` Gems = 1 pull; `1,000` Gems = 10 pulls; identical per-pull math). No `PAID_GEMS`, no Gems in VIP/Season/Bundles, no paid luck boosts.
- **No Deceptive Scripted Pulls:** The **4 guaranteed starter units** are granted separately as explicit prologue rewards. Every player's very first Summon Altar pull uses the true published odds below!
- **Atomic Server Roll:** Server validates Gems, rolls private server RNG (separate from combat PRNG!), updates pity, debits Gems, grants unit/shards, and commits to ProfileStore BEFORE sending reveal data to the client.
- **Honest Transparency & Compliance Note:** Even under Option A, always show live base + current conditional odds, pity counters, and duplicate yields in a labeled **Details** view; complete the Roblox Maturity Questionnaire strictly after auditing the actual implemented reward graph (Option A minimizes compliance risk—never assume it automatically guarantees any rating without audit).

---

## 3. Canonical `M3` Permanent Banner (10 Units)

*One permanent banner at `M3` (a single Mythic does not warrant a separate featured banner!). Introduce 4-week Featured Rotations (`50%` of rarity pool + featured hard pity) only once **≥ 16 units and ≥ 2 Mythics** exist.*

| Rarity | Base Odds | Individual Odds (10 Units: `4/3/2/1`) | Independent Pity Guarantee | Duplicate Yield (Universal Shards) |
|---|---:|---:|---|---:|
| `RARE` | `60%` | `15.0%` each (4 units) | — | `5` |
| `EPIC` | `30%` | `10.0%` each (3 units) | **Epic or higher within 10 pulls** | `10` |
| `LEGENDARY` | `9%` | `4.5%` each (2 units) | **Legendary or higher within 30 pulls** | `25` |
| `MYTHIC` | `1%` | `1.0%` (1 unit) | **Mythic within 75 pulls** | `50` |
| **Total** | **100.0%** | **100.0%** | **All 3 counters carry over across equivalent banner families!** | Never empty |

### Exact 3-Counter Pity Semantics (Zero Ambiguity)
1. Track **three independent counters**: pulls since last `Epic+`, last `Legendary+`, and last `Mythic`.
2. When a guarantee triggers on pull `N`, **promote lower-rarity probability into the guaranteed tier** while keeping higher tiers intact (`Epic` pity → `0 / 90 / 9 / 1%`; `Legendary` pity → `0 / 0 / 99 / 1%`; `Mythic` pity → `0 / 0 / 0 / 100%`).
3. If multiple guarantees trigger simultaneously, apply the **highest tier due**.
4. Reset **every counter satisfied** by the resulting rarity (e.g., pulling a Legendary resets both `Epic+` and `Legendary+`).
5. Process 10-pulls sequentially using the exact same single-pull rules. Never reset counters when a future featured banner rotates!

---

## 4. Deterministic Acquisition Routes (Zero Bad-Luck Despair)

- **Free Daily Pull:** Cumulative daily check-in grants **`100` Free Gems** (= exactly 1 pull; folded into the economy budget—no separate ticket currency!).
- **Deterministic Universal Shard Exchange (`Active in M3`):** Uses the **exact same Universal Awakening Shards** (`AWAKEN_MAT`—no extra Exchange Token currency!) so players choose between awakening owned units or unlocking a specific missing unit:
  - Any `RARE`: **`25` Shards** · `EPIC`: **`75` Shards** · `LEGENDARY`: **`200` Shards** · `MYTHIC`: **`500` Shards**.
- **Direct Robux Early-Unlock Shelf (`Deferred to M4` — NOT in `M3` 3-SKU Test!):** After proving core demand in `M3`, test fixed direct-price unlocks shown alongside the free Shard route (`Rare 49 R`, `Epic 149 R`, `Legendary 399 R`, `Mythic 799 R`—server rejects already-owned purchases, no paid competitive power advantage!).

---

## 5. Summon Reveal UX & Social Hype
- **Fast & Free Skip:** Single pull reveal `≤ 1.5s`, 10-pull summary `≤ 3.0s`, **100% FREE instant skip** right on screen (with optional replay for major acquisitions).
- **Local-Server Mythic Celebration:** Optional local Hub chime/banner on Mythic pulls ONLY with player consent + cooldown; strictly suppressed during active combat.

---

## 6. Planning Definition of Done (`M3` Exit)
- [ ] Exact 3-counter pity math unit-tested across single pulls, 10-pulls, simultaneous triggers, and live Details odds recalculation.
- [ ] Atomic debit → roll → pity → ProfileStore save verified crash-safe.
- [ ] Deterministic Shard Exchange (`25/75/200/500`) verified against 10-unit saturation telemetry.
