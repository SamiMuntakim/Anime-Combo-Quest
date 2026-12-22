# Domain 06: Production, Compliance & Launch Growth — Overview

> **Status:** Skeleton v0.1 · **Parent:** [PRD.md](../PRD.md) · **Shared Contracts:** [CONTRACTS.md](../CONTRACTS.md)

---

## 1. Domain Charter

Own the **execution roadmap, milestone exit gates, team/outsourcing workflow, legal/policy/IP risk management, Roblox Kids & Select qualification, analytics telemetry, pricing experiments, and user acquisition growth loop**—ensuring we don't just design a great game, we ship it safely, pass Roblox's 2026–2027 platform gates, and scale profitably.

### Inherited Non-Negotiables
1. **Retention First, Scale Ads Last (`PLAYBOOK.md` Step 4 & `NUMBERS.md`):** Four small devs who bought ads before fixing the first minute lost money (`V8`, `V9`, `Y14`, `Y17`). Use only a small learning budget during Public Test; scale earnings-based Roblox Ads (≤ 4% of daily earnings) ONLY after Stage 5 (`D1 ≥ 10%`, `ARPDAU ≥ 4 R`).
2. **Real Gameplay Video on Game Page (`x-roblox-guidance` F8 & `Y6`):** Mandatory before any public traffic or ad spend (Roblox measured up to **+39% RFY playtime**; no cinematic trailers, voiceover, or lyrics—real in-game chase-combo footage only!).
3. **16+ First → Kids & Select Gate (`x-roblox-guidance` F14–F15):** Every new game launches exclusively to age-checked **16+** players until clearing **100 Highly Engaged Players** in 60 days + verified 2FA creator + Minimal/Mild/Moderate maturity rating + Roblox Plus/Premium held 2 months (or refundable fee) + safety review.
4. **Zero Compliance Shortcuts (`POLICY_AND_ETHICS.md` §8):** Every policy, regional loot-box rule, IARC age rating (Australia Feb 2027), refund webhook, and IP swappability rule is verified BEFORE public launch.

---

## 2. Sub-Plan Tree

| Sub-Plan | Planning Wave | Owns | Depends On | Feeds Into | Status |
|---|---|---|---|---|---|
| [compliance-and-risk.md](./compliance-and-risk.md) | Wave 3B | Pre-launch compliance audit, Ethics 10-line check, Player Emulator matrix (AU/UK/BR/BE/NL/U13), IP/DMCA protocol, Maturity & Kids & Select checklist | `summon-and-acquisition`, `shop-catalog-and-pricing`, `persistence-and-commerce-infra`, `02-visuals-and-audio/OVERVIEW.md` | Pre-Launch Go/No-Go Gate | `Skeleton` |
| [analytics-and-growth.md](./analytics-and-growth.md) | Wave 3B | Telemetry event schema, 1-page KPI dashboard, phone playtest protocol, store page & gameplay video brief, price testing rules, ad-reinvestment gate | `quests-and-onboarding`, `shop-catalog-and-pricing`, `retention-and-events`, `persistence-and-commerce-infra` | Post-Launch Live Iteration & Scaling | `Skeleton` |
| [studio-checklist.md](./studio-checklist.md) | — | First run in Studio, what to set up before the public test, switching features without a release | All built systems | Public test | `Active` |

---

## 3. Master Milestone Gate Table (Expanded from `PRD.md` §5)

| Milestone | Entry Criteria | Core Deliverables | Hard Exit Gate |
|---|---|---|---|
| **M0: Plan Freeze** | Skeleton approved | All Wave 0–3 sub-plans `Locked`; Wave 4 Cross-Check passed | Zero open `PRD` D-01..D-08 decisions; `CONTRACTS.md` frozen |
| **M1: Playable Prototype** | M0 complete | `BattleSim` + CI tests, Fight Screen playback, 6–10 units, 10 Story stages, basic Hub, ProfileStore + Commerce/Policy infra (0 SKUs live) | Internal/friend playtesters ask to play again; zero crash/save/receipt bugs |
| **M2: Public Soft Launch** | M1 complete + Gameplay Video live | 12–15 units, Summon + Direct Shelf, Basic Gear, Infinite Waves, Quests, **3 SKUs live** | Real-phone FTUE fixed; `D1 ≥ 8%`, `Session ≥ 8–10m`, 0 refund/policy bugs |
| **M3: Full Launch Shop + Update 1** | M2 exit metrics hit | Full Launch Shop (5–7 Passes + Products + Skins + Gifts + Bundles), Pets, Async PvP Arena, Expanded Hub | `D1 ≥ 10%`, `Session ≥ 13m`, `1%+` daily buyers, Kids & Select 100 HEP cleared |
| **M4: Seasons & LiveOps** | M3 exit + `D7 ≥ 3%` | Monthly Season Pass, Seasonal Event (isolated currency), Weekly Skin cadence | Sustainable weekly cadence; `ARPDAU ≥ 2–5 R` |
| **M5: Scale & Endgame** | M4 + `ARPDAU ≥ 4 R` | Co-op Raids, Auction House (built last!), Real-time Draft PvP, Earnings-based Roblox Ads (≤4%) | Stable scale, zero dupe incidents, profitable ad ROAS |

---

## 4. Team Roles, Outsourcing & Budget Gaps *(TBD)*
- [ ] Map owners for: Game/Systems Design, Luau Engineering (Server/Sim + Client/UI), Pixel Art & VFX Batching, Audio/SFX, QA (Phone + Emulator), LiveOps.
- [ ] Identify art commissioning budget & turnaround expectations (if any roles are contracted).

---

## 5. Domain Planning Gate (Ready for Implementation)
- [ ] M0–M5 roadmap owners & realistic timeline bands agreed.
- [ ] `compliance-and-risk.md` and `analytics-and-growth.md` marked `Locked`.
- [ ] Creator account prerequisites (ID verification, 2FA, Roblox Plus/Premium 2-month clock!) started **NOW** so Kids & Select isn't delayed at launch!
