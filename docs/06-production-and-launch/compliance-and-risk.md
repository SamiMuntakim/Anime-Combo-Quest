# Sub-Plan: Compliance, Ethics & IP Risk Management

> **Status:** Skeleton v0.1 · **Planning Wave:** Wave 3B  
> **Parent:** [06-production-and-launch/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [02-visuals-and-audio/OVERVIEW.md](../02-visuals-and-audio/OVERVIEW.md), [summon-and-acquisition.md](../03-menus-and-shop/summon-and-acquisition.md), [shop-catalog-and-pricing.md](../03-menus-and-shop/shop-catalog-and-pricing.md), [persistence-and-commerce-infra.md](../05-technical-architecture/persistence-and-commerce-infra.md)  
> **Feeds Into:** Pre-Launch Go/No-Go Gate

---

## 1. Purpose & Scope

**Owns:** Every legal, platform-policy, child-safety, age-rating, and IP/DMCA risk control across the entire game—turning `POLICY_AND_ETHICS.md` and `x-roblox-guidance` into concrete, testable pre-launch gates and emergency SOPs.  
**Does NOT own:** Code implementation ([persistence-and-commerce-infra.md](../05-technical-architecture/persistence-and-commerce-infra.md)) or store copywriting ([shop-catalog-and-pricing.md](../03-menus-and-shop/shop-catalog-and-pricing.md)).

---

## 2. Locked Foundations (from `POLICY_AND_ETHICS.md` & `x-roblox-guidance`)

### The 10 Ethics Lines We Never Cross
1. Paid summons are allowed (PRD D-02), but always with full odds shown, and never for restricted players.
2. No false scarcity (no restarting timers, no fake permanent sales, no pushy wording to minors).
3. Never invent pain/waits just to sell the cure. 1x/2x speed and in-battle skips are free. *Accepted exception (PRD D-04): summon-animation skip is a paid pass, as in APL.*
4. Never sell ways to hurt/steal from another player.
5. Never sell stats or wins in PvP / competitive modes. *Accepted: paid summons can give strong units sooner (PRD D-04).*
6. No purchase pop-up on join, on loss, or before first-session fun.
7. Show exact live Robux price upfront; avoid deceptive leftover currency traps.
8. Never reset or punish a missed daily login.
9. Everything bought stays bought (no silent nerfs without fair compensation/notice).
10. Session spend ceiling / confirmation for repeatable SKUs; never rank players by money spent.

### Upcoming & Active Platform Regulatory Dates (Recheck Before Launch!)
- **Active:** `ArePaidRandomItemsRestricted` blocks Australia (all), UK (<18), Brazil (<18 + unverified adults — Law 15.211/2025), and regulated Belgium/Netherlands.
- **Active (Sept 2026):** Transaction Refunded Webhook for Dev Products.
- **Active (Dec 2026):** Pass Free Trials (`GetPassOwnershipAsync` required).
- **Feb 2, 2027:** Australia IARC age rating required for games open to under-16s (paid chance pushes ratings to M+!).
- **Feb 15, 2027:** Wider Roblox Pre-Roll Ads on mobile (`Player.Presence` safe-hold required).
- **March 1, 2027:** Brand deal per-1,000-visit fees (if doing brand deals later).

---

## 3. Structured Gaps to Fill

### 3.1 Studio Player Emulator Test Matrix *(Mandatory Before Phase 2 Public Test!)*
| Test Persona | Region / Age Setting | Expected Shop, Summon, Ad & Trade Behavior | Pass? |
|---|---|---|---|
| **US Adult (18+)** | US, 18+ (no 3D avatar; experience set to R15 default) | Full eligible shop; qualifies for $0.0054/R DevEx rate; 13+ Rewarded Video eligible | [ ] |
| **US Child (12)** | US, Age 12 | Zero Rewarded Video buttons (sees free play equivalent instead); plain non-pushy UI wording | [ ] |
| **Australia (Any Age)** | AU (`ArePaidRandomItemsRestricted = true`) | Paid random pulls server-blocked; bundles and VIP shown without gems; direct-purchase units and earned-Gem summons work | [ ] |
| **UK Minor (15)** | UK, Age 15 | Same restricted-region server enforcement + Direct Shelf | [ ] |
| **Brazil Minor / Unverified** | BR, Age 15 | Same restricted-region server enforcement + Direct Shelf | [ ] |
| **Belgium / Netherlands** | BE / NL | Same restricted-region server enforcement + `IsPaidItemTradingAllowed` verified | [ ] |
| **PolicyService Failure Sim** | Simulated `pcall` error | Safely defaults to **Restricted** (never fails open!) | [ ] |

### 3.2 Maturity Questionnaire & Kids & Select Qualification Checklist *(TBD)*
- [ ] **Creator Prerequisites (Start Early!):** ID-verified creator account, 2FA enabled, active Roblox Plus/Premium held ≥ 2 months (or refundable fee plan).
- [ ] **Target Maturity Rating:** `Minimal` or `Mild` (cartoon/pixel combat, zero realistic blood/gore, zero simulated gambling!) so the game qualifies for **both Kids (5–8) & Select (9–15)** once 100 Highly Engaged Players are reached!
- [ ] **Questionnaire Accuracy:** Declare **Paid Random Items = yes** (PRD D-02). Check how this affects the target rating above and the Australia IARC rating before launch.
- [ ] **100 Highly Engaged Players (HEP) Launch Plan:** Track hourly progress in Creator Hub → Publish Settings → Manage Audience during 16+ trial phase.

### 3.3 IP / DMCA Risk Mitigation & Rapid-Response SOP *(TBD)*
- [ ] **Pre-Release Unit IP Audit:** Every launch unit passes 4 checks before upload: (1) epithet-only parody name, (2) original skill names, (3) 100% our own non-traced pixel art (recognizable homage design allowed per [CONTRACTS.md](../CONTRACTS.md) §7), plus a ready fallback manifest, (4) zero franchise logos/headbands/crests.
- [ ] **Emergency Takedown / Swap Runbook:** If Roblox Rights Manager or a DMCA notice flags a unit sprite:
  1. Immediately swap `VisualManifests.luau` entry to a clean original fallback silhouette (ready in standby!).
  2. Never strip a player's paid unit/stats—keep unit ID, stats, and kit intact while updating visuals cleanly.
  3. Pre-Marketing Legal Review Gate: before scaling major ad spend (Phase 5), audit top-featured roster designs again (`GAME_DESIGN.md` §3).

### 3.4 Master Pre-Launch Compliance Checklist *(Derived from `POLICY_AND_ETHICS.md` §8 & `PLAYBOOK.md`)*
- [ ] Every item clearly lists exact contents, permanence/duration, and shows a live preview on the player's own unit.
- [ ] Every discount was genuinely sold at the higher price; no timer restarts.
- [ ] Every random item shows live odds totaling 100.00% and never produces an empty result.
- [ ] Server refuses any disallowed purchase/summon/trade; refunded products revoke cleanly.
- [ ] Repeated `ProcessReceipt` grants once; crash-then-rejoin still delivers item; Free Trials never persist permanently.
- [ ] **"10-Year-Old Tester Check":** A 10-year-old tester can accurately explain what each shop item costs and what they receive.
- [ ] **"Zero-Spend Week Check":** Playtesters spending 0 Robux for 7 days report the game feels generous and fun.

---

## 4. Cross-Plan Interfaces

- **Audits ALL Domains (`01` through `05`):** Holds veto power at Wave 4 and Pre-Launch Gate if any sub-plan violates a compliance line.

---

## 5. Open Questions

- [x] Paid random items are in the game (PRD D-02), so "No Paid Random Items" can't be declared.
- [ ] Does declaring them rule out the Kids & Select plan in §3.2?

---

## 6. Planning Definition of Done

- [ ] All 7 Emulator test personas mapped to concrete QA scripts.
- [ ] Creator account Kids & Select prerequisites scheduled.
- [ ] IP Audit & 15-minute Emergency Sprite Swap SOP approved.
- [ ] Pre-Launch Compliance Checklist synced with final `PRD.md` D-02 and `shop-catalog-and-pricing.md`.
