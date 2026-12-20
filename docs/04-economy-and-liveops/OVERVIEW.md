# Domain 04: Economy, Retention & LiveOps — Overview

> **Status:** Skeleton v0.1 · **Parent:** [PRD.md](../PRD.md) · **Shared Contracts:** [CONTRACTS.md](../CONTRACTS.md)

---

## 1. Domain Charter

Own the **mathematical health of the game's currencies, progression faucets & sinks, session-length pacing, retention loops, live-event cadence, and future player-to-player trading economy**—ensuring free players feel rich and respected while paying players always have worthwhile goals and sinks.

### Inherited Non-Negotiables
- **Session length drives everything (`PLAYBOOK.md` & `NUMBERS.md`):** Target **13–18+ min** average sessions (Creator Rewards requires **10+ min** early in the player's day; below 7 min shops barely convert).
- **96%+ of players never spend (`PLAYBOOK.md` Mistake #13):** A player spending 0 Robux for a week MUST progress smoothly, build satisfying 16-hit chase teams, and keep servers lively.
- **Prevent Currency Surplus (`PLAYBOOK.md` Mistake #6 & `MECHANICS_CATALOG.md` #6):** Never flood core currencies during holiday events—always use an **isolated Event Currency** (`EVENT_TOKEN`)!
- **Auction House Built LAST (`GAME_DESIGN.md` §6.6 & `MECHANICS_CATALOG.md` #12):** Trading economies require thousands of active players, ironclad non-duplicable item UUIDs, session-locked atomic swaps, and moderation bandwidth. Design the data hooks now; ship the AH only in Phase 5!

---

## 2. Sub-Plan Tree

| Sub-Plan | Planning Wave | Owns | Depends On | Feeds Into | Status |
|---|---|---|---|---|---|
| [currency-and-sinks.md](./currency-and-sinks.md) | Wave 2B | Free vs. Paid currency walls, complete Faucet & Sink ledger across all modes/quests/upgrades, Day 1 / Week 1 / Month 1 F2P budget | `progression-gear-pets`, `quests-and-onboarding`, `modes-and-social` | `summon-and-acquisition`, `shop-catalog-and-pricing`, `persistence-and-commerce-infra` | `Skeleton` |
| [retention-and-events.md](./retention-and-events.md) | Wave 2B | Session-length pacing (10–18m), non-punishing daily check-in, weekly/biweekly update cadence, seasonal event template (isolated currency) | `quests-and-onboarding`, `modes-and-social`, `character-design-batching` | `social-commerce-and-live-offers`, `06-production-and-launch/OVERVIEW.md` | `Skeleton` |
| [auction-house-and-trading.md](./auction-house-and-trading.md) | Post-MVP (Data hooks Wave 3) | [Phase 5] Listing fees, sales tax sinks, `IsPaidItemTradingAllowed`, session-locked atomic trades, anti-dupe/anti-scam controls | `progression-gear-pets`, `currency-and-sinks` | `persistence-and-commerce-infra`, `compliance-and-risk` | `Skeleton` |

---

## 3. Domain-Level Open Decisions

- [ ] Confirm exact number of MVP currencies (keep as lean as possible: e.g., `GOLD`, `FREE_GEMS`, `UNIT_XP`, `GEAR_ORE` — and `PAID_GEMS` ONLY if PRD D-02 picks Option B!).
- [ ] Target F2P summon cadence: how many free pulls in Session 1 (e.g., 10–15), Week 1 (e.g., 40–50), and steady-state per week (e.g., 20–30)?
- [ ] Weekly vs. Biweekly content update rhythm sustainable for the actual team size.

---

## 4. Domain Planning Gate (Ready for Implementation)
- [ ] Complete Faucet vs. Sink model simulated for Day 1, Day 7, and Day 30 F2P vs. Light Spender vs. Regular Spender.
- [ ] Confirmed zero Robux-to-random-outcome leakage if Option A is chosen (or complete compliance wall if Option B).
- [ ] Isolated Event Currency template locked before first live event.
