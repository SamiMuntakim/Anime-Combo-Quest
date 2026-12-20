# Sub-Plan: Analytics, KPIs, Pricing Tests & Growth

> **Status:** Skeleton v0.1 · **Planning Wave:** Wave 3B  
> **Parent:** [06-production-and-launch/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [quests-and-onboarding.md](../01-gameplay/quests-and-onboarding.md), [shop-catalog-and-pricing.md](../03-menus-and-shop/shop-catalog-and-pricing.md), [retention-and-events.md](../04-economy-and-liveops/retention-and-events.md), [persistence-and-commerce-infra.md](../05-technical-architecture/persistence-and-commerce-infra.md)  
> **Feeds Into:** Post-Launch Live Iteration & Scaling (Phases 2–5)

---

## 1. Purpose & Scope

**Owns:** The **telemetry event taxonomy** (funnel, combat, economy, commerce), **1-page weekly KPI dashboard**, **real-phone playtesting protocol**, **Game Page optimization** (icon, thumbnail, mandatory real gameplay video!), **disciplined price testing rules**, and **paid Roblox Ads gating**.  
**Does NOT own:** Server logging implementation details ([persistence-and-commerce-infra.md](../05-technical-architecture/persistence-and-commerce-infra.md)) or SKU catalog design ([shop-catalog-and-pricing.md](../03-menus-and-shop/shop-catalog-and-pricing.md)).

---

## 2. Locked Foundations (from `PLAYBOOK.md` Step 5–6, `NUMBERS.md`, `x-roblox-guidance`)

- **Core Weekly Health Benchmarks:**
  | Metric | Red Flag | Healthy Target | Strong / Scale | Action if Low |
  |---|---|---|---|---|
  | **First-60s Bounce** | High (>30%) | <20% | <12% | Fix join-to-prologue speed, phone UI, gameplay video clarity |
  | **Avg Session Length** | <7 min | **13–18 min** | 20+ min | Fix pacing, stage flow, daily quest rhythm (Creator Rewards needs 10m+) |
  | **D1 Retention** | <6% | **10%+** (Test gate: 8%+) | 15–22% | Fix first 3 minutes on real phones; ignore the shop! |
  | **D7 Retention** | <1.5% | **3%+** (Season gate) | 6–9% | Strengthen mid-game goals (Awakening, Ch. 2, Arena, Day-7 check-in) |
  | **Daily Buyer Share** | <0.7% | **1–2%** | >2% | Check 25–49 R entry SKU, shop visibility, Roblox native Shop icon |
  | **ARPPU (Daily)** | <60 R | **100–300 R** | 400+ R | Ensure 299 R & 799 R steps + repeatable products + gifts |
  | **ARPDAU** | <1 R | **2–5 R** | **10+ R** | Diagnose via `Buyer Share × ARPPU`; check player region/age mix |
  | **Refund Rate** | Any spike | Near 0% | ~0% | Audit item descriptions & accidental phone taps |
- **Mandatory Gameplay Video (`x-roblox-guidance` F8 & `Y6`):** Real in-game footage showing a flashy 16-hit pixel chase combo + team screen — NO cinematic trailers, voiceover, or lyrics! (+39% RFY playtime in Roblox tests; running ads without a gameplay video wasted 97.5% of clicks in `Y6`.)
- **Price Testing Discipline (`PLAYBOOK.md` Step 5):**
  - Roblox's automated Price Optimizer needs ~60,000 sales in 30 days (not available at launch).
  - Change **ONE thing for two full weeks** (including weekends); judge by **ARPDAU**, never raw unit count; check **D1/D7/Session Length** after every new SKU (pull it if retention dips!).
  - Never raise the price of something players already partially own—launch a new version.
  - Check **audience country & age mix** (remember `V16`: 96% Russian traffic = 0 revenue; `Y5`: adjusting pricing to audience purchasing power mattered hugely).
- **Ads Rule (`PLAYBOOK.md` Step 6):** Small learning test crowd in Phase 2 ONLY *after* gameplay video & first-minute phone test pass. Scale ads for profit ONLY after Phase 3–4 (`ARPDAU ≥ 4 R`), using Roblox's **Earnings Goal**, reinvesting **≤ 4%** of daily earnings first.

---

## 3. Structured Gaps to Fill

### 3.1 Core Telemetry Event Schema (`Roblox AnalyticsService`) *(TBD)*
Use Roblox's built-in **Onboarding Funnel**, **Economy**, **Progression**, and **Custom** events:
- [ ] **Onboarding Funnel (`ftue_funnel`):**
  1. `01_joined_safe_presence`
  2. `02_prologue_battle_started`
  3. `03_prologue_16hit_chain_seen`
  4. `04_prologue_won`
  5. `05_first_summon_completed`
  6. `06_stage_1_cleared`
  7. `07_first_unit_upgraded`
  8. `08_manual_or_chain_built`
  9. `09_stage_5_cleared`
  10. `10_reached_10min_session`
- [ ] **Economy Events (`LogEconomyEvent`):** Every Faucet & Sink tagged with `currency`, `amount`, `source/sink`, AND `isBoosted` (separating normal vs. 2x-pass earners per `MECHANICS_CATALOG.md` #3!).
- [ ] **Commerce Events:** `skuId`, `livePriceR`, `placement` (`hub_hud | currency_plus | skin_tab | victory_starter | hub_pedestal | roblox_shop`), `sessionNumber`, `playerStage`, `isGift`, `isRestrictedRegion`.
- [ ] **Combat Balance Telemetry:** Avg battle length by mode, avg max combo per fight, **Async PvP attacker win rate** (alert if outside **55–70%** target!), top-used & least-used units, Super Armor win-rate check.

### 3.2 Real-Phone Playtest Protocol (Phase 2 Entry Gate) *(TBD)*
- [ ] Test on at least 2 real mid/low-end phones (iOS + Android) with fresh testers watching silently (no coaching!).
- [ ] Record exact second of first confusion, first bounce, mis-taps on Fight Screen / Team Builder, and FPS during a 20-hit AoE + 4-chase chain.

### 3.3 Storefront & Discovery Conversion Kit *(TBD)*
- [ ] **Thumbnail Brief (2–3 A/B variants):** High-contrast pixel anime 4-unit clash + glowing `"18 HITS!"` combo counter — readable at tiny phone tile size in 0.5 seconds!
- [ ] **Game Icon Brief:** Crisp single iconic hero + combo-arrow spark.
- [ ] **20–30s Autoplay Gameplay Video Shot List:**
  - `0:00–0:08`: Explosive 16-hit chase combo (`HIGH FLOAT → KNOCKDOWN → KNOCKBACK → LOW FLOAT`) with giant combo counter!
  - `0:08–0:16`: Snappy 10x Summon Mythic reveal + Team Builder chase-link glow.
  - `0:16–0:25`: Lively Social Hub with pixel followers + Infinite Wave boss burst.
  *(Pure real gameplay, zero voiceover/lyrics, compliant with Roblox RFY review!)*
- [ ] **Update Event / Invitation Template:** Biweekly Roblox Event card to re-engage lapsed players (3× lift in `Y11`).

### 3.4 Post-Launch Experimentation Backlog *(TBD)*
- [ ] First 3 controlled tests once traffic supports it (e.g., Starter Pack `49 R` vs. `99 R`, Skin bundle anchor pricing, Hub walk-path pedestal order).

---

## 4. Cross-Plan Interfaces

- **Consumes from `quests-and-onboarding.md`:** Exact FTUE funnel steps.
- **Consumes from `combat-system.md`:** Balance targets (55–70% Async PvP win rate, 30–40% opening-turn damage).
- **Consumes from `persistence-and-commerce-infra.md`:** Server-emitted analytics events.

---

## 5. Open Questions

- [ ] Which Roblox Creator Hub custom dashboard layout will we check every Monday (1-page weekly ritual)?
- [ ] What exact small-budget ad test cap (e.g., `$30–$50` learning test after gameplay video is live) gets us our first 200–500 strangers to validate D1 & 100 Highly Engaged Players?

---

## 6. Planning Definition of Done

- [ ] All 4 telemetry event families (`Onboarding`, `Economy`, `Commerce`, `Combat Balance`) finalized with exact field names.
- [ ] Real-phone playtest checklist ready for Phase 2.
- [ ] Thumbnail, Icon, and 25-second Gameplay Video shot list written and compliant with Roblox RFY rules.
- [ ] Weekly review scorecard & paid-ad scale gates locked.
